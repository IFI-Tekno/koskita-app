import 'package:flutter/material.dart';

/// Token warna dan bentuk dari prototype (styles.css) dan DESIGN.md.
class K {
  static const bg = Color(0xFFF8F9F4);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1C1C1A);
  static const muted = Color(0xFF6E6E6E);
  static const line = Color(0xFFE5E2D8);
  static const inputLine = Color(0xFFD9D5C7);
  static const accent = Color(0xFF1F5E4A);
  static const accentDark = Color(0xFF194D3D);
  static const accentSoft = Color(0xFFE4EFE5);
  static const tintLine = Color(0xFFCFE0D3);
  static const secondary = Color(0xFF2F4858);
  static const ok = Color(0xFF2A7038);
  static const okBg = Color(0xFFE4EFE5);
  static const warn = Color(0xFF8A5A00);
  static const warnBg = Color(0xFFF5ECD9);
  static const warnInk = Color(0xFF5C3D00);
  static const bad = Color(0xFFB3261E);
  static const badBg = Color(0xFFF6E3E1);
  static const badInk = Color(0xFF7A1712);
  static const neutralBg = Color(0xFFECEAE0);
  static const segBg = Color(0xFFECEAE0);
  static const stepOff = Color(0xFFDEDBCE);
  static const dangerLine = Color(0xFFE8C6C3);
  static const dangerBg = Color(0xFFFFF8F7);
  // Label kunci kamar: krem kertas, sengaja beda dari kuning status Menunggu.
  static const tag = Color(0xFFFBF6EA);
  static const tagLine = Color(0xFFD3C8AE);

  static const font = 'PlusJakartaSans';

  static const rCard = 18.0;
  static const rControl = 12.0;
  static const pad = 16.0;

  // Transisi dari prototype: 220 ms, geser 18 px, cubic-bezier(.22,.7,.3,1).
  static const navCurve = Cubic(.22, .7, .3, 1);
  static const navDuration = Duration(milliseconds: 220);
  static const fadeDuration = Duration(milliseconds: 160);
}

/// Pindah layar seperti prototype: layar baru masuk dari 18 px sambil muncul (fade).
class KosKitaTransitions extends PageTransitionsBuilder {
  const KosKitaTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final a = CurvedAnimation(parent: animation, curve: K.navCurve, reverseCurve: K.navCurve.flipped);
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (context, child) => Opacity(
        opacity: a.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(18 * (1 - a.value), 0), child: child),
      ),
    );
  }
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: K.accent,
      primary: K.accent,
      onPrimary: Colors.white,
      secondary: K.secondary,
      surface: K.bg,
      error: K.bad,
    ),
    scaffoldBackgroundColor: K.bg,
    fontFamily: K.font,
  );
  final text = base.textTheme.apply(fontFamily: K.font, bodyColor: K.ink, displayColor: K.ink);
  return base.copyWith(
    textTheme: text.copyWith(
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 15, height: 1.45),
      bodySmall: text.bodySmall?.copyWith(fontSize: 13, color: K.muted),
      titleLarge: text.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.2),
      titleMedium: text.titleMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.2),
      titleSmall: text.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: K.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      // 16 px supaya judul sejajar dengan isi layar (padding 16).
      titleSpacing: 16,
      foregroundColor: K.ink,
      titleTextStyle: const TextStyle(fontFamily: K.font, fontSize: 18, fontWeight: FontWeight.w700, color: K.ink, letterSpacing: -.2),
    ),
    dividerTheme: const DividerThemeData(color: K.line, thickness: 1, space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: KosKitaTransitions(),
        TargetPlatform.iOS: KosKitaTransitions(),
        TargetPlatform.linux: KosKitaTransitions(),
        TargetPlatform.macOS: KosKitaTransitions(),
        TargetPlatform.windows: KosKitaTransitions(),
      },
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: K.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      hintStyle: const TextStyle(color: K.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.rControl),
        borderSide: const BorderSide(color: K.inputLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.rControl),
        borderSide: const BorderSide(color: K.inputLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.rControl),
        borderSide: const BorderSide(color: K.secondary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.rControl),
        borderSide: const BorderSide(color: K.bad),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.rControl),
        borderSide: const BorderSide(color: K.bad, width: 2),
      ),
    ),
    checkboxTheme: CheckboxThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? K.accent : null)),
    radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? K.accent : K.muted)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? K.accent : null),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: K.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentTextStyle: const TextStyle(fontFamily: K.font, color: Colors.white, fontSize: 13),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: K.accent),
  );
}
