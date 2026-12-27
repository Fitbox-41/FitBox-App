import 'package:flutter/material.dart';

/// Every design value in one place. Screens and widgets read from here (or from
/// [FbPalette] via `context.fb`) instead of hard-coding colours or sizes.
class FbColors {
  const FbColors._();

  static const Color ink = Color(0xFF111111);
  static const Color bone = Color(0xFFECEAE4);

  // Accents.
  static const Color accent = Color(0xFF981F1F); // primary action, own land

  /// Text and icons on [accent].
  static const Color onAccent = bone;
  static const Color lilac = Color(0xFFB9A7FF); // rivals
  static const Color coral = Color(0xFFFF7A59); // debit and delete only

  /// Coral is too faint to read as text on the light surfaces.
  static const Color coralOnLight = Color(0xFFB3261E);
}

/// Surface colours that change between the dark and light looks.
@immutable
class FbPalette extends ThemeExtension<FbPalette> {
  const FbPalette({
    required this.brightness,
    required this.bg,
    required this.card,
    required this.line,
    required this.text,
    required this.muted,
    required this.raised,
    required this.sheet,
    required this.idle,
    required this.ownRow,
    required this.danger,
    required this.grainOpacity,
  });

  final Brightness brightness;
  final Color bg;
  final Color card;
  final Color line;
  final Color text;
  final Color muted;

  /// Dock and segmented-control background.
  final Color raised;

  /// Bottom sheet over the map.
  final Color sheet;

  /// Inactive chart bars.
  final Color idle;

  /// Background of the signed-in user's leaderboard row.
  final Color ownRow;

  /// Delete and debit text.
  final Color danger;

  final double grainOpacity;

  bool get isDark => brightness == Brightness.dark;

  /// Lilac is unreadable as text or thin icons on the light surfaces, so it
  /// falls back to the text colour there.
  Color get lilacText => isDark ? FbColors.lilac : text;

  static const FbPalette dark = FbPalette(
    brightness: Brightness.dark,
    bg: FbColors.ink,
    card: Color(0xFF1A1A1A),
    line: Color(0xFF2E2E2E),
    text: FbColors.bone,
    muted: Color(0xFF97948E),
    raised: Color(0xFF1E1E1E),
    sheet: Color(0xFF161616),
    idle: Color(0xFF3A3A3A),
    ownRow: Color(0xFF241313),
    danger: FbColors.coral,
    grainOpacity: 0.13,
  );

  static const FbPalette light = FbPalette(
    brightness: Brightness.light,
    bg: FbColors.bone,
    card: Color(0xFFF7F6F2),
    line: Color(0xFFD3D0C7),
    text: FbColors.ink,
    muted: Color(0xFF5A5853),
    raised: Color(0xFFF7F6F2),
    sheet: Color(0xFFF7F6F2),
    idle: Color(0xFFB9B6AD),
    ownRow: Color(0xFFF4E2DF),
    danger: FbColors.coralOnLight,
    grainOpacity: 0.09,
  );

  @override
  FbPalette copyWith() => this;

  @override
  FbPalette lerp(ThemeExtension<FbPalette>? other, double t) =>
      other is FbPalette && t >= 0.5 ? other : this;
}

extension FbContext on BuildContext {
  FbPalette get fb =>
      Theme.of(this).extension<FbPalette>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? FbPalette.dark
          : FbPalette.light);

  /// True when the system asks for animations to be turned off.
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
}

class FbRadius {
  const FbRadius._();
  static const double card = 24;
  static const double field = 16;
  static const double media = 28;
  static const double sheet = 28;
  static const double row = 18;
  static const double dock = 34;
}

class FbSize {
  const FbSize._();
  static const double button = 58;
  static const double buttonCircle = 44;
  static const double iconButton = 44;
  static const double tag = 24;
  static const double field = 54;
  static const double header = 64;
  static const double dockItem = 52;

  /// Smallest touch target.
  static const double tap = 48;
}

class FbSpace {
  const FbSpace._();
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double page = 20;
  static const double xl = 24;
}

class FbMotion {
  const FbMotion._();
  static const Duration spin = Duration(seconds: 20);
  static const Duration marquee = Duration(seconds: 24);
}

/// Type scale. Colour is left unset unless given, so text picks it up from the
/// surrounding [DefaultTextStyle].
class FbText {
  const FbText._();

  static const String sans = 'Inter Tight';
  static const String mono = 'JetBrains Mono';

  /// Headlines: sentence case ending in a full stop.
  static TextStyle headline(double size, {Color? color}) => TextStyle(
        fontFamily: sans,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.045 * size,
        height: 0.94,
        color: color,
      );

  /// Large numbers.
  static TextStyle stat(double size, {Color? color}) => TextStyle(
        fontFamily: sans,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.04 * size,
        height: 1,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        color: color,
      );

  static TextStyle body({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color? color,
  }) =>
      TextStyle(
        fontFamily: sans,
        fontSize: size,
        fontWeight: weight,
        height: 1.35,
        color: color,
      );

  /// Labels and tags. Callers pass upper-case text (see `FbLabel`). The font
  /// has no rupee sign, hence the fallback.
  static TextStyle label({double size = 11, Color? color}) => TextStyle(
        fontFamily: mono,
        fontFamilyFallback: const <String>[sans],
        fontSize: size,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.08 * size,
        height: 1.35,
        color: color,
      );
}
