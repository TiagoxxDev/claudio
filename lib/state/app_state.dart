import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../l10n/strings.dart';
import '../models/app_settings.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../services/attachments.dart';
import '../services/client.dart';
import '../services/llm.dart';
import '../services/store.dart';

class AppState extends ChangeNotifier {
  final Store _store;

  late AppSettings settings;
  late List<Conversation> conversations;
  String? currentId;
  bool busy = false;

  http.Client? _client;
  bool _cancelled = false;
  Timer? _saveTimer;
  Timer? _notifyTimer;
  bool _disposed = false;

  AppState(this._store) {
    settings = _store.loadSettings();
    conversations = _store.loadConversations();
    L.code = settings.language;
    conversations.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (conversations.isNotEmpty) currentId = conversations.first.id;
  }

  Conversation? get current {
    if (currentId == null) return null;
    for (final c in conversations) {
      if (c.id == currentId) return c;
    }
    return null;
  }

  List<Conversation> get ordered {
    final list = [...conversations];
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  List<Conversation> search(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return ordered;
    return ordered.where((c) {
      if (c.title.toLowerCase().contains(q)) return true;
      return c.messages.any((m) => m.content.toLowerCase().contains(q));
    }).toList();
  }

  String get displayName =>
      settings.userName.trim().isEmpty ? (L.pt ? 'você' : 'you') : settings.userName.trim();

  // ---------------------------------------------------------------- conversas

  Conversation newChat() {
    final active = current;
    if (active != null && active.isEmptyConversation && !busy) {
      notifyListeners();
      return active;
    }
    if (!busy) {
      conversations.removeWhere((c) => c.isEmptyConversation);
    }
    final conv = Conversation.empty();
    conversations.insert(0, conv);
    currentId = conv.id;
    _scheduleSave();
    notifyListeners();
    return conv;
  }

  void open(String id) {
    if (!busy && id != currentId) {
      conversations.removeWhere((c) => c.id != id && c.isEmptyConversation);
    }
    currentId = id;
    notifyListeners();
  }

  void rename(String id, String title) {
    final conv = _byId(id);
    if (conv == null) return;
    final clean = title.trim();
    if (clean.isEmpty) return;
    conv.title = clean;
    conv.titleGenerated = true;
    conv.updatedAt = DateTime.now();
    _scheduleSave();
    notifyListeners();
  }

  void togglePin(String id) {
    final conv = _byId(id);
    if (conv == null) return;
    conv.pinned = !conv.pinned;
    _scheduleSave();
    notifyListeners();
  }

  void delete(String id) {
    conversations.removeWhere((c) => c.id == id);
    if (currentId == id) currentId = conversations.isEmpty ? null : ordered.first.id;
    _scheduleSave();
    notifyListeners();
  }

  void deleteAll() {
    conversations.clear();
    currentId = null;
    _scheduleSave();
    notifyListeners();
  }

  Conversation? _byId(String id) {
    for (final c in conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  String titleFrom(String text, List<Attachment> attachments) {
    var source = text.trim();
    if (source.isEmpty) {
      return attachments.any((a) => a.isImage) ? 'Imagem' : 'Anexo';
    }
    source = source.replaceAll(RegExp(r'[`*_#>\[\]#]'), ' ');
    source = source.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (source.length <= 46) return source;
    final cut = source.substring(0, 46);
    final space = cut.lastIndexOf(' ');
    return '${(space > 20 ? cut.substring(0, space) : cut).trim()}…';
  }

  // ------------------------------------------------------------------- modelo

  Future<void> updateSettings(AppSettings next) async {
    final previousProvider = settings.providerId;
    settings = next;
    L.code = settings.language;

    if (previousProvider != settings.providerId) {
      final p = settings.provider;
      if (p.id == 'custom') {
        settings = settings.copyWith(modelId: settings.customModel);
      } else if (p.id == 'ollama') {
        if (settings.ollamaModels.isNotEmpty &&
            !settings.ollamaModels.contains(settings.modelId)) {
          settings = settings.copyWith(modelId: settings.ollamaModels.first);
        }
      } else if (p.models.isNotEmpty) {
        settings = settings.copyWith(modelId: p.models.first.id);
      }
    }

    notifyListeners();
    await _store.saveSettings(settings);
  }

  void setModel(String providerId, String modelId) {
    updateSettings(settings.copyWith(providerId: providerId, modelId: modelId));
  }

  Future<String?> detectOllama() async {
    final models = await LlmService.listOllamaModels(settings.ollamaBaseUrl);
    if (models.isEmpty) {
      return L.t('ollamaNone');
    }
    var next = settings.copyWith(ollamaModels: models);
    if (next.providerId == 'ollama' && !models.contains(next.modelId)) {
      next = next.copyWith(modelId: _preferredLocal(models));
    }
    await updateSettings(next);
    return null;
  }

  /// Escolhe o modelo local "claudio" quando existir; senão, o primeiro.
  static String _preferredLocal(List<String> models) {
    for (final m in models) {
      if (m.startsWith('claudio')) return m;
    }
    return models.first;
  }

  /// Ao abrir o app, usa o modelo local ilimitado se o Ollama responder.
  /// Só troca quando o usuário ainda está no padrão de nuvem; escolha
  /// explícita de outro modelo é preservada.
  Future<void> autoDetectLocal() async {
    if (settings.providerId != 'pollinations' || settings.modelId != 'openai-fast') {
      return;
    }
    final models = await LlmService.listOllamaModels(settings.ollamaBaseUrl);
    if (models.isEmpty) return;
    await updateSettings(settings.copyWith(
      providerId: 'ollama',
      modelId: _preferredLocal(models),
      ollamaModels: models,
    ));
  }

  // ------------------------------------------------------------------- envio

  Future<void> send(String text, List<Attachment> attachments) async {
    if (busy) return;
    final clean = text.trim();
    if (clean.isEmpty && attachments.isEmpty) return;

    var conv = current;
    if (conv == null) {
      conv = Conversation.empty();
      conversations.insert(0, conv);
      currentId = conv.id;
    }

    conv.messages.add(ChatMessage(
      id: newId(),
      role: Role.user,
      content: clean,
      attachments: attachments,
    ));
    if (!conv.titleGenerated) {
      conv.title = titleFrom(clean, attachments);
      conv.titleGenerated = true;
    }
    conv.updatedAt = DateTime.now();
    await _run(conv);
  }

  Future<void> regenerate() async {
    if (busy) return;
    final conv = current;
    if (conv == null) return;
    while (conv.messages.isNotEmpty && !conv.messages.last.isUser) {
      conv.messages.removeLast();
    }
    if (conv.messages.isEmpty) return;
    await _run(conv);
  }

  Future<void> _run(Conversation conv) async {
    final reply = ChatMessage(
      id: newId(),
      role: Role.assistant,
      content: '',
      model: settings.model.label,
    );
    conv.messages.add(reply);
    conv.updatedAt = DateTime.now();
    busy = true;
    _cancelled = false;
    final client = createHttpClient();
    _client = client;
    notifyListeners();

    final history = conv.messages.where((m) => m.id != reply.id).toList();
    final modelId = settings.effectiveModelId(settings.provider);

    try {
      if (modelId.trim().isEmpty) {
        throw LlmException(L.t('emptyModelName'));
      }
      final stream = LlmService.stream(
        settings: settings,
        messages: history,
        client: client,
        modelId: modelId,
      );
      await for (final chunk in stream) {
        if (_cancelled) break;
        reply.content += chunk.content;
        reply.reasoning += chunk.reasoning;
        _scheduleNotify();
      }
      if (reply.isEmpty && !_cancelled) {
        reply.error = true;
        reply.content = L.t('errorGeneric');
      }
    } on LlmException catch (e) {
      if (!_cancelled) {
        reply.error = true;
        reply.content = reply.content.isEmpty ? e.text : '${reply.content}\n\n> ${e.text}';
      }
    } catch (e) {
      if (!_cancelled) {
        reply.error = true;
        final msg = e.toString().replaceFirst('Exception: ', '');
        reply.content = reply.content.isEmpty ? '${L.t('errorGeneric')} $msg' : '${reply.content}\n\n> ${L.t('errorGeneric')}';
      }
    } finally {
      if (_cancelled && reply.isEmpty) reply.content = L.t('stopped');
      reply.model = settings.model.label;
      busy = false;
      _client = null;
      conv.updatedAt = DateTime.now();
      _notifyTimer?.cancel();
      _notifyTimer = null;
      notifyListeners();
      _scheduleSave();
      try {
        client.close();
      } catch (_) {}
    }
  }

  void stop() {
    if (!busy) return;
    _cancelled = true;
    busy = false;
    try {
      _client?.close();
    } catch (_) {}
    _client = null;
    notifyListeners();
  }

  // ------------------------------------------------------------------- copiar

  Future<void> copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  String exportConversation(Conversation conv) =>
      exportMarkdown(conv.messages.where((m) => m.content.trim().isNotEmpty).toList());

  // --------------------------------------------------------------- persistir

  void _scheduleNotify() {
    if (_disposed) return;
    if (_notifyTimer != null) return;
    _notifyTimer = Timer(const Duration(milliseconds: 55), () {
      _notifyTimer = null;
      if (!_disposed) notifyListeners();
    });
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), () {
      _store.saveConversations(conversations);
    });
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    await _store.saveConversations(conversations);
    await _store.saveSettings(settings);
  }

  @override
  void dispose() {
    _disposed = true;
    _saveTimer?.cancel();
    _notifyTimer?.cancel();
    try {
      _client?.close();
    } catch (_) {}
    super.dispose();
  }
}
