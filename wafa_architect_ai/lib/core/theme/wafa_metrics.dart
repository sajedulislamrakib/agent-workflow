import 'dart:ui';

import 'package:flutter/material.dart';

/// Spacing (4pt grid), corner radii, motion timings, and overlay elevation tokens.
@immutable
class WafaMetrics extends ThemeExtension<WafaMetrics> {
  const WafaMetrics({
    this.sp4 = 4,
    this.sp8 = 8,
    this.sp12 = 12,
    this.sp16 = 16,
    this.sp20 = 20,
    this.sp24 = 24,
    this.sp32 = 32,
    this.radiusSmall = 6,
    this.radiusMedium = 10,
    this.radiusLarge = 14,
    this.titleBarHeight = 48,
    this.controlHeight = 32,
    this.compactHeight = 28,
    this.iconSm = 14,
    this.iconMd = 16,
    this.dotSize = 6,
    this.borderWidth = 1,
    this.accentBarWidth = 2,
    this.motionFast = const Duration(milliseconds: 120),
    this.motionStandard = const Duration(milliseconds: 150),
    this.motionSlow = const Duration(milliseconds: 180),
    this.pulseDuration = const Duration(milliseconds: 1200),
    this.overlayShadow = const [
      BoxShadow(
        color: Color(0x59000000),
        blurRadius: 24,
        offset: Offset(0, 8),
      ),
    ],
  });

  static const WafaMetrics light = WafaMetrics(
    overlayShadow: [
      BoxShadow(
        color: Color(0x1F000000),
        blurRadius: 24,
        offset: Offset(0, 8),
      ),
    ],
  );

  final double sp4;
  final double sp8;
  final double sp12;
  final double sp16;
  final double sp20;
  final double sp24;
  final double sp32;

  /// Radius 6: buttons, chips, tool badges, tree rows, session rows, code tags.
  final double radiusSmall;

  /// Radius 10: cards, popovers, toasts, activity timeline, code blocks.
  final double radiusMedium;

  /// Radius 14: composer, blueprint card, command palette, modals, user bubbles.
  final double radiusLarge;

  final double titleBarHeight;
  final double controlHeight;
  final double compactHeight;
  final double iconSm;
  final double iconMd;
  final double dotSize;
  final double borderWidth;
  final double accentBarWidth;
  final Duration motionFast;
  final Duration motionStandard;
  final Duration motionSlow;
  final Duration pulseDuration;
  final List<BoxShadow> overlayShadow;

  /// Returns [duration] when animations are enabled, or [Duration.zero] when
  /// the OS "Reduce motion" accessibility preference is active.
  Duration motionOrZero(BuildContext context, [Duration? duration]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Duration.zero;
    }
    return duration ?? motionStandard;
  }

  @override
  WafaMetrics copyWith({
    double? sp4,
    double? sp8,
    double? sp12,
    double? sp16,
    double? sp20,
    double? sp24,
    double? sp32,
    double? radiusSmall,
    double? radiusMedium,
    double? radiusLarge,
    double? titleBarHeight,
    Duration? motionFast,
    Duration? motionStandard,
    Duration? motionSlow,
    Duration? pulseDuration,
    List<BoxShadow>? overlayShadow,
  }) {
    return WafaMetrics(
      sp4: sp4 ?? this.sp4,
      sp8: sp8 ?? this.sp8,
      sp12: sp12 ?? this.sp12,
      sp16: sp16 ?? this.sp16,
      sp20: sp20 ?? this.sp20,
      sp24: sp24 ?? this.sp24,
      sp32: sp32 ?? this.sp32,
      radiusSmall: radiusSmall ?? this.radiusSmall,
      radiusMedium: radiusMedium ?? this.radiusMedium,
      radiusLarge: radiusLarge ?? this.radiusLarge,
      titleBarHeight: titleBarHeight ?? this.titleBarHeight,
      motionFast: motionFast ?? this.motionFast,
      motionStandard: motionStandard ?? this.motionStandard,
      motionSlow: motionSlow ?? this.motionSlow,
      pulseDuration: pulseDuration ?? this.pulseDuration,
      overlayShadow: overlayShadow ?? this.overlayShadow,
    );
  }

  @override
  WafaMetrics lerp(covariant ThemeExtension<WafaMetrics>? other, double t) {
    if (other is! WafaMetrics) return this;
    return WafaMetrics(
      sp4: lerpDouble(sp4, other.sp4, t)!,
      sp8: lerpDouble(sp8, other.sp8, t)!,
      sp12: lerpDouble(sp12, other.sp12, t)!,
      sp16: lerpDouble(sp16, other.sp16, t)!,
      sp20: lerpDouble(sp20, other.sp20, t)!,
      sp24: lerpDouble(sp24, other.sp24, t)!,
      sp32: lerpDouble(sp32, other.sp32, t)!,
      radiusSmall: lerpDouble(radiusSmall, other.radiusSmall, t)!,
      radiusMedium: lerpDouble(radiusMedium, other.radiusMedium, t)!,
      radiusLarge: lerpDouble(radiusLarge, other.radiusLarge, t)!,
      titleBarHeight: lerpDouble(titleBarHeight, other.titleBarHeight, t)!,
      motionFast: t < 0.5 ? motionFast : other.motionFast,
      motionStandard: t < 0.5 ? motionStandard : other.motionStandard,
      motionSlow: t < 0.5 ? motionSlow : other.motionSlow,
      pulseDuration: t < 0.5 ? pulseDuration : other.pulseDuration,
      overlayShadow: t < 0.5 ? overlayShadow : other.overlayShadow,
    );
  }
}
