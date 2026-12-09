import 'package:flutter/material.dart';

import 'wafa_colors.dart';

/// Typography tokens using bundled offline Inter (400/500/600) and Fira Code (ligatures on).
@immutable
class WafaTypography extends ThemeExtension<WafaTypography> {
  const WafaTypography({
    required this.title,
    required this.heading,
    required this.sectionLabel,
    required this.body,
    required this.bodyMedium,
    required this.uiLabel,
    required this.small,
    required this.micro,
    required this.code,
    required this.codeSmall,
  });

  final TextStyle title;
  final TextStyle heading;
  final TextStyle sectionLabel;
  final TextStyle body;
  final TextStyle bodyMedium;
  final TextStyle uiLabel;
  final TextStyle small;
  final TextStyle micro;
  final TextStyle code;
  final TextStyle codeSmall;

  static TextStyle _inter({
    required Color color,
    required double size,
    required FontWeight weight,
    double height = 1.4,
    double? letterSpacing,
  }) {
    final wght = switch (weight) {
      FontWeight.w600 => 600.0,
      FontWeight.w500 => 500.0,
      _ => 400.0,
    };
    return TextStyle(
      fontFamily: 'Inter',
      color: color,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation.weight(wght)],
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle _firaCode({
    required Color color,
    double size = 13,
    FontWeight weight = FontWeight.w400,
    double height = 1.6,
  }) {
    final wght = weight == FontWeight.w500 ? 500.0 : 400.0;
    return TextStyle(
      fontFamily: 'FiraCode',
      color: color,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation.weight(wght)],
      height: height,
      fontFeatures: const [
        FontFeature.enable('liga'),
        FontFeature.enable('calt'),
      ],
    );
  }

  factory WafaTypography.fromColors(WafaColors colors) {
    return WafaTypography(
      title: _inter(
        color: colors.textPrimary,
        size: 18,
        weight: FontWeight.w600,
        height: 1.3,
      ),
      heading: _inter(
        color: colors.textPrimary,
        size: 15,
        weight: FontWeight.w600,
        height: 1.4,
      ),
      sectionLabel: _inter(
        color: colors.textMuted,
        size: 11,
        weight: FontWeight.w600,
        height: 1.3,
        letterSpacing: 0.66,
      ),
      body: _inter(
        color: colors.textPrimary,
        size: 14,
        weight: FontWeight.w400,
        height: 1.6,
      ),
      bodyMedium: _inter(
        color: colors.textPrimary,
        size: 13,
        weight: FontWeight.w500,
        height: 1.35,
      ),
      uiLabel: _inter(
        color: colors.textPrimary,
        size: 12,
        weight: FontWeight.w500,
        height: 1.35,
      ),
      small: _inter(
        color: colors.textSecondary,
        size: 12,
        weight: FontWeight.w400,
        height: 1.45,
      ),
      micro: _inter(
        color: colors.textMuted,
        size: 11,
        weight: FontWeight.w500,
        height: 1.3,
      ),
      code: _firaCode(
        color: colors.textPrimary,
        size: 13,
        height: 1.6,
      ),
      codeSmall: _firaCode(
        color: colors.textSecondary,
        size: 11.5,
        height: 1.5,
      ),
    );
  }

  @override
  WafaTypography copyWith({
    TextStyle? title,
    TextStyle? heading,
    TextStyle? sectionLabel,
    TextStyle? body,
    TextStyle? bodyMedium,
    TextStyle? uiLabel,
    TextStyle? small,
    TextStyle? micro,
    TextStyle? code,
    TextStyle? codeSmall,
  }) {
    return WafaTypography(
      title: title ?? this.title,
      heading: heading ?? this.heading,
      sectionLabel: sectionLabel ?? this.sectionLabel,
      body: body ?? this.body,
      bodyMedium: bodyMedium ?? this.bodyMedium,
      uiLabel: uiLabel ?? this.uiLabel,
      small: small ?? this.small,
      micro: micro ?? this.micro,
      code: code ?? this.code,
      codeSmall: codeSmall ?? this.codeSmall,
    );
  }

  @override
  WafaTypography lerp(covariant ThemeExtension<WafaTypography>? other, double t) {
    if (other is! WafaTypography) return this;
    return WafaTypography(
      title: TextStyle.lerp(title, other.title, t)!,
      heading: TextStyle.lerp(heading, other.heading, t)!,
      sectionLabel: TextStyle.lerp(sectionLabel, other.sectionLabel, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyMedium: TextStyle.lerp(bodyMedium, other.bodyMedium, t)!,
      uiLabel: TextStyle.lerp(uiLabel, other.uiLabel, t)!,
      small: TextStyle.lerp(small, other.small, t)!,
      micro: TextStyle.lerp(micro, other.micro, t)!,
      code: TextStyle.lerp(code, other.code, t)!,
      codeSmall: TextStyle.lerp(codeSmall, other.codeSmall, t)!,
    );
  }
}
