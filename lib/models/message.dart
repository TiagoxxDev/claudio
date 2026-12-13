import 'dart:math';

enum Role { user, assistant }

String newId() {
  final now = DateTime.now().microsecondsSinceEpoch;
  final rnd = Random().nextInt(0xFFFFFF).toRadixString(16);
  return '${now.toRadixString(36)}$rnd';
}

class Attachment {
  final String name;
  final String mime;
  final String? text;
  final String? base64;

  const Attachment({
    required this.name,
    required this.mime,
    this.text,
    this.base64,
  });

  bool get isImage => mime.startsWith('image/');
  bool get isText => text != null;

  Map<String, dynamic> toJson() => {
        'name': name,
        'mime': mime,
        if (text != null) 'text': text,
        if (base64 != null) 'base64': base64,
      };

  factory Attachment.fromJson(Map<String, dynamic> j) => Attachment(
        name: j['name'] as String? ?? 'arquivo',
        mime: j['mime'] as String? ?? 'application/octet-stream',
        text: j['text'] as String?,
        base64: j['base64'] as String?,
      );
}

class ChatMessage {
  final String id;
  final Role role;
  String content;
  String reasoning;
  final List<Attachment> attachments;
  final DateTime createdAt;
  String? model;
  bool error;
  int? tokens;

  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.reasoning = '',
    this.attachments = const [],
    DateTime? createdAt,
    this.model,
    this.error = false,
    this.tokens,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isUser => role == Role.user;
  bool get isEmpty => content.trim().isEmpty && reasoning.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'content': content,
        'reasoning': reasoning,
        'attachments': attachments.map((a) => a.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        if (model != null) 'model': model,
        'error': error,
        if (tokens != null) 'tokens': tokens,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String? ?? newId(),
        role: (j['role'] as String? ?? 'assistant') == 'user' ? Role.user : Role.assistant,
        content: j['content'] as String? ?? '',
        reasoning: j['reasoning'] as String? ?? '',
        attachments: ((j['attachments'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => Attachment.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        model: j['model'] as String?,
        error: j['error'] as bool? ?? false,
        tokens: (j['tokens'] as num?)?.toInt(),
      );
}
