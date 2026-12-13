import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../models/message.dart';
import '../state/app_state.dart';
import '../services/attachments.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'model_menu.dart';
import 'settings_sheet.dart';

class Composer extends StatefulWidget {
  final AppState state;
  final bool welcome;

  const Composer({super.key, required this.state, this.welcome = false});

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _controller = TextEditingController();
  late final FocusNode _focus = FocusNode(onKeyEvent: _onKey);
  final _attachments = <Attachment>[];
  bool _picking = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.enter) {
        final shift = HardwareKeyboard.instance.isShiftPressed;
        if (!shift && widget.state.settings.enterToSend) {
          _send();
          return KeyEventResult.handled;
        }
      }
      if (event.logicalKey == LogicalKeyboardKey.escape && widget.state.busy) {
        widget.state.stop();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _send() {
    if (widget.state.busy) return;
    final text = _controller.text;
    final atts = List<Attachment>.from(_attachments);
    if (text.trim().isEmpty && atts.isEmpty) return;
    _controller.clear();
    setState(() => _attachments.clear());
    unawaited(widget.state.send(text, atts));
    _focus.requestFocus();
  }

  Future<void> _pick() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final result = await pickAttachments();
      if (!mounted) return;
      if (result.error != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(result.error!)));
      }
      if (result.attachments.isNotEmpty) {
        setState(() => _attachments.addAll(result.attachments));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final settings = widget.state.settings;
    final hasImages = _attachments.any((a) => a.isImage);
    final visionWarning = hasImages && !settings.model.vision;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, widget.welcome ? 8 : 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (visionWarning)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(Icons.visibility_off_outlined, size: 13, color: p.faint),
                      const SizedBox(width: 6),
                      Text(
                        settings.language == 'pt'
                            ? 'Este modelo não lê imagens.'
                            : 'This model cannot read images.',
                        style: Type.sans(11.5, color: p.faint),
                      ),
                    ],
                  ),
                ),
              Container(
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: p.isDark ? 0.18 : 0.035),
                      blurRadius: 14,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_attachments.isNotEmpty) _attachmentStrip(p),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 10, 6),
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        minLines: 1,
                        maxLines: 6,
                        autofocus: widget.welcome,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        style: Type.sans(15.2, height: 1.5, color: p.text),
                        cursorColor: p.accent,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: widget.welcome ? L.t('placeholder') : L.t('placeholder'),
                          hintStyle: Type.sans(15.2, color: p.faint),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      child: Row(
                        children: [
                          _RoundIcon(
                            icon: _picking ? Icons.hourglass_empty_rounded : Icons.add_rounded,
                            tooltip: L.t('attach'),
                            onTap: _pick,
                          ),
                          const SizedBox(width: 2),
                          _RoundIcon(
                            icon: Icons.tune_rounded,
                            tooltip: L.t('settings'),
                            onTap: () => openSettings(context, widget.state),
                          ),
                          const Spacer(),
                          _ModelPill(state: widget.state),
                          const SizedBox(width: 6),
                          _sendButton(p),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                L.t('disclaimer'),
                textAlign: TextAlign.center,
                style: Type.sans(10.8, color: p.faint),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachmentStrip(Palette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < _attachments.length; i++) _attachmentChip(i, p),
        ],
      ),
    );
  }

  Widget _attachmentChip(int index, Palette p) {
    final att = _attachments[index];
    final isImage = att.isImage && att.base64 != null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (isImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.memory(base64Decode(att.base64!), width: 58, height: 58, fit: BoxFit.cover),
          )
        else
          Container(
            height: 34,
            constraints: const BoxConstraints(maxWidth: 210),
            padding: const EdgeInsets.fromLTRB(9, 0, 24, 0),
            decoration: BoxDecoration(
              color: p.hover,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.description_outlined, size: 14, color: p.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(att.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: Type.sans(12, color: p.text)),
                ),
              ],
            ),
          ),
        Positioned(
          top: isImage ? -6 : -6,
          right: -6,
          child: GestureDetector(
            onTap: () => setState(() => _attachments.removeAt(index)),
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: p.isDark ? const Color(0xFF4A4842) : const Color(0xFF3B3934),
                shape: BoxShape.circle,
                border: Border.all(color: p.surface, width: 1.5),
              ),
              child: const Icon(Icons.close_rounded, size: 11, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sendButton(Palette p) {
    final busy = widget.state.busy;
    final canSend = busy || _controller.text.trim().isNotEmpty || _attachments.isNotEmpty;
    return Tooltip(
      message: busy ? L.t('stopTip') : L.t('send'),
      child: InkWell(
        onTap: busy ? widget.state.stop : (canSend ? _send : null),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: canSend ? p.text : p.border,
            shape: BoxShape.circle,
          ),
          child: busy
              ? Icon(Icons.stop_rounded, size: 18, color: p.bg)
              : Icon(Icons.arrow_upward_rounded, size: 18, color: canSend ? p.bg : p.faint),
        ),
      ),
    );
  }
}

class _ModelPill extends StatelessWidget {
  final AppState state;

  const _ModelPill({required this.state});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final model = state.settings.model;
    return InkWell(
      onTap: () => showModelPicker(context, state, onSettings: () => openSettings(context, state)),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (model.free)
              Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: Text(
                model.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Type.sans(12.2, weight: FontWeight.w500, color: p.muted),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: p.faint),
          ],
        ),
      ),
    );
  }
}

class _RoundIcon extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundIcon({required this.icon, required this.tooltip, required this.onTap});

  @override
  State<_RoundIcon> createState() => _RoundIconState();
}

class _RoundIconState extends State<_RoundIcon> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hover ? p.hover : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(widget.icon, size: 18, color: _hover ? p.text : p.muted),
          ),
        ),
      ),
    );
  }
}
