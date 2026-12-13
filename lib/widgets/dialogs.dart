import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? confirmLabel,
  bool danger = false,
}) async {
  final palette = Palette.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: palette.surface,
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      title: Text(title, style: Type.sans(17, weight: FontWeight.w600, color: palette.text)),
      content: message == null
          ? null
          : Text(message, style: Type.sans(14, color: palette.muted, height: 1.5)),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: palette.muted),
          child: Text(L.t('cancel'), style: Type.sans(13.5, weight: FontWeight.w500, color: palette.muted)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: danger ? palette.danger : palette.text,
            foregroundColor: danger ? Colors.white : palette.bg,
            elevation: 0,
          ),
          child: Text(confirmLabel ?? L.t('delete'),
              style: Type.sans(13.5, weight: FontWeight.w600)),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<String?> promptDialog(
  BuildContext context, {
  required String title,
  required String initial,
  required String hint,
}) async {
  final palette = Palette.of(context);
  final controller = TextEditingController(text: initial);
  controller.selection = TextSelection(baseOffset: 0, extentOffset: initial.length);

  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: palette.surface,
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      title: Text(title, style: Type.sans(17, weight: FontWeight.w600, color: palette.text)),
      content: SizedBox(
        width: 380,
        child: TextField(
          controller: controller,
          autofocus: true,
          style: Type.sans(14.5, color: palette.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: Type.sans(14, color: palette.faint),
            filled: true,
            fillColor: palette.bg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: palette.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: palette.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: palette.accent),
            ),
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(L.t('cancel'), style: Type.sans(13.5, color: palette.muted)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          style: FilledButton.styleFrom(
            backgroundColor: palette.text,
            foregroundColor: palette.bg,
            elevation: 0,
          ),
          child: Text(L.t('save'), style: Type.sans(13.5, weight: FontWeight.w600)),
        ),
      ],
    ),
  );
  return result;
}
