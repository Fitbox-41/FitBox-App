import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

export 'tokens.dart';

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
