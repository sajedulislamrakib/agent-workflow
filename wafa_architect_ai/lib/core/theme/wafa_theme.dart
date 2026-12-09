import 'package:flutter/material.dart';

import 'wafa_colors.dart';
import 'wafa_metrics.dart';
import 'wafa_typography.dart';

export 'wafa_colors.dart';
export 'wafa_metrics.dart';
export 'wafa_typography.dart';

/// Convenient context accessors for Wafa theme extensions.
extension WafaThemeContext on BuildContext {
  WafaColors get wafaColors => Theme.of(this).extension<WafaColors>()!;
  WafaMetrics get wafaMetrics => Theme.of(this).extension<WafaMetrics>()!;
  WafaTypography get wafaType => Theme.of(this).extension<WafaTypography>()!;
}

/// Builds the complete Material 3 dark theme for Wafa Architect AI.
ThemeData buildWafaDarkTheme() => buildWafaTheme(brightness: Brightness.dark);

/// Builds the complete Material 3 light theme for Wafa Architect AI.
ThemeData buildWafaLightTheme() => buildWafaTheme(brightness: Brightness.light);

/// Builds the complete Material 3 theme for Wafa Architect AI.
ThemeData buildWafaTheme({Brightness brightness = Brightness.dark}) {
  final isLight = brightness == Brightness.light;
  final colors = isLight ? WafaColors.light : WafaColors.dark;
  final metrics = isLight ? WafaMetrics.light : const WafaMetrics();
  final typography = WafaTypography.fromColors(colors);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: colors.bgBase,
    canvasColor: colors.bgSurface,
    dividerColor: colors.borderSubtle,
    colorScheme: isLight
        ? ColorScheme.light(
            primary: colors.accentSky,
            onPrimary: colors.bgBase,
            secondary: colors.accentAmber,
            onSecondary: colors.bgBase,
            surface: colors.bgSurface,
            onSurface: colors.textPrimary,
            error: colors.statusError,
            onError: colors.bgBase,
            outline: colors.borderSubtle,
            outlineVariant: colors.borderStrong,
          )
        : ColorScheme.dark(
            primary: colors.accentSky,
            onPrimary: colors.bgBase,
            secondary: colors.accentAmber,
            onSecondary: colors.bgBase,
            surface: colors.bgSurface,
            onSurface: colors.textPrimary,
            error: colors.statusError,
            onError: colors.bgBase,
            outline: colors.borderSubtle,
            outlineVariant: colors.borderStrong,
          ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.accentSky,
      selectionColor: colors.accentSky.withValues(alpha: 0.25),
      selectionHandleColor: colors.accentSky,
    ),
    focusColor: colors.accentSky.withValues(alpha: 0.28),
    hoverColor: colors.bgHover,
    splashFactory: NoSplash.splashFactory,
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(6),
      radius: Radius.circular(metrics.sp4),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.dragged)) {
          return colors.textMuted.withValues(alpha: 0.48);
        }
        return colors.textMuted.withValues(alpha: 0.28);
      }),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderStrong),
        boxShadow: metrics.overlayShadow,
      ),
      textStyle: typography.small.copyWith(color: colors.textPrimary),
    ),
    extensions: [colors, metrics, typography],
  );
}
