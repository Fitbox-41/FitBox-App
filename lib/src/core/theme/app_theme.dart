import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

export 'tokens.dart';

// Kept until every screen has moved to the new design.
import 'app_typography.dart';
export 'app_typography.dart';

/// The one theme file: Material defaults built from the tokens.
class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(FbPalette.light);
  static ThemeData dark() => _build(FbPalette.dark);

  /// Status and navigation bar icons that stay legible on [p].
  static SystemUiOverlayStyle overlayStyle(FbPalette p) =>
      (p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.bg,
        systemNavigationBarIconBrightness:
            p.isDark ? Brightness.light : Brightness.dark,
      );

  static ThemeData _build(FbPalette p) {
    // Lime can't be read as text on the light surfaces, so the Material accent
    // (text buttons, cursors, spinners) is ink there.
    final Color accent = p.isDark ? FbColors.lime : FbColors.ink;
    final Color onAccent = p.isDark ? FbColors.ink : FbColors.bone;
    final ColorScheme scheme = ColorScheme(
      brightness: p.brightness,
      primary: accent,
      onPrimary: onAccent,
      secondary: FbColors.lilac,
      onSecondary: FbColors.ink,
      error: p.danger,
      onError: p.isDark ? FbColors.ink : Colors.white,
      surface: p.bg,
      onSurface: p.text,
      onSurfaceVariant: p.muted,
      surfaceContainerLowest: p.card,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card,
      surfaceContainerHigh: p.card,
      surfaceContainerHighest: p.raised,
      outline: p.line,
      outlineVariant: p.line,
    );

    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(FbRadius.field),
          borderSide: BorderSide(color: color, width: width),
        );

    final RoundedRectangleBorder dialogShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(FbRadius.card),
      side: BorderSide(color: p.line),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      fontFamily: FbText.sans,
      extensions: <ThemeExtension<dynamic>>[p],
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      dividerColor: p.line,
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayStyle(p),
        titleTextStyle:
            FbText.body(size: 20, weight: FontWeight.w600, color: p.text),
      ),
      dialogTheme: DialogThemeData(backgroundColor: p.card, shape: dialogShape),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.sheet,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(FbRadius.sheet)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        contentTextStyle: FbText.body(color: p.bg),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FbRadius.field)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        hintStyle: FbText.body(color: p.muted),
        enabledBorder: field(p.line),
        border: field(p.line),
        focusedBorder: field(p.text, 2),
        errorBorder: field(p.danger),
        focusedErrorBorder: field(p.danger, 2),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FbColors.lime,
          foregroundColor: FbColors.ink,
          minimumSize: const Size(FbSize.tap, FbSize.button),
          shape: const StadiumBorder(),
          textStyle: FbText.body(size: 17, weight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(FbSize.tap, FbSize.button),
          side: BorderSide(color: p.line),
          shape: const StadiumBorder(),
          textStyle: FbText.body(size: 17, weight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(FbSize.tap, FbSize.tap),
          textStyle: FbText.body(weight: FontWeight.w500),
        ),
      ),
    );
  }
}

/// Keeps a subtree on the light palette whatever the app's theme mode is.
/// Onboarding, auth and the run summary are always light.
class FbLightScope extends StatelessWidget {
  const FbLightScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.light(),
        child: Builder(
          builder: (BuildContext context) => DefaultTextStyle.merge(
            style: TextStyle(color: context.fb.text),
            child: child,
          ),
        ),
      );
}

/// FitBox brand + glass palette ("Aerostride Kinetic"), working in light and dark.
class FitBoxColors {
  const FitBoxColors._();

  // Brand. `logoRed` is the vivid brand red (kept for the logo); the UI accent
  // `red` is a slightly softer, less-bright tone for a lighter glassmorphism.
  static const Color logoRed = Color(0xFFE31E24);
  static const Color red = Color(0xFFD8474D);
  static const Color redDark = Color(0xFFB03A40);
  static const Color charcoal = Color(0xFF2E2E30);

  // Gradient backdrops — deep "engine bay" black on dark; soft light on light.
  static const Color bgTopDark = Color(0xFF14181C);
  static const Color bgBottomDark = Color(0xFF0A0C0F);
  static const Color bgTopLight = Color(0xFFF2F4F8);
  static const Color bgBottomLight = Color(0xFFE6E9F0);

  // Semantic (wallet ledger, capture/loss)
  static const Color credit = Color(0xFF19A463);
  static const Color debit = Color(0xFFE5484D);

  // Glass tokens per brightness — iOS-style translucent material.
  static Color glassFill(Brightness b) => b == Brightness.dark
      ? charcoal.withValues(alpha: 0.72)
      : Colors.white.withValues(alpha: 0.78);
  static Color glassStroke(Brightness b) => b == Brightness.dark
      ? Colors.white.withValues(alpha: 0.14)
      : Colors.white.withValues(alpha: 0.7);
}

/// Compatibility shim over [AppTypography]. Historically the app used an italic
/// "kinetic" voice; it's now an upright athletic **Oswald** voice. These three
/// helpers keep all existing call sites working while routing through the
/// centralized system. Prefer `AppTypography.*` directly in new code.
class AppText {
  const AppText._();

  /// Header voice → Oswald bold. (The `italic` look is retired.)
  static TextStyle kinetic(
    BuildContext context, {
    double size = 32,
    Color? color,
    FontWeight weight = FontWeight.w700,
  }) =>
      AppTypography.brand(
        size: size,
        weight: weight,
        height: 1.05,
        color: color ?? Theme.of(context).colorScheme.onSurface,
      );

  /// Big numerals → Oswald bold. (`italic` kept for call-site compatibility but
  /// ignored — Oswald reads athletic upright.)
  static TextStyle data(
    BuildContext context, {
    double size = 42,
    Color? color,
    bool italic = false,
    FontWeight weight = FontWeight.w700,
  }) =>
      AppTypography.brand(
        size: size,
        weight: weight,
        height: 1.0,
        letterSpacing: -0.3,
        color: color ?? Theme.of(context).colorScheme.onSurface,
      );

  /// Uppercase technical label → Oswald medium, wide tracking.
  static TextStyle labelCaps(
    BuildContext context, {
    double size = 12,
    Color? color,
  }) =>
      AppTypography.brand(
        size: size,
        weight: FontWeight.w500,
        letterSpacing: 1.8,
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      );
}
