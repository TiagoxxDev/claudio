import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../models/conversation.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'dialogs.dart';
import 'sunburst.dart';

class Sidebar extends StatefulWidget {
  final AppState state;
  final bool collapsed;
  final bool inDrawer;
  final VoidCallback onToggleCollapse;
  final VoidCallback onOpenSettings;
  final VoidCallback? onNavigate;

  const Sidebar({
    super.key,
    required this.state,
    required this.onToggleCollapse,
    required this.onOpenSettings,
    this.collapsed = false,
    this.inDrawer = false,
    this.onNavigate,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _go() => widget.onNavigate?.call();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    if (widget.collapsed && !widget.inDrawer) return _rail(p);

    final width = widget.inDrawer ? 300.0 : 276.0;
    return Container(
      width: width,
      color: p.sidebar,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
              child: Row(
                children: [
                  const Sunburst(size: 21),
                  const SizedBox(width: 8),
                  Text(
                    'Claudio',
                    style: Type.serif(19, weight: FontWeight.w600, color: p.text, height: 1.1),
                  ),
                  const Spacer(),
                  _HoverBtn(
                    icon: widget.inDrawer ? Icons.close_rounded : Icons.menu_open_rounded,
                    tooltip: widget.inDrawer ? L.t('cancel') : L.t('collapse'),
                    onTap: widget.inDrawer ? _go : widget.onToggleCollapse,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: _NewChatButton(
                label: L.t('newChat'),
                onTap: () {
                  widget.state.newChat();
                  _go();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: _SearchBox(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(child: _list(p)),
            _footer(p),
          ],
        ),
      ),
    );
  }

  Widget _rail(Palette p) {
    return Container(
      width: 64,
      color: p.sidebar,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 14),
            IconButton(
              tooltip: L.t('expand'),
              onPressed: widget.onToggleCollapse,
              icon: const Sunburst(size: 22),
            ),
            const SizedBox(height: 8),
            _HoverBtn(
              icon: Icons.edit_square,
              tooltip: L.t('newChat'),
              onTap: () => widget.state.newChat(),
            ),
            const SizedBox(height: 4),
            _HoverBtn(
              icon: Icons.search_rounded,
              tooltip: L.t('search'),
              onTap: widget.onToggleCollapse,
            ),
            const Spacer(),
            _HoverBtn(icon: Icons.settings_outlined, tooltip: L.t('settings'), onTap: widget.onOpenSettings),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _list(Palette p) {
    final results = widget.state.search(_query);
    if (results.isEmpty) {
      return const SizedBox.shrink();
    }

    if (_query.isNotEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
        children: [
          _SectionLabel(text: '${results.length} ${L.t('chatsCount')}', palette: p),
          for (final c in results) _tile(c, p),
        ],
      );
    }

    final pinned = results.where((c) => c.pinned).toList();
    final rest = results.where((c) => !c.pinned).toList();
    final groups = <String, List<Conversation>>{};
    for (final c in rest) {
      groups.putIfAbsent(_bucket(c.updatedAt), () => []).add(c);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 12),
      children: [
        if (pinned.isNotEmpty) ...[
          _SectionLabel(text: L.t('pinned'), palette: p),
          for (final c in pinned) _tile(c, p),
          const SizedBox(height: 6),
        ],
        for (final entry in groups.entries) ...[
          _SectionLabel(text: entry.key, palette: p),
          for (final c in entry.value) _tile(c, p),
        ],
      ],
    );
  }

  String _bucket(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff <= 0) return L.t('today');
    if (diff == 1) return L.t('yesterday');
    if (diff < 7) return L.t('last7');
    if (diff < 30) return L.t('last30');
    return L.t('older');
  }

  Widget _tile(Conversation c, Palette p) {
    return _ChatTile(
      conversation: c,
      selected: widget.state.currentId == c.id,
      palette: p,
      onTap: () {
        HapticFeedback.selectionClick();
        widget.state.open(c.id);
        _go();
      },
      onRename: () async {
        final title = await promptDialog(
          context,
          title: L.t('rename'),
          initial: c.title,
          hint: L.t('renameHint'),
        );
        if (title != null) widget.state.rename(c.id, title);
      },
      onDelete: () async {
        final ok = await confirmDialog(context, title: L.t('confirmDelete'));
        if (ok) widget.state.delete(c.id);
      },
      onPin: () => widget.state.togglePin(c.id),
      onExport: () async {
        final text = widget.state.exportConversation(c);
        await Clipboard.setData(ClipboardData(text: text));
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(L.t('exported'))));
      },
    );
  }

