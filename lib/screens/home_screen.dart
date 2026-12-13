import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../theme/palette.dart';
import '../widgets/chat_view.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/sidebar.dart';

class HomeScreen extends StatefulWidget {
  final AppState state;

  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _scaffold = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      widget.state.flush();
    }
  }

  void _toggleSidebar() {
    final s = widget.state.settings;
    widget.state.updateSettings(s.copyWith(sidebarCollapsed: !s.sidebarCollapsed));
  }

  void _openSettings() => openSettings(context, widget.state);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final state = widget.state;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final collapsed = wide && state.settings.sidebarCollapsed;

        final sidebar = Sidebar(
          state: state,
          collapsed: collapsed,
          onToggleCollapse: _toggleSidebar,
          onOpenSettings: _openSettings,
          onNavigate: () => _scaffold.currentState?.closeDrawer(),
        );

        return Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.keyK, control: true): _NewChatIntent(),
            SingleActivator(LogicalKeyboardKey.keyB, control: true): _ToggleSidebarIntent(),
            SingleActivator(LogicalKeyboardKey.comma, control: true): _SettingsIntent(),
          },
          child: Actions(
            actions: {
              _NewChatIntent: CallbackAction<_NewChatIntent>(
                onInvoke: (_) {
                  state.newChat();
                  return null;
                },
              ),
              _ToggleSidebarIntent: CallbackAction<_ToggleSidebarIntent>(
                onInvoke: (_) {
                  _toggleSidebar();
                  return null;
                },
              ),
              _SettingsIntent: CallbackAction<_SettingsIntent>(
                onInvoke: (_) {
                  _openSettings();
                  return null;
                },
              ),
            },
            child: Scaffold(
              key: _scaffold,
              backgroundColor: p.bg,
              drawer: wide
                  ? null
                  : Drawer(
                      width: 300,
                      backgroundColor: p.sidebar,
                      shape: const RoundedRectangleBorder(),
                      child: Sidebar(
                        state: state,
                        inDrawer: true,
                        onToggleCollapse: () {},
                        onOpenSettings: _openSettings,
                        onNavigate: () => _scaffold.currentState?.closeDrawer(),
                      ),
                    ),
              body: SafeArea(
                child: Row(
                  children: [
                    if (wide) sidebar,
                    if (wide) VerticalDivider(width: 1, thickness: 1, color: p.border),
                    Expanded(
                      child: ChatView(
                        state: state,
                        onMenu: wide ? null : () => _scaffold.currentState?.openDrawer(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NewChatIntent extends Intent {
  const _NewChatIntent();
}

class _ToggleSidebarIntent extends Intent {
  const _ToggleSidebarIntent();
}

class _SettingsIntent extends Intent {
  const _SettingsIntent();
}
