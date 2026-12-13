import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../models/message.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'markdown_view.dart';

class MessageTile extends StatelessWidget {
  final ChatMessage message;
  final bool isLast;
  final bool busy;
  final AppState state;
  final double scale;

  const MessageTile({
    super.key,
    required this.message,
    required this.isLast,
    required this.busy,
    required this.state,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: message.isUser ? 18 : 26),
      child: message.isUser ? _user(context, p) : _assistant(context, p),
    );
  }

  Widget _user(BuildContext context, Palette p) {
    final width = MediaQuery.of(context).size.width;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: width > 900 ? 620 : width * 0.82),
        padding: const EdgeInsets.fromLTRB(16, 11, 16, 12),
        decoration: BoxDecoration(
          color: p.bubble,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.attachments.isNotEmpty) ...[
              _attachments(context, p),
              const SizedBox(height: 8),
            ],
            if (message.content.trim().isNotEmpty)
              SelectableText(
                message.content,
                style: Type.sans(15.2 * scale, height: 1.55, color: p.text),
              ),
          ],
        ),
      ),
    );
  }

  Widget _attachments(BuildContext context, Palette p) {
    final images = message.attachments.where((a) => a.isImage && a.base64 != null).toList();
    final files = message.attachments.where((a) => !a.isImage || a.base64 == null).toList();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final img in images)
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              base64Decode(img.base64!),
              width: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fileChip(p, img),
            ),
          ),
        for (final file in files) _fileChip(p, file),
      ],
    );
  }

  Widget _fileChip(Palette p, Attachment file) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 240),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: p.isDark ? p.hover : Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.description_outlined, size: 15, color: p.muted),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Type.sans(12.3, color: p.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _assistant(BuildContext context, Palette p) {
    final showThinking = state.settings.showReasoning && message.reasoning.trim().isNotEmpty;
    final streaming = busy && isLast;
    final hasContent = message.content.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showThinking) ...[
          ThinkingBlock(text: message.reasoning, streaming: streaming, palette: p, scale: scale),
          const SizedBox(height: 10),
        ],
        if (!hasContent && streaming) const TypingDots(),
        if (hasContent)
          message.error && message.content.length < 300
              ? _errorBox(p)
              : MarkdownView(data: message.content, scale: scale),
        const SizedBox(height: 4),
        _actions(context, p, streaming),
      ],
    );
  }

  Widget _errorBox(Palette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.danger.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.danger.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 16, color: p.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message.content, style: Type.sans(13.5 * scale, color: p.text, height: 1.5)),
          ),
        ],
      ),
    );
  }

  Widget _actions(BuildContext context, Palette p, bool streaming) {
    if (streaming) {
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            Text(L.t('writing'), style: Type.sans(11.5, color: p.faint)),
          ],
        ),
      );
    }
    return Row(
      children: [
        _Action(
          icon: Icons.copy_rounded,
          tooltip: L.t('copy'),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: message.content));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(L.t('copied')), duration: const Duration(seconds: 1)));
          },
        ),
        if (isLast && !busy)
          _Action(
            icon: Icons.refresh_rounded,
            tooltip: L.t('retryHint'),
            onTap: state.regenerate,
          ),
        const Spacer(),
        if (message.model != null && message.model!.isNotEmpty)
          Text(
            message.model!,
            style: Type.sans(10.8, color: p.faint),
          ),
      ],
    );
  }
}

class _Action extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _Action({required this.icon, required this.tooltip, required this.onTap});

  @override
  State<_Action> createState() => _ActionState();
}

class _ActionState extends State<_Action> {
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
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Icon(widget.icon, size: 15, color: _hover ? p.text : p.faint),
          ),
        ),
      ),
    );
  }
}

class ThinkingBlock extends StatefulWidget {
  final String text;
  final bool streaming;
  final Palette palette;
  final double scale;

  const ThinkingBlock({
    super.key,
    required this.text,
    required this.streaming,
    required this.palette,
    this.scale = 1.0,
  });

  @override
  State<ThinkingBlock> createState() => _ThinkingBlockState();
}

class _ThinkingBlockState extends State<ThinkingBlock> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.isDark ? p.surface.withValues(alpha: 0.5) : p.codeBg.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.streaming)
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.6, color: p.accent),
                    )
                  else
                    Icon(Icons.psychology_outlined, size: 15, color: p.muted),
                  const SizedBox(width: 8),
                  Text(
                    widget.streaming ? '${L.t('think')}…' : L.t('thinking'),
                    style: Type.sans(12.3, weight: FontWeight.w500, color: p.muted),
                  ),
                  const SizedBox(width: 4),
                  Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 16, color: p.faint),
                ],
              ),
            ),
          ),
          if (_open)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 240),
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: SingleChildScrollView(
                child: SelectableText(
                  widget.text,
                  style: Type.sans(12.8 * widget.scale, color: p.muted, height: 1.55),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          children: List.generate(3, (i) {
            final t = (_c.value - i * 0.18) % 1.0;
            final opacity = 0.25 + 0.65 * (1 - (t * 2 - 1).abs()).clamp(0.0, 1.0);
            return Container(
              width: 5.5,
              height: 5.5,
              margin: const EdgeInsets.only(right: 4, top: 4, bottom: 8),
              decoration: BoxDecoration(
                color: p.faint.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
