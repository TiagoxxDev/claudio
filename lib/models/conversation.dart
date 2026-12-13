import 'message.dart';

class Conversation {
  final String id;
  String title;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  DateTime updatedAt;
  bool pinned;
  bool titleGenerated;
  String? projectId;

  Conversation({
    required this.id,
    required this.title,
    required this.messages,
    required this.createdAt,
    required this.updatedAt,
    this.pinned = false,
    this.titleGenerated = false,
    this.projectId,
  });

  factory Conversation.empty() {
    final now = DateTime.now();
    return Conversation(
      id: newId(),
      title: 'Nova conversa',
      messages: [],
      createdAt: now,
      updatedAt: now,
    );
  }

  bool get isEmptyConversation => messages.isEmpty;

  int get charCount => messages.fold(0, (sum, m) => sum + m.content.length);

  Conversation copyShallow() => Conversation(
        id: id,
        title: title,
        messages: messages,
        createdAt: createdAt,
        updatedAt: updatedAt,
        pinned: pinned,
        titleGenerated: titleGenerated,
        projectId: projectId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'messages': messages.map((m) => m.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'pinned': pinned,
        'titleGenerated': titleGenerated,
        if (projectId != null) 'projectId': projectId,
      };

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as String? ?? newId(),
        title: j['title'] as String? ?? 'Conversa',
        messages: ((j['messages'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? '') ?? DateTime.now(),
        pinned: j['pinned'] as bool? ?? false,
        titleGenerated: j['titleGenerated'] as bool? ?? true,
        projectId: j['projectId'] as String?,
      );
}
