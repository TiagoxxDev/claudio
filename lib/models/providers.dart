enum ApiStyle { openai, anthropic }

class ModelDef {
  final String id;
  final String label;
  final String providerId;
  final bool free;
  final bool vision;
  final bool reasoning;
  final String? note;

  const ModelDef({
    required this.id,
    required this.label,
    required this.providerId,
    this.free = false,
    this.vision = false,
    this.reasoning = false,
    this.note,
  });
}

class ProviderDef {
  final String id;
  final String name;
  final String baseUrl;
  final ApiStyle style;
  final bool requiresKey;
  final String keyUrl;
  final List<ModelDef> models;

  const ProviderDef({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.style,
    required this.requiresKey,
    required this.keyUrl,
    required this.models,
  });

  bool get discoverable => id == 'ollama';
  bool get isCustom => id == 'custom';
}

/// Só provedores gratuitos e sem limite de mensagens. Nada aqui cobra.
const kProviders = <ProviderDef>[
  ProviderDef(
    id: 'pollinations',
    name: 'Pollinations',
    baseUrl: 'https://text.pollinations.ai/openai',
    style: ApiStyle.openai,
    requiresKey: false,
    keyUrl: '',
    models: [
      ModelDef(
        id: 'openai-fast',
        label: 'GPT-6 Luna',
        providerId: 'pollinations',
        free: true,
        reasoning: true,
      ),
    ],
  ),
  ProviderDef(
    id: 'ollama',
    name: 'Ollama local',
    baseUrl: 'http://127.0.0.1:11434/v1',
    style: ApiStyle.openai,
    requiresKey: false,
    keyUrl: '',
    models: [],
  ),
  ProviderDef(
    id: 'custom',
    name: 'Personalizado',
    baseUrl: '',
    style: ApiStyle.openai,
    requiresKey: false,
    keyUrl: '',
    models: [],
  ),
];

ProviderDef providerById(String id) =>
    kProviders.firstWhere((p) => p.id == id, orElse: () => kProviders.first);

ModelDef resolveModel(String providerId, String modelId) {
  final p = providerById(providerId);
  for (final m in p.models) {
    if (m.id == modelId) return m;
  }
  if (modelId.trim().isNotEmpty) {
    final local = providerId == 'ollama' && modelId.startsWith('claudio');
    return ModelDef(
      id: modelId,
      label: local ? 'Claudio' : modelId,
      providerId: providerId,
      free: p.id == 'ollama',
    );
  }
  return p.models.isNotEmpty ? p.models.first : kProviders.first.models.first;
}
