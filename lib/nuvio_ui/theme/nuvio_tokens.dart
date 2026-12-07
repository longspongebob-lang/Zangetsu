import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Design tokens for StreamX Nuvio UI surfaces.
///
/// Enforces true OLED `#000000` background, `#0E0E12` card surface,
/// customizable accent color, and a crisp `2.0` dp TV focus ring.
@immutable
class NuvioTokens extends ThemeExtension<NuvioTokens> {
  const NuvioTokens({
    this.background = const Color(0xFF000000),
    this.cardSurface = const Color(0xFF0E0E12),
    this.elevatedSurface = const Color(0xFF17171D),
    this.accent = const Color(0xFFE50914),
    this.focusRingWidth = 2.0,
    this.focusRingColor = const Color(0xFFFFFFFF),
    this.textPrimary = const Color(0xFFF5F5F7),
    this.textSecondary = const Color(0xFFA1A1AA),
    this.textTertiary = const Color(0xFF71717A),
    this.pillBorder = const Color(0x24FFFFFF),
  });

  /// Convenience factory that binds [accent] (e.g. from `ThemeController`).
  factory NuvioTokens.fromAccent(Color accent) => NuvioTokens(
        accent: accent,
        focusRingColor: accent,
      );

  final Color background;
  final Color cardSurface;
  final Color elevatedSurface;
  final Color accent;
  final double focusRingWidth;
  final Color focusRingColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color pillBorder;

  /// Returns a 2dp TV focus border when [focused] is true, else [BorderSide.none].
  Border focusBorder({required bool focused}) => focused
      ? Border.all(color: focusRingColor, width: focusRingWidth)
      : Border.all(color: Colors.transparent, width: focusRingWidth);

  static NuvioTokens of(BuildContext context) =>
      Theme.of(context).extension<NuvioTokens>() ?? const NuvioTokens();

  @override
  NuvioTokens copyWith({
    Color? background,
    Color? cardSurface,
    Color? elevatedSurface,
    Color? accent,
    double? focusRingWidth,
    Color? focusRingColor,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? pillBorder,
  }) {
    return NuvioTokens(
      background: background ?? this.background,
      cardSurface: cardSurface ?? this.cardSurface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      accent: accent ?? this.accent,
      focusRingWidth: focusRingWidth ?? this.focusRingWidth,
      focusRingColor: focusRingColor ?? this.focusRingColor,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      pillBorder: pillBorder ?? this.pillBorder,
    );
  }

  @override
  NuvioTokens lerp(ThemeExtension<NuvioTokens>? other, double t) {
    if (other is! NuvioTokens) return this;
    return NuvioTokens(
      background: Color.lerp(background, other.background, t) ?? background,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t) ?? cardSurface,
      elevatedSurface:
          Color.lerp(elevatedSurface, other.elevatedSurface, t) ?? elevatedSurface,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      focusRingWidth:
          lerpDouble(focusRingWidth, other.focusRingWidth, t) ?? focusRingWidth,
      focusRingColor:
          Color.lerp(focusRingColor, other.focusRingColor, t) ?? focusRingColor,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textTertiary:
          Color.lerp(textTertiary, other.textTertiary, t) ?? textTertiary,
      pillBorder: Color.lerp(pillBorder, other.pillBorder, t) ?? pillBorder,
    );
  }
}
