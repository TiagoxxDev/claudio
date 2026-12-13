import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/providers.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';

Future<void> showModelPicker(
  BuildContext context,
  AppState state, {
  VoidCallback? onSettings,
}) async {
  final width = MediaQuery.of(context).size.width;
  final p = Palette.of(context);
  final list = _ModelList(state: state, onSettings: onSettings);

  if (width >= 760) {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      builder: (context) => Align(
        alignment: const Alignment(0, -0.35),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 430,
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 30, offset: const Offset(0, 10)),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: list,
          ),
        ),
      ),
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border.all(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(top: false, child: list),
      ),
    );
  }
}

class _ModelList extends StatelessWidget {
  final AppState state;
  final VoidCallback? onSettings;

  const _ModelList({required this.state, this.onSettings});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final settings = state.settings;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 10, 6),
          child: Row(
            children: [
              Text(L.t('model'), style: Type.sans(13, weight: FontWeight.w600, color: p.muted)),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, size: 18, color: p.faint),
                splashRadius: 16,
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
            shrinkWrap: true,
            children: [
              for (final provider in kProviders)
                if (provider.models.isNotEmpty || provider.discoverable || provider.isCustom)
                  _providerGroup(context, p, provider, settings),
            ],
          ),
        ),
        if (onSettings != null)
          InkWell(
            onTap: () {
              Navigator.of(context).pop();
              onSettings!.call();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: p.border))),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, size: 15, color: p.muted),
                  const SizedBox(width: 8),
                  Text(
                    L.t('settings'),
                    style: Type.sans(12.5, weight: FontWeight.w500, color: p.muted),
                  ),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded, size: 17, color: p.faint),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _providerGroup(BuildContext context, Palette p, ProviderDef provider, dynamic settings) {
    final selectedProvider = settings.providerId == provider.id;
    final models = _modelsFor(provider, settings);
    final missingKey = provider.requiresKey && (settings.keys[provider.id] ?? '').toString().trim().isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 5),
          child: Row(
            children: [
              Text(
                provider.name.toUpperCase(),
                style: Type.sans(10.5, weight: FontWeight.w600, color: p.faint, letterSpacing: 0.5),
              ),
              if (provider.id == 'pollinations') ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(4)),
                  child: Text(L.t('freeBadge'),
                      style: Type.sans(8.5, weight: FontWeight.w700, color: p.accent, letterSpacing: 0.4)),
                ),
              ],
              const Spacer(),
              if (missingKey)
                Text(L.t('needsKey'), style: Type.sans(9.5, color: p.faint)),
            ],
          ),
        ),
        if (models.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Text(
              provider.id == 'ollama'
                  ? L.t('detectOllama')
                  : provider.id == 'custom'
                      ? L.t('customProviderHint')
                      : L.t('noKeyNeeded'),
              style: Type.sans(11.5, color: p.faint),
            ),
          ),
        for (final model in models)
          _row(context, p, provider, model, selectedProvider && settings.modelId == model.id),
      ],
    );
  }

  List<ModelDef> _modelsFor(ProviderDef provider, dynamic settings) {
    if (provider.id == 'ollama') {
      final all = (settings.ollamaModels as List)
          .map<ModelDef>((m) => ModelDef(id: m.toString(), label: m.toString(), providerId: 'ollama', free: true))
          .toList();
      final local = all.where((m) => m.id.startsWith('claudio')).toList();
      if (local.isNotEmpty) {
        return [
          ModelDef(
            id: local.first.id,
            label: 'Claudio',
            providerId: 'ollama',
            free: true,
            note: L.t('localNote'),
          ),
        ];
      }
      return all;
    }
    if (provider.id == 'custom') {
      final name = settings.customModel.toString().trim();
      if (name.isEmpty) return const [];
      return [ModelDef(id: name, label: name, providerId: 'custom')];
    }
    final models = List<ModelDef>.from(provider.models);
    final current = settings.modelId.toString();
    if (settings.providerId == provider.id &&
        current.trim().isNotEmpty &&
        !models.any((m) => m.id == current)) {
      models.insert(0, ModelDef(id: current, label: current, providerId: provider.id));
    }
    return models;
  }

  Widget _row(BuildContext context, Palette p, ProviderDef provider, ModelDef model, bool selected) {
    return InkWell(
      onTap: () {
        state.setModel(provider.id, model.id);
        Navigator.of(context).pop();
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.hover : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    model.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Type.sans(13.3, weight: selected ? FontWeight.w600 : FontWeight.w500, color: p.text),
                  ),
                  if (model.note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(model.note!, style: Type.sans(10.8, color: p.faint)),
                    )
                  else if (model.free && provider.id == 'ollama')
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(L.t('unlimited'), style: Type.sans(10.8, color: p.faint)),
                    )
                  else if (model.free && provider.id == 'pollinations')
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(L.t('daily100'), style: Type.sans(10.8, color: p.faint)),
                    ),
                ],
              ),
            ),
            if (model.free) ...[
              _badge(p, L.t('freeBadge'), p.accentSoft, p.accent),
              const SizedBox(width: 8),
            ],
            if (model.vision) ...[
              Icon(Icons.image_outlined, size: 14, color: p.faint),
              const SizedBox(width: 8),
            ],
            if (selected)
              Icon(Icons.check_rounded, size: 17, color: p.accent)
            else
              const SizedBox(width: 17),
          ],
        ),
      ),
    );
  }

  Widget _badge(Palette p, String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(text, style: Type.sans(8.5, weight: FontWeight.w700, color: fg, letterSpacing: 0.4)),
    );
  }
}
