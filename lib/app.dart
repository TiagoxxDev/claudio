import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';

class ClaudioApp extends StatelessWidget {
  final AppState state;

  const ClaudioApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final mode = switch (state.settings.themeMode) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        return MaterialApp(
          title: 'Claudio',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: buildTheme(Palette.light, state.settings.fontScale),
          darkTheme: buildTheme(Palette.dark, state.settings.fontScale),
          scrollBehavior: const _AppScrollBehavior(),
          home: HomeScreen(state: state),
        );
      },
    );
  }
}

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

/// Pequeno só de apoio ao texto serifado nas telas.
class SerifText extends StatelessWidget {
  final String text;
  final double size;
  final FontWeight weight;
  final Color? color;
  final TextAlign align;
  final double height;

  const SerifText(
    this.text, {
    super.key,
    this.size = 28,
    this.weight = FontWeight.w500,
    this.color,
    this.align = TextAlign.center,
    this.height = 1.2,
  });

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Text(
      text,
      textAlign: align,
      style: Type.serif(size, weight: weight, color: color ?? palette.text, height: height),
    );
  }
}
