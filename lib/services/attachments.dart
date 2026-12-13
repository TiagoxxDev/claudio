import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../models/message.dart';
import '../l10n/strings.dart';

const kMaxAttachmentBytes = 8 * 1024 * 1024;
const kMaxImageSide = 1400;

const _textExtensions = <String>{
  'txt', 'md', 'markdown', 'dart', 'js', 'mjs', 'cjs', 'ts', 'tsx', 'jsx', 'py', 'json',
  'yaml', 'yml', 'toml', 'ini', 'cfg', 'conf', 'env', 'html', 'htm', 'css', 'scss',
  'csv', 'tsv', 'log', 'xml', 'sh', 'bash', 'zsh', 'ps1', 'bat', 'cmd', 'java', 'kt',
  'kts', 'c', 'h', 'cpp', 'hpp', 'cc', 'rs', 'go', 'rb', 'php', 'sql', 'lua', 'r',
  'swift', 'm', 'mm', 'pl', 'ex', 'exs', 'erl', 'hs', 'clj', 'vue', 'svelte', 'graphql',
  'gql', 'proto', 'dockerfile', 'makefile', 'gradle', 'properties', 'gitignore',
};

const _imageExtensions = <String>{
  'png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp',
};

String _ext(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0) return '';
  return name.substring(dot + 1).toLowerCase();
}

String mimeFor(String name) {
  final ext = _ext(name);
  switch (ext) {
    case 'png':
      return 'image/png';
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'webp':
      return 'image/webp';
    case 'gif':
      return 'image/gif';
    case 'bmp':
      return 'image/bmp';
    case 'pdf':
      return 'application/pdf';
    case 'json':
      return 'application/json';
    case 'html':
      return 'text/html';
    case 'css':
      return 'text/css';
    case 'csv':
      return 'text/csv';
    case 'md':
      return 'text/markdown';
    default:
      return 'text/plain';
  }
}

class PickResult {
  final List<Attachment> attachments;
  final String? error;

  PickResult(this.attachments, [this.error]);
}

Future<PickResult> pickAttachments() async {
  final files = await FilePicker.pickFiles(type: FileType.any);
  if (files.isEmpty) return PickResult(const []);

  final out = <Attachment>[];
  for (final file in files) {
    final length = file.lengthSync() ?? await file.length() ?? 0;
    if (length > kMaxAttachmentBytes) {
      return PickResult(out, 'Arquivo grande demais: ${file.name} (máx. 8 MB)');
    }
    final bytes = await file.readAsBytes();
    final ext = (file.extension ?? _ext(file.name)).toLowerCase();
    if (_imageExtensions.contains(ext)) {
      final attachment = _imageAttachment(file.name, bytes);
      if (attachment == null) {
        return PickResult(out, 'Não foi possível abrir a imagem ${file.name}');
      }
      out.add(attachment);
      continue;
    }
    if (_textExtensions.contains(ext) || ext.isEmpty) {
      String text;
      try {
        text = utf8.decode(bytes, allowMalformed: true);
      } catch (_) {
        return PickResult(out, 'Tipo de arquivo não suportado: ${file.name}');
      }
      out.add(Attachment(name: file.name, mime: 'text/plain', text: text));
      continue;
    }
    return PickResult(out, 'Tipo de arquivo não suportado: ${file.name}');
  }
  return PickResult(out);
}

Attachment? _imageAttachment(String name, Uint8List bytes) {
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    var image = decoded;
    final maxSide = decoded.width > decoded.height ? decoded.width : decoded.height;
    if (maxSide > kMaxImageSide) {
      final scale = kMaxImageSide / maxSide;
      image = img.copyResize(
        decoded,
        width: (decoded.width * scale).round(),
        height: (decoded.height * scale).round(),
        interpolation: img.Interpolation.average,
      );
    }
    final encoded = img.encodeJpg(image, quality: 82);
    return Attachment(name: name, mime: 'image/jpeg', base64: base64Encode(encoded));
  } catch (e) {
    debugPrint('image resize failed: $e');
    return null;
  }
}

String exportMarkdown(List<ChatMessage> messages) {
  final buffer = StringBuffer();
  for (final m in messages) {
    buffer.writeln(m.isUser ? '## ${L.pt ? 'Você' : 'You'}' : '## Claudio');
    buffer.writeln();
    buffer.writeln(m.content);
    buffer.writeln();
  }
  return buffer.toString();
}
