import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../l10n/strings.dart';
import '../models/app_settings.dart';
import '../models/message.dart';
import '../models/providers.dart';

class LlmException implements Exception {
  final String text;
  final int? status;

  LlmException(this.text, [this.status]);

  @override
  String toString() => text;
}

class LlmChunk {
  final String content;
  final String reasoning;

  const LlmChunk({this.content = '', this.reasoning = ''});
}

class LlmService {
  static const _anthropicVersion = '2023-06-01';

  static String _friendly(int status, String body) {
    if (status == 401 || status == 403) return L.t('errorKey');
    if (status == 404) return L.t('errorNotFound');
    if (status == 402 || status == 429) return L.t('errorRate');
    if (status >= 500) return L.t('errorGeneric');
    final trimmed = body.trim();
    if (trimmed.isNotEmpty && trimmed.length < 240) {
      return '${L.t('errorGeneric')} ($status) $trimmed';
    }
    return '${L.t('errorGeneric')} ($status)';
  }

  static Never _throwFor(int status, String body) =>
      throw LlmException(_friendly(status, body), status);

  static Map<String, dynamic> _textOnly(String text) => {'type': 'text', 'text': text};

  static String _userTextWithFiles(ChatMessage m) {
    final buffer = StringBuffer(m.content);
    for (final att in m.attachments) {
      if (att.isImage) continue;
      final text = att.text;
      if (text == null) continue;
      final clipped = text.length > 120000 ? '${text.substring(0, 120000)}\n…(cortado)' : text;
      buffer.write('\n\n<anexo nome="${att.name}">\n');
      buffer.write(clipped);
      buffer.write('\n</anexo>');
    }
    return buffer.toString().trim();
  }

  static List<Map<String, dynamic>> _openAiMessages(AppSettings settings, List<ChatMessage> messages) {
    final out = <Map<String, dynamic>>[];
    if (settings.systemPrompt.trim().isNotEmpty) {
      out.add({'role': 'system', 'content': settings.systemPrompt.trim()});
    }
    for (final m in messages) {
      if (m.error) continue;
      final text = m.isUser ? _userTextWithFiles(m) : m.content;
      final images = m.attachments.where((a) => a.isImage && a.base64 != null).toList();
      if (m.isUser && images.isNotEmpty) {
        final parts = <Map<String, dynamic>>[];
        if (text.isNotEmpty) parts.add(_textOnly(text));
        for (final img in images) {
          parts.add({
            'type': 'image_url',
            'image_url': {'url': 'data:${img.mime};base64,${img.base64}'},
          });
        }
        if (parts.isEmpty) parts.add(_textOnly('Analise o anexo.'));
        out.add({'role': 'user', 'content': parts});
      } else {
        if (text.trim().isEmpty) continue;
        out.add({'role': m.isUser ? 'user' : 'assistant', 'content': text});
      }
    }
    return out;
  }

  static List<Map<String, dynamic>> _anthropicMessages(List<ChatMessage> messages) {
    final out = <Map<String, dynamic>>[];
    void push(String role, Map<String, dynamic> block) {
      if (out.isNotEmpty && out.last['role'] == role) {
        (out.last['content'] as List).add(block);
      } else {
        out.add({'role': role, 'content': [block]});
      }
    }

    for (final m in messages) {
      if (m.error) continue;
      final role = m.isUser ? 'user' : 'assistant';
      final text = m.isUser ? _userTextWithFiles(m) : m.content;
      final images = m.isUser ? m.attachments.where((a) => a.isImage && a.base64 != null) : const <Attachment>[];
      if (text.trim().isEmpty && images.isEmpty) continue;
      if (text.trim().isNotEmpty) push(role, _textOnly(text));
      for (final img in images) {
        push(role, {
          'type': 'image',
          'source': {'type': 'base64', 'media_type': img.mime, 'data': img.base64},
        });
      }
    }
    return out;
  }

  static Map<String, String> _openAiHeaders(AppSettings settings, ProviderDef provider) {
    final headers = <String, String>{'content-type': 'application/json', 'accept': 'text/event-stream'};
    final key = settings.apiKey.trim();
    if (key.isNotEmpty) headers['authorization'] = 'Bearer $key';
    if (provider.id == 'openrouter') {
      headers['http-referer'] = 'https://claudio.local';
      headers['x-title'] = 'Claudio';
    }
    return headers;
  }

