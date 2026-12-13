import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import '../theme/palette.dart';

class MarkdownView extends StatelessWidget {
  final String data;
  final double scale;

  const MarkdownView({super.key, required this.data, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final body = Type.sans(15.5 * scale, height: 1.62, color: p.text);

    final sheet = MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      p: body,
      pPadding: const EdgeInsets.only(bottom: 10),
      a: body.copyWith(color: p.accent, decoration: TextDecoration.underline, decorationColor: p.accent),
      em: body.copyWith(fontStyle: FontStyle.italic),
      strong: body.copyWith(fontWeight: FontWeight.w600, fontVariations: const [FontVariation('wght', 600)]),
      del: body.copyWith(decoration: TextDecoration.lineThrough),
      h1: Type.sans(23 * scale, weight: FontWeight.w600, color: p.text, height: 1.35),
      h1Padding: const EdgeInsets.only(top: 14, bottom: 6),
      h2: Type.sans(20 * scale, weight: FontWeight.w600, color: p.text, height: 1.35),
      h2Padding: const EdgeInsets.only(top: 12, bottom: 4),
      h3: Type.sans(17.5 * scale, weight: FontWeight.w600, color: p.text, height: 1.4),
      h3Padding: const EdgeInsets.only(top: 10, bottom: 4),
      h4: Type.sans(16 * scale, weight: FontWeight.w600, color: p.text),
      h5: Type.sans(15.5 * scale, weight: FontWeight.w600, color: p.text),
      h6: Type.sans(15.5 * scale, weight: FontWeight.w600, color: p.muted),
      blockquote: body.copyWith(color: p.muted),
      blockquotePadding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 3)),
      ),
      code: Type.mono(13.2 * scale, color: p.text, height: 1.5).copyWith(
        backgroundColor: p.codeBg,
      ),
      codeblockPadding: const EdgeInsets.all(0),
      codeblockDecoration: BoxDecoration(
        color: p.codeBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      listBullet: body,
      listIndent: 22,
      listBulletPadding: const EdgeInsets.only(right: 8),
      tableHead: Type.sans(13.5 * scale, weight: FontWeight.w600, color: p.text),
      tableBody: Type.sans(13.5 * scale, color: p.text),
      tableBorder: TableBorder.all(color: p.border, width: 1),
      tableCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      tableColumnWidth: const IntrinsicColumnWidth(),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.border, width: 1)),
      ),
      blockSpacing: 8,
      textAlign: WrapAlignment.start,
    );

    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: sheet,
      builders: {
        'pre': _CodeBlockBuilder(p, scale),
      },
      onTapLink: (text, href, title) {
        if (href == null) return;
        final uri = Uri.tryParse(href);
        if (uri == null) return;
        launchUrl(uri, mode: LaunchMode.externalApplication);
      },
    );
  }
}

class _CodeBlockBuilder extends MarkdownElementBuilder {
  final Palette palette;
  final double scale;

  _CodeBlockBuilder(this.palette, this.scale);

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final code = element.textContent.trimRight();
    var language = '';
    final cls = element.attributes['class'];
    if (cls != null && cls.startsWith('language-')) language = cls.substring(9);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: _CodeBlock(code: code, language: language, palette: palette, scale: scale),
    );
  }
}

class _CodeBlock extends StatelessWidget {
  final String code;
  final String language;
  final Palette palette;
  final double scale;

  const _CodeBlock({
    required this.code,
    required this.language,
    required this.palette,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.codeBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 7, 6, 7),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.border)),
            ),
            child: Row(
              children: [
                Text(
                  language.isEmpty ? 'código' : language,
                  style: Type.sans(11.5, weight: FontWeight.w500, color: palette.faint, letterSpacing: 0.2),
                ),
                const Spacer(),
                _CopyCodeButton(code: code, palette: palette),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: SelectableText(
                code,
                style: Type.mono(13.0 * scale, color: palette.text, height: 1.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyCodeButton extends StatelessWidget {
  final String code;
  final Palette palette;

  const _CopyCodeButton({required this.code, required this.palette});

  @override
  Widget build(BuildContext context) {
    return _HoverIcon(
      icon: Icons.copy_rounded,
      size: 15,
      color: palette.faint,
      tooltip: 'Copiar',
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: code));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Copiado'), duration: Duration(seconds: 1)));
      },
    );
  }
}

class _HoverIcon extends StatefulWidget {
  final IconData icon;
  final double size;
  final Color color;
  final String? tooltip;
  final VoidCallback onTap;

  const _HoverIcon({
    required this.icon,
    required this.size,
    required this.color,
    required this.onTap,
    this.tooltip,
  });

  @override
  State<_HoverIcon> createState() => _HoverIconState();
}

class _HoverIconState extends State<_HoverIcon> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final content = InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Icon(
          widget.icon,
          size: widget.size,
          color: _hover ? Theme.of(context).colorScheme.onSurface : widget.color,
        ),
      ),
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: widget.tooltip == null ? content : Tooltip(message: widget.tooltip!, child: content),
    );
  }
}
