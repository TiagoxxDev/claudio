import 'package:flutter_test/flutter_test.dart';

import 'package:claude_clone/models/app_settings.dart';
import 'package:claude_clone/models/conversation.dart';
import 'package:claude_clone/models/message.dart';
import 'package:claude_clone/models/providers.dart';

void main() {
  test('settings fazem round-trip em JSON', () {
    final settings = AppSettings.defaults().copyWith(
      providerId: 'groq',
      modelId: 'openai/gpt-oss-120b',
      userName: 'Tiago',
      keys: {'groq': 'abc123'},
    );
    final restored = AppSettings.fromJson(settings.toJson());
    expect(restored.providerId, 'groq');
    expect(restored.apiKey, 'abc123');
    expect(restored.userName, 'Tiago');
    expect(restored.model.label, 'GPT-OSS 120B');
  });

  test('conversa com mensagens persiste', () {
    final conv = Conversation.empty()
      ..title = 'Teste'
      ..messages.add(ChatMessage(id: newId(), role: Role.user, content: 'Oi'));
    final restored = Conversation.fromJson(conv.toJson());
    expect(restored.title, 'Teste');
    expect(restored.messages.single.content, 'Oi');
    expect(restored.messages.single.isUser, isTrue);
  });

  test('provedor grátis não exige chave', () {
    final free = providerById('pollinations');
    expect(free.requiresKey, isFalse);
    expect(free.models.first.free, isTrue);
  });
}
