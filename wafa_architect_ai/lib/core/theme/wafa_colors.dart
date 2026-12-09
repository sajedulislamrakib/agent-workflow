import 'package:flutter/material.dart';

/// Warm dark palette tokens for Wafa Architect AI.
///
/// Single source of truth for all surface, border, text, accent, and status colors.
@immutable
class WafaColors extends ThemeExtension<WafaColors> {
  const WafaColors({
    required this.bgBase,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgHover,
    required this.bgSelected,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentSky,
    required this.accentAmber,
    required this.statusSuccess,
    required this.statusError,
  });

  final Color bgBase;
  final Color bgSurface;
  final Color bgElevated;
  final Color bgHover;
  final Color bgSelected;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accentSky;
  final Color accentAmber;
  final Color statusSuccess;
  final Color statusError;

  static const WafaColors dark = WafaColors(
    bgBase: Color(0xFF121418),
    bgSurface: Color(0xFF181B20),
    bgElevated: Color(0xFF1E222A),
    bgHover: Color(0xFF232833),
    bgSelected: Color(0xFF28303D),
    borderSubtle: Color(0xFF252A34),
    borderStrong: Color(0xFF343B48),
    textPrimary: Color(0xFFE4E1D8),
    textSecondary: Color(0xFFA8A59B),
    textMuted: Color(0xFF6F7480),
    accentSky: Color(0xFF7CB4E6),
    accentAmber: Color(0xFFE3B766),
    statusSuccess: Color(0xFF8DBE9B),
    statusError: Color(0xFFD98B80),
  );

  static const WafaColors light = WafaColors(
    bgBase: Color(0xFFF6F5F1),
    bgSurface: Color(0xFFECEAE4),
    bgElevated: Color(0xFFFFFFFF),
    bgHover: Color(0xFFE3E1DA),
    bgSelected: Color(0xFFD9E3EE),
    borderSubtle: Color(0xFFDAD7CE),
    borderStrong: Color(0xFFB9B5AA),
    textPrimary: Color(0xFF1A1D23),
    textSecondary: Color(0xFF4F5460),
    textMuted: Color(0xFF6B707C),
    accentSky: Color(0xFF2B6CB0),
    accentAmber: Color(0xFFB7791F),
    statusSuccess: Color(0xFF27794B),
    statusError: Color(0xFFB84237),
  );

  /// Subtle tinted fill (14% opacity) for chips, badges, and status pills.
  Color tintFill(Color accent) => accent.withValues(alpha: 0.14);

  /// Subtle tinted border (30% opacity) for chips, badges, and status pills.
  Color tintBorder(Color accent) => accent.withValues(alpha: 0.30);

  @override
  WafaColors copyWith({
    Color? bgBase,
    Color? bgSurface,
    Color? bgElevated,
    Color? bgHover,
    Color? bgSelected,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accentSky,
    Color? accentAmber,
    Color? statusSuccess,
    Color? statusError,
  }) {
    return WafaColors(
      bgBase: bgBase ?? this.bgBase,
      bgSurface: bgSurface ?? this.bgSurface,
      bgElevated: bgElevated ?? this.bgElevated,
      bgHover: bgHover ?? this.bgHover,
      bgSelected: bgSelected ?? this.bgSelected,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accentSky: accentSky ?? this.accentSky,
      accentAmber: accentAmber ?? this.accentAmber,
      statusSuccess: statusSuccess ?? this.statusSuccess,
      statusError: statusError ?? this.statusError,
    );
  }

  @override
  WafaColors lerp(covariant ThemeExtension<WafaColors>? other, double t) {
    if (other is! WafaColors) return this;
    return WafaColors(
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgHover: Color.lerp(bgHover, other.bgHover, t)!,
      bgSelected: Color.lerp(bgSelected, other.bgSelected, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accentSky: Color.lerp(accentSky, other.accentSky, t)!,
      accentAmber: Color.lerp(accentAmber, other.accentAmber, t)!,
      statusSuccess: Color.lerp(statusSuccess, other.statusSuccess, t)!,
      statusError: Color.lerp(statusError, other.statusError, t)!,
    );
  }
}
