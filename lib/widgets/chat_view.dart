import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../models/message.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'composer.dart';
import 'message_tile.dart';
import 'model_menu.dart';
import 'settings_sheet.dart';
import 'sunburst.dart';

class ChatView extends StatefulWidget {
  final AppState state;
  final VoidCallback? onMenu;

  const ChatView({super.key, required this.state, this.onMenu});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final _scroll = ScrollController();
  bool _stick = true;
  String? _convId;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    _stick = pos.maxScrollExtent - pos.pixels < 140;
  }

  void _toBottom({bool animate = false}) {
    if (!_scroll.hasClients) return;
    final target = _scroll.position.maxScrollExtent;
    if (animate) {
      _scroll.animateTo(target, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    } else {
      _scroll.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final state = widget.state;
    final conv = state.current;
    final messages = conv?.messages ?? const <ChatMessage>[];

    if (conv?.id != _convId) {
      _convId = conv?.id;
      _count = messages.length;
      _stick = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    }
    if (messages.length != _count) {
      final grew = messages.length > _count;
      _count = messages.length;
      if (grew) _stick = true;
      if (_stick) WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    }
    if (state.busy && _stick) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    }

    return Container(
      color: p.bg,
      child: Column(
        children: [
          _TopBar(state: state, onMenu: widget.onMenu),
          Expanded(
            child: messages.isEmpty
                ? _Welcome(state: state)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 770),
                          child: MessageTile(
                            key: ValueKey(message.id),
                            message: message,
                            isLast: index == messages.length - 1,
                            busy: state.busy,
                            state: state,
                            scale: state.settings.fontScale,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (messages.isNotEmpty) Composer(state: state),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final AppState state;
  final VoidCallback? onMenu;

  const _TopBar({required this.state, this.onMenu});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final conv = state.current;
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          if (onMenu != null)
            IconButton(
              onPressed: onMenu,
              icon: Icon(Icons.menu_rounded, size: 20, color: p.muted),
              splashRadius: 18,
            )
          else
            const SizedBox(width: 6),
          Expanded(
            child: Center(
              child: InkWell(
                onTap: () => showModelPicker(context, state, onSettings: () => openSettings(context, state)),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (state.settings.model.free)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          state.settings.model.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Type.sans(12.5, weight: FontWeight.w500, color: p.muted),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: p.faint),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: L.t('newChat'),
            onPressed: state.newChat,
            icon: Icon(Icons.edit_square, size: 18, color: p.muted),
            splashRadius: 18,
          ),
          if (conv != null && conv.messages.isNotEmpty)
            IconButton(
              tooltip: L.t('export'),
              onPressed: () async {
                final text = state.exportConversation(conv);
                await Clipboard.setData(ClipboardData(text: text));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(L.t('exported'))));
              },
              icon: Icon(Icons.ios_share_rounded, size: 17, color: p.muted),
              splashRadius: 18,
            ),
          const SizedBox(width: 2),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  final AppState state;

  const _Welcome({required this.state});

  String _greeting() {
    final hour = DateTime.now().hour;
    final base = hour < 5
        ? L.t('greetNight')
        : hour < 12
            ? L.t('greetMorning')
            : hour < 18
                ? L.t('greetAfternoon')
                : L.t('greetEvening');
    final name = state.settings.userName.trim();
    return name.isEmpty ? base : '$base, $name';
  }

  List<({String label, String prompt})> _suggestions() {
    if (L.pt) {
      return [
        (label: L.t('suggestion1'), prompt: 'Explique o que é injeção de dependência, com um exemplo curto em Dart.'),
        (label: L.t('suggestion2'), prompt: 'Escreva um e-mail profissional pedindo mais prazo para entregar o projeto.'),
        (label: L.t('suggestion3'), prompt: 'Resuma em 5 tópicos as ideias principais de um livro sobre hábitos.'),
        (label: L.t('suggestion4'), prompt: 'Monte um plano de 7 dias para aprender Flutter do zero.'),
      ];
    }
    return [
      (label: L.t('suggestion1'), prompt: 'Explain dependency injection with a short Dart example.'),
      (label: L.t('suggestion2'), prompt: 'Write a professional email asking for a project deadline extension.'),
      (label: L.t('suggestion3'), prompt: 'Summarize the main ideas of a book about habits in 5 bullets.'),
      (label: L.t('suggestion4'), prompt: 'Make a 7-day plan to learn Flutter from scratch.'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final suggestions = _suggestions();

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 38),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Sunburst(size: 30),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    _greeting(),
                    textAlign: TextAlign.center,
                    style: Type.serif(
                      32 * state.settings.fontScale,
                      weight: FontWeight.w500,
                      color: p.text,
                      height: 1.18,
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Composer(state: state, welcome: true),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 660),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in suggestions)
                        _SuggestionChip(
                          text: s.label,
                          palette: p,
                          onTap: () => state.send(s.prompt, const []),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SuggestionChip extends StatefulWidget {
  final String text;
  final Palette palette;
  final VoidCallback onTap;

  const _SuggestionChip({required this.text, required this.palette, required this.onTap});

  @override
  State<_SuggestionChip> createState() => _SuggestionChipState();
}

class _SuggestionChipState extends State<_SuggestionChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _hover ? p.accentSoft : (p.isDark ? p.surface.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.7)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _hover ? p.accent.withValues(alpha: 0.35) : p.border),
          ),
          child: Text(
            widget.text,
            style: Type.sans(11.8, color: p.muted, height: 1.35),
          ),
        ),
      ),
    );
  }
}
