import 'providers.dart';

class AppSettings {
  static const defaultSystemPrompt =
      'You are Claudio, a helpful, direct and honest AI assistant. '
      'Use markdown when it helps. Reply in the language the user writes in.';

  String themeMode; // system | light | dark
  String language; // pt | en
  String providerId;
  String modelId;
  Map<String, String> keys;
  String ollamaBaseUrl;
  String customBaseUrl;
  String customModel;
  List<String> ollamaModels;
  String systemPrompt;
  double temperature;
  bool enterToSend;
  bool showReasoning;
  double fontScale;
  String userName;
  bool sidebarCollapsed;
  bool compactMode;

  AppSettings({
    required this.themeMode,
    required this.language,
    required this.providerId,
    required this.modelId,
    required this.keys,
    required this.ollamaBaseUrl,
    required this.customBaseUrl,
    required this.customModel,
    required this.ollamaModels,
    required this.systemPrompt,
    required this.temperature,
    required this.enterToSend,
    required this.showReasoning,
    required this.fontScale,
    required this.userName,
    required this.sidebarCollapsed,
    required this.compactMode,
  });

  factory AppSettings.defaults() => AppSettings(
        themeMode: 'system',
        language: 'en',
        providerId: 'pollinations',
        modelId: 'openai-fast',
        keys: {},
        ollamaBaseUrl: 'http://127.0.0.1:11434/v1',
        customBaseUrl: '',
        customModel: '',
        ollamaModels: const [],
        systemPrompt: defaultSystemPrompt,
        temperature: 0.7,
        enterToSend: true,
        showReasoning: true,
        fontScale: 1.0,
        userName: '',
        sidebarCollapsed: false,
        compactMode: false,
      );

  ModelDef get model => resolveModel(providerId, modelId);
  ProviderDef get provider => providerById(providerId);
  String get apiKey => keys[providerId] ?? '';

  String baseUrlFor(ProviderDef p) {
    if (p.id == 'custom') {
      return customBaseUrl.trim().isEmpty ? '' : customBaseUrl.trim();
    }
    if (p.id == 'ollama') return ollamaBaseUrl.trim();
    return p.baseUrl;
  }

  String effectiveModelId(ProviderDef p) {
    if (p.id == 'custom') return customModel.trim();
    return modelId;
  }

  AppSettings copyWith({
    String? themeMode,
    String? language,
    String? providerId,
    String? modelId,
    Map<String, String>? keys,
    String? ollamaBaseUrl,
    String? customBaseUrl,
    String? customModel,
    List<String>? ollamaModels,
    String? systemPrompt,
    double? temperature,
    bool? enterToSend,
    bool? showReasoning,
    double? fontScale,
    String? userName,
    bool? sidebarCollapsed,
    bool? compactMode,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      providerId: providerId ?? this.providerId,
      modelId: modelId ?? this.modelId,
      keys: keys ?? this.keys,
      ollamaBaseUrl: ollamaBaseUrl ?? this.ollamaBaseUrl,
      customBaseUrl: customBaseUrl ?? this.customBaseUrl,
      customModel: customModel ?? this.customModel,
      ollamaModels: ollamaModels ?? this.ollamaModels,
      systemPrompt: systemPrompt ?? this.systemPrompt,
      temperature: temperature ?? this.temperature,
      enterToSend: enterToSend ?? this.enterToSend,
      showReasoning: showReasoning ?? this.showReasoning,
      fontScale: fontScale ?? this.fontScale,
      userName: userName ?? this.userName,
      sidebarCollapsed: sidebarCollapsed ?? this.sidebarCollapsed,
      compactMode: compactMode ?? this.compactMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode,
        'language': language,
        'providerId': providerId,
        'modelId': modelId,
        'keys': keys,
        'ollamaBaseUrl': ollamaBaseUrl,
        'customBaseUrl': customBaseUrl,
        'customModel': customModel,
        'ollamaModels': ollamaModels,
        'systemPrompt': systemPrompt,
        'temperature': temperature,
        'enterToSend': enterToSend,
        'showReasoning': showReasoning,
        'fontScale': fontScale,
        'userName': userName,
        'sidebarCollapsed': sidebarCollapsed,
        'compactMode': compactMode,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    final d = AppSettings.defaults();
    var providerId = j['providerId'] as String? ?? d.providerId;
    if (!kProviders.any((p) => p.id == providerId)) providerId = d.providerId;
    final provider = providerById(providerId);
    var modelId = j['modelId'] as String? ?? d.modelId;
    if (!provider.discoverable &&
        !provider.isCustom &&
        !provider.models.any((m) => m.id == modelId)) {
      modelId = provider.models.isNotEmpty ? provider.models.first.id : d.modelId;
    }
    return AppSettings(
      themeMode: j['themeMode'] as String? ?? d.themeMode,
      language: j['language'] as String? ?? d.language,
      providerId: providerId,
      modelId: modelId,
      keys: ((j['keys'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k.toString(), v.toString())),
      ollamaBaseUrl: j['ollamaBaseUrl'] as String? ?? d.ollamaBaseUrl,
      customBaseUrl: j['customBaseUrl'] as String? ?? d.customBaseUrl,
      customModel: j['customModel'] as String? ?? d.customModel,
      ollamaModels: ((j['ollamaModels'] as List?) ?? const []).map((e) => e.toString()).toList(),
      systemPrompt: j['systemPrompt'] as String? ?? d.systemPrompt,
      temperature: (j['temperature'] as num?)?.toDouble() ?? d.temperature,
      enterToSend: j['enterToSend'] as bool? ?? d.enterToSend,
      showReasoning: j['showReasoning'] as bool? ?? d.showReasoning,
      fontScale: (j['fontScale'] as num?)?.toDouble() ?? d.fontScale,
      userName: j['userName'] as String? ?? d.userName,
      sidebarCollapsed: j['sidebarCollapsed'] as bool? ?? d.sidebarCollapsed,
      compactMode: j['compactMode'] as bool? ?? d.compactMode,
    );
  }
}
