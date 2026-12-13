import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../models/app_settings.dart';
import '../models/providers.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';

Future<void> openSettings(BuildContext context, AppState state) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    builder: (context) => SettingsSheet(state: state),
  );
}

class SettingsSheet extends StatefulWidget {
  final AppState state;

  const SettingsSheet({super.key, required this.state});

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late AppSettings _draft = widget.state.settings;
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.state.settings.userName);
  late final TextEditingController _promptCtrl =
      TextEditingController(text: widget.state.settings.systemPrompt);
  late final TextEditingController _keyCtrl =
      TextEditingController(text: widget.state.settings.apiKey);
  late final TextEditingController _ollamaCtrl =
      TextEditingController(text: widget.state.settings.ollamaBaseUrl);
  late final TextEditingController _customUrlCtrl =
      TextEditingController(text: widget.state.settings.customBaseUrl);
  late final TextEditingController _customModelCtrl =
      TextEditingController(text: widget.state.settings.customModel);

  bool _showKey = false;
  bool _detecting = false;
  String? _keyError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _promptCtrl.dispose();
    _keyCtrl.dispose();
    _ollamaCtrl.dispose();
    _customUrlCtrl.dispose();
    _customModelCtrl.dispose();
    super.dispose();
  }

  void _setProvider(String id) {
    final p = providerById(id);
    var model = _draft.modelId;
    if (p.models.isNotEmpty) model = p.models.first.id;
    if (id == 'custom') model = _draft.customModel;
    if (id == 'ollama') model = _draft.ollamaModels.isNotEmpty ? _draft.ollamaModels.first : '';
    setState(() {
      _draft = _draft.copyWith(providerId: id, modelId: model);
      _keyCtrl.text = _draft.keys[id] ?? '';
      _keyError = null;
    });
  }

  String get _codePrompt => L.pt
      ? 'Você é um engenheiro de software sênior. Explique com precisão, mostre código completo e aponte riscos e testes.'
      : 'You are a senior software engineer. Explain precisely, show complete code, and point out risks and tests.';

  void _applyPrompt(String text) {
    _promptCtrl.text = text;
    setState(() => _draft = _draft.copyWith(systemPrompt: text));
  }

  String _hintFor(String providerId) {
    switch (providerId) {
      case 'pollinations':
        return L.t('hintPollinations');
      case 'ollama':
        return L.t('hintOllama');
      case 'custom':
        return L.t('hintCustom');
    }
    return '';
  }

  Future<void> _detectOllama() async {
    setState(() => _detecting = true);
    final error = await widget.state.detectOllama();
    if (!mounted) return;
    setState(() {
      _detecting = false;
      _draft = _draft.copyWith(
        ollamaModels: widget.state.settings.ollamaModels,
        modelId: widget.state.settings.modelId,
      );
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(error ?? '${_draft.ollamaModels.length} ${L.t('ollamaFound')}'),
      ));
  }

  Future<void> _save() async {
    if (_draft.provider.isCustom && _draft.customModel.trim().isEmpty) {
      setState(() => _keyError = L.t('emptyModelName'));
      return;
    }
    await widget.state.updateSettings(_draft);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final width = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: p.surface,
      insetPadding: EdgeInsets.symmetric(horizontal: width < 720 ? 10 : 40, vertical: 22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 660, maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(p),
            Divider(height: 1, color: p.border),
            Flexible(child: _body(p)),
            Divider(height: 1, color: p.border),
            _footer(p),
          ],
        ),
      ),
    );
  }

  Widget _header(Palette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 16, 10, 14),
      child: Row(
        children: [
          Text(L.t('settings'), style: Type.sans(16.5, weight: FontWeight.w600, color: p.text)),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, size: 19, color: p.faint),
            splashRadius: 18,
          ),
        ],
      ),
    );
  }

  Widget _footer(Palette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          if (_keyError != null)
            Expanded(
              child: Text(_keyError!, style: Type.sans(11.5, color: p.danger)),
            )
          else
            const Spacer(),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(L.t('cancel'), style: Type.sans(13, color: p.muted)),
          ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: p.text,
              foregroundColor: p.bg,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
            ),
            child: Text(L.t('save'), style: Type.sans(13, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _body(Palette p) {
    final provider = _draft.provider;
    final models = _draft.providerId == 'ollama'
        ? _draft.ollamaModels
        : provider.models.map((m) => m.id).toList();
    final keyMissing = provider.requiresKey && _draft.apiKey.trim().isEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
      children: [
        // ---------------------------------------------------------- aparência
        _section(p, L.t('appearance')),
        _rowLabel(p, L.t('theme')),
        Wrap(
          spacing: 6,
          children: [
            _pill(p, L.t('light'), _draft.themeMode == 'light', () => setState(() => _draft = _draft.copyWith(themeMode: 'light'))),
            _pill(p, L.t('dark'), _draft.themeMode == 'dark', () => setState(() => _draft = _draft.copyWith(themeMode: 'dark'))),
            _pill(p, L.t('system'), _draft.themeMode == 'system', () => setState(() => _draft = _draft.copyWith(themeMode: 'system'))),
          ],
        ),
        const SizedBox(height: 14),
        _rowLabel(p, L.t('language')),
        Wrap(
          spacing: 6,
          children: [
            _pill(p, 'Português', _draft.language == 'pt', () => setState(() => _draft = _draft.copyWith(language: 'pt'))),
            _pill(p, 'English', _draft.language == 'en', () => setState(() => _draft = _draft.copyWith(language: 'en'))),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _rowLabel(p, L.t('fontSize')),
            const Spacer(),
            Text('${(_draft.fontScale * 100).round()}%', style: Type.sans(11.5, color: p.faint)),
          ],
        ),
        Slider(
          value: _draft.fontScale.clamp(0.85, 1.3),
          min: 0.85,
          max: 1.3,
          divisions: 9,
          activeColor: p.accent,
          inactiveColor: p.border,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(fontScale: v)),
        ),

        // -------------------------------------------------------------- modelo
        _section(p, L.t('modelSection')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final prov in kProviders)
              _pill(
                p,
                prov.name,
                _draft.providerId == prov.id,
                () => _setProvider(prov.id),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (provider.id == 'custom') ...[
          _field(
            p,
            label: L.t('baseUrl'),
            controller: _customUrlCtrl,
            hint: L.t('customProviderHint'),
            onChanged: (v) => _draft = _draft.copyWith(customBaseUrl: v),
          ),
          const SizedBox(height: 10),
          _field(
            p,
            label: L.t('customModel'),
            controller: _customModelCtrl,
            hint: 'ex.: llama-3.3-70b',
            onChanged: (v) => _draft = _draft.copyWith(customModel: v, modelId: v),
          ),
        ] else if (provider.id == 'ollama') ...[
          _field(
            p,
            label: L.t('baseUrl'),
            controller: _ollamaCtrl,
            hint: 'http://127.0.0.1:11434/v1',
            onChanged: (v) => _draft = _draft.copyWith(ollamaBaseUrl: v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _detecting ? null : _detectOllama,
                icon: _detecting
                    ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5))
                    : Icon(Icons.refresh_rounded, size: 15, color: p.muted),
                label: Text(_detecting ? L.t('detecting') : L.t('detectOllama'),
                    style: Type.sans(12, color: p.text)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: p.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(width: 10),
              if (_draft.ollamaModels.isNotEmpty)
                Text('${_draft.ollamaModels.length} ${L.t('free')}',
                    style: Type.sans(11.5, color: p.faint)),
            ],
          ),
        ] else ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final model in provider.models)
                _pill(
                  p,
                  model.label,
                  _draft.modelId == model.id,
                  () => setState(() => _draft = _draft.copyWith(modelId: model.id)),
                ),
            ],
          ),
        ],
        if (provider.id == 'ollama')
          if (models.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in models)
                    _pill(p, m, _draft.modelId == m, () => setState(() => _draft = _draft.copyWith(modelId: m))),
                ],
              ),
            ),
        if (provider.requiresKey) ...[
          const SizedBox(height: 14),
          _field(
            p,
            label: L.t('apiKey'),
            controller: _keyCtrl,
            hint: keyMissing ? L.t('apiKeyHint') : '••••••••••••',
            obscure: !_showKey,
            suffix: IconButton(
              onPressed: () => setState(() => _showKey = !_showKey),
              icon: Icon(_showKey ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 16, color: p.faint),
            ),
            onChanged: (v) {
              final keys = {..._draft.keys, _draft.providerId: v};
              _draft = _draft.copyWith(keys: keys);
            },
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (keyMissing)
                Expanded(
                  child: Text(
                    L.t('apiKeyHint'),
                    style: Type.sans(11, color: p.faint),
                  ),
                )
              else
                const Spacer(),
              if (provider.keyUrl.isNotEmpty)
                InkWell(
                  onTap: () => _openKeyUrl(provider.keyUrl),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      L.t('getKey'),
                      style: Type.sans(11.5, weight: FontWeight.w500, color: p.accent),
                    ),
                  ),
                ),
            ],
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_hintFor(provider.id), style: Type.sans(11.2, color: p.faint, height: 1.45)),
        ),

        // --------------------------------------------------------- comportamento
        _section(p, L.t('behavior')),
        _field(
          p,
          label: L.t('yourName'),
          controller: _nameCtrl,
          hint: L.t('nameHint'),
          onChanged: (v) => _draft = _draft.copyWith(userName: v),
        ),
        const SizedBox(height: 10),
        _field(
          p,
          label: L.t('systemPrompt'),
          controller: _promptCtrl,
          hint: L.t('systemPromptHint'),
          maxLines: 4,
          onChanged: (v) => _draft = _draft.copyWith(systemPrompt: v),
        ),
        const SizedBox(height: 10),
        _rowLabel(p, L.t('presets')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _pill(p, L.t('presetDefault'), false,
                () => _applyPrompt(AppSettings.defaultSystemPrompt)),
            _pill(p, L.t('presetCode'), false, () => _applyPrompt(_codePrompt)),
            _pill(p, L.t('presetGame'), false, () => _applyPrompt(L.t('promptGame'))),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _rowLabel(p, L.t('temperature')),
            const Spacer(),
            Text(_draft.temperature.toStringAsFixed(2), style: Type.sans(11.5, color: p.faint)),
          ],
        ),
        Slider(
          value: _draft.temperature.clamp(0.0, 1.0),
          activeColor: p.accent,
          inactiveColor: p.border,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(temperature: v)),
        ),
        _switch(
          p,
          L.t('enterToSend'),
          L.t('enterHint'),
          _draft.enterToSend,
          (v) => setState(() => _draft = _draft.copyWith(enterToSend: v)),
        ),
        _switch(
          p,
          L.t('showReasoning'),
          null,
          _draft.showReasoning,
          (v) => setState(() => _draft = _draft.copyWith(showReasoning: v)),
        ),

        // ----------------------------------------------------------------- sobre
        _section(p, L.t('about')),
        Text(L.t('aboutText'), style: Type.sans(12.2, color: p.muted, height: 1.55)),
        const SizedBox(height: 8),
        Text('${L.t('version')} 1.0.0 · Flutter',
            style: Type.sans(11, color: p.faint)),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: p.surface,
                  title: Text(L.t('confirmDeleteAll'), style: Type.sans(15.5, weight: FontWeight.w600, color: p.text)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(L.t('cancel'), style: Type.sans(13, color: p.muted)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(L.t('deleteAll'), style: Type.sans(13, color: p.danger)),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                widget.state.deleteAll();
                if (mounted) Navigator.of(context).pop();
              }
            },
            icon: Icon(Icons.delete_outline_rounded, size: 16, color: p.danger),
            label: Text(L.t('deleteAll'), style: Type.sans(12.5, color: p.danger)),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
          ),
        ),
      ],
    );
  }

  Future<void> _openKeyUrl(String url) async {
    // Abre no navegador do sistema sem depender de contexto após await.
    await openUrlSafe(url);
  }

  Widget _section(Palette p, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: Type.sans(10.8, weight: FontWeight.w600, color: p.faint, letterSpacing: 0.6),
      ),
    );
  }

  Widget _rowLabel(Palette p, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: Type.sans(12.2, weight: FontWeight.w500, color: p.muted)),
    );
  }

  Widget _pill(Palette p, String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
        decoration: BoxDecoration(
          color: selected ? p.text : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? p.text : p.border),
        ),
        child: Text(
          label,
          style: Type.sans(12, weight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? p.bg : p.muted),
        ),
      ),
    );
  }

  Widget _field(
    Palette p, {
    required String label,
    required TextEditingController controller,
    String? hint,
    int maxLines = 1,
    bool obscure = false,
    Widget? suffix,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _rowLabel(p, label),
        TextField(
          controller: controller,
          maxLines: obscure ? 1 : maxLines,
          obscureText: obscure,
          onChanged: onChanged,
          style: Type.sans(13, color: p.text),
          cursorColor: p.accent,
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintStyle: Type.sans(12.5, color: p.faint),
            suffixIcon: suffix,
            filled: true,
            fillColor: p.isDark ? p.bg.withValues(alpha: 0.45) : p.bg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: BorderSide(color: p.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: BorderSide(color: p.accent.withValues(alpha: 0.7)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _switch(Palette p, String title, String? subtitle, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Type.sans(12.8, weight: FontWeight.w500, color: p.text)),
                if (subtitle != null)
                  Text(subtitle, style: Type.sans(11, color: p.faint)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: p.accent,
            activeTrackColor: p.accent.withValues(alpha: 0.4),
          ),
        ],
      ),
    );
  }
}

Future<void> openUrlSafe(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
}