  static Stream<LlmChunk> stream({
    required AppSettings settings,
    required List<ChatMessage> messages,
    required http.Client client,
    required String modelId,
  }) async* {
    final provider = settings.provider;
    final base = settings.baseUrlFor(provider);
    if (base.isEmpty) throw LlmException(L.t('errorNet'));

    final uri = Uri.parse(provider.style == ApiStyle.anthropic
        ? '$base/messages'
        : '${base.replaceAll(RegExp(r'/+$'), '')}/chat/completions');

    late final http.Request request;
    if (provider.style == ApiStyle.anthropic) {
      request = http.Request('POST', uri)
        ..headers.addAll({
          'content-type': 'application/json',
          'accept': 'text/event-stream',
          'anthropic-version': _anthropicVersion,
          'anthropic-dangerous-direct-browser-access': 'true',
          if (settings.apiKey.trim().isNotEmpty) 'x-api-key': settings.apiKey.trim(),
        })
        ..body = jsonEncode({
          'model': modelId,
          'max_tokens': 8192,
          'system': settings.systemPrompt.trim(),
          'messages': _anthropicMessages(messages),
          'stream': true,
          'temperature': settings.temperature.clamp(0.0, 1.0),
        });
    } else {
      request = http.Request('POST', uri)
        ..headers.addAll(_openAiHeaders(settings, provider))
        ..body = jsonEncode({
          'model': modelId,
          'messages': _openAiMessages(settings, messages),
          'stream': true,
          'temperature': settings.temperature,
        });
    }

    http.StreamedResponse response;
    try {
      response = await client.send(request).timeout(const Duration(seconds: 60));
    } on LlmException {
      rethrow;
    } catch (_) {
      throw LlmException(L.t('errorNet'));
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      if (response.statusCode == 402) {
        final retry = int.tryParse(response.headers['retry-after'] ?? '');
        throw LlmException(retry != null ? L.retryRate(retry) : L.t('errorRate'), 402);
      }
      _throwFor(response.statusCode, body);
    }

    final lines = response.stream.transform(utf8.decoder).transform(const LineSplitter());

    await for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith(':')) continue;

      if (provider.style == ApiStyle.anthropic) {
        if (!line.startsWith('data:')) continue;
        final data = line.substring(5).trim();
        if (data.isEmpty || data == '[DONE]') continue;
        dynamic decoded;
        try {
          decoded = jsonDecode(data);
        } catch (_) {
          continue;
        }
        if (decoded is! Map) continue;
        final type = decoded['type'];
        if (type == 'error') {
          final err = decoded['error'];
          throw LlmException(err is Map ? (err['message']?.toString() ?? L.t('errorGeneric')) : L.t('errorGeneric'));
        }
        if (type == 'content_block_delta') {
          final delta = decoded['delta'];
          if (delta is Map) {
            if (delta['type'] == 'text_delta' && delta['text'] is String) {
              yield LlmChunk(content: delta['text'] as String);
            } else if (delta['type'] == 'thinking_delta' && delta['thinking'] is String) {
              yield LlmChunk(reasoning: delta['thinking'] as String);
            }
          }
        }
        continue;
      }

      if (!line.startsWith('data:')) continue;
      final data = line.substring(5).trim();
      if (data.isEmpty) continue;
      if (data == '[DONE]') return;
      dynamic decoded;
      try {
        decoded = jsonDecode(data);
      } catch (_) {
        continue;
      }
      if (decoded is! Map) continue;
      if (decoded['error'] != null) {
        final err = decoded['error'];
        final msg = err is Map ? err['message']?.toString() : err.toString();
        throw LlmException(msg ?? L.t('errorGeneric'));
      }
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) continue;
      final delta = choices.first is Map ? (choices.first as Map)['delta'] : null;
      if (delta is! Map) continue;
      final content = delta['content'];
      final reasoning = delta['reasoning_content'] ?? delta['reasoning'] ?? delta['thinking'];
      if (content is String && content.isNotEmpty) yield LlmChunk(content: content);
      if (reasoning is String && reasoning.isNotEmpty) yield LlmChunk(reasoning: reasoning);
    }
  }

  static Future<List<String>> listOllamaModels(String baseUrl) async {
    final root = baseUrl.replaceAll(RegExp(r'/+$'), '').replaceAll(RegExp(r'/v1$'), '');
    final client = http.Client();
    try {
      final res = await client
          .get(Uri.parse('$root/api/tags'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return [];
      final j = jsonDecode(res.body);
      final models = (j is Map ? j['models'] : null) as List?;
      return (models ?? [])
          .whereType<Map>()
          .map((m) => m['name']?.toString() ?? '')
          .where((n) => n.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    } finally {
      client.close();
    }
  }
}