  Widget _footer(Palette p) {
    final name = widget.state.settings.userName.trim();
    final label = name.isEmpty ? L.t('account') : name;
    final initial = label.isEmpty ? '?' : label.substring(0, 1).toUpperCase();
    final provider = widget.state.settings.provider;
    final plan = provider.id == 'ollama'
        ? '${L.t('free')} · ${L.t('unlimited')}'
        : provider.id == 'pollinations'
            ? '${L.t('free')} · ${L.t('daily100')}'
            : L.t('free');

    return Column(
      children: [
        Divider(height: 1, color: p.border.withValues(alpha: 0.7)),
        InkWell(
          onTap: widget.onOpenSettings,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initial,
                    style: Type.sans(12, weight: FontWeight.w600, color: p.accent),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: Type.sans(13, weight: FontWeight.w500, color: p.text)),
                      const SizedBox(height: 1),
                      Text(plan,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: Type.sans(10.5, color: p.faint)),
                    ],
                  ),
                ),
                Icon(Icons.settings_outlined, size: 17, color: p.faint),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Palette palette;

  const _SectionLabel({required this.text, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
      child: Text(
        text,
        style: Type.sans(10.8, weight: FontWeight.w600, color: palette.faint, letterSpacing: 0.3),
      ),
    );
  }
}

class _NewChatButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _NewChatButton({required this.label, required this.onTap});

  @override
  State<_NewChatButton> createState() => _NewChatButtonState();
}

class _NewChatButtonState extends State<_NewChatButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Material(
      color: _hover ? (p.isDark ? p.hover : Colors.white) : (p.isDark ? p.surface : Colors.white),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Icon(Icons.add_rounded, size: 18, color: p.text),
              const SizedBox(width: 8),
              Text(widget.label, style: Type.sans(13.2, weight: FontWeight.w500, color: p.text)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBox extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchBox({required this.controller, required this.onChanged});

  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: p.isDark ? p.hover : Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _focus ? p.accent.withValues(alpha: 0.6) : Colors.transparent),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 16, color: p.faint),
          const SizedBox(width: 6),
          Expanded(
            child: Focus(
              onFocusChange: (v) => setState(() => _focus = v),
              child: TextField(
                controller: widget.controller,
                onChanged: widget.onChanged,
                style: Type.sans(12.8, color: p.text),
                cursorColor: p.accent,
                cursorHeight: 14,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: L.t('search'),
                  hintStyle: Type.sans(12.8, color: p.faint),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),
          if (widget.controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                widget.controller.clear();
                widget.onChanged('');
                setState(() {});
              },
              child: Icon(Icons.close_rounded, size: 14, color: p.faint),
            ),
        ],
      ),
    );
  }
}

class _ChatTile extends StatefulWidget {
  final Conversation conversation;
  final bool selected;
  final Palette palette;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onPin;
  final VoidCallback onExport;

  const _ChatTile({
    required this.conversation,
    required this.selected,
    required this.palette,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
    required this.onPin,
    required this.onExport,
  });

  @override
  State<_ChatTile> createState() => _ChatTileState();
}

class _ChatTileState extends State<_ChatTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bg = widget.selected ? p.selected : (_hover ? p.hover : Colors.transparent);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 34,
              child: Row(
                children: [
                  const SizedBox(width: 10),
                  if (widget.conversation.pinned) ...[
                    Icon(Icons.push_pin_rounded, size: 12, color: p.faint),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      widget.conversation.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Type.sans(
                        13,
                        weight: widget.selected ? FontWeight.w500 : FontWeight.w400,
                        color: p.text,
                      ),
                    ),
                  ),
                  if (_hover || widget.selected)
                    PopupMenuButton<String>(
                      tooltip: '',
                      padding: EdgeInsets.zero,
                      splashRadius: 14,
                      iconSize: 16,
                      icon: Icon(Icons.more_horiz_rounded, size: 16, color: p.faint),
                      color: p.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: p.border),
                      ),
                      onSelected: (value) {
                        switch (value) {
                          case 'rename':
                            widget.onRename();
                          case 'pin':
                            widget.onPin();
                          case 'export':
                            widget.onExport();
                          case 'delete':
                            widget.onDelete();
                        }
                      },
                      itemBuilder: (context) => [
                        _item('rename', L.t('rename'), Icons.edit_outlined, p),
                        _item(
                          'pin',
                          widget.conversation.pinned ? L.t('unpin') : L.t('pin'),
                          Icons.push_pin_outlined,
                          p,
                        ),
                        _item('export', L.t('export'), Icons.download_outlined, p),
                        _item('delete', L.t('delete'), Icons.delete_outline_rounded, p, danger: true),
                      ],
                    )
                  else
                    const SizedBox(width: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _item(String value, String label, IconData icon, Palette p, {bool danger = false}) {
    final color = danger ? p.danger : p.text;
    return PopupMenuItem<String>(
      value: value,
      height: 38,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Text(label, style: Type.sans(13, color: color)),
        ],
      ),
    );
  }
}

class _HoverBtn extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HoverBtn({required this.icon, required this.tooltip, required this.onTap});

  @override
  State<_HoverBtn> createState() => _HoverBtnState();
}

class _HoverBtnState extends State<_HoverBtn> {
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
          borderRadius: BorderRadius.circular(7),
          child: Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hover ? p.hover : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(widget.icon, size: 18, color: _hover ? p.text : p.muted),
          ),
        ),
      ),
    );
  }
}
