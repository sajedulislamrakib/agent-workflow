import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/wafa_theme.dart';

enum WafaToastTone { info, success, warning, error }

@immutable
class WafaToastItem {
  const WafaToastItem({
    required this.id,
    required this.message,
    this.tone = WafaToastTone.info,
  });

  final String id;
  final String message;
  final WafaToastTone tone;
}

/// Non-blocking bottom-right toast stack.
class WafaToastStack extends StatelessWidget {
  const WafaToastStack({
    super.key,
    required this.toasts,
    required this.onDismiss,
  });

  final List<WafaToastItem> toasts;
  final ValueChanged<String> onDismiss;

  @override
  Widget build(BuildContext context) {
    if (toasts.isEmpty) return const SizedBox.shrink();

    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Positioned(
      right: metrics.sp20,
      bottom: metrics.sp20,
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < toasts.length; i++) ...[
              if (i > 0) SizedBox(height: metrics.sp8),
              _ToastCard(
                toast: toasts[i],
                colors: colors,
                metrics: metrics,
                typo: typo,
                onDismiss: () => onDismiss(toasts[i].id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({
    required this.toast,
    required this.colors,
    required this.metrics,
    required this.typo,
    required this.onDismiss,
  });

  final WafaToastItem toast;
  final WafaColors colors;
  final WafaMetrics metrics;
  final WafaTypography typo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final accent = switch (toast.tone) {
      WafaToastTone.info => colors.accentSky,
      WafaToastTone.success => colors.statusSuccess,
      WafaToastTone.warning => colors.accentAmber,
      WafaToastTone.error => colors.statusError,
    };

    return Container(
      constraints: BoxConstraints(maxWidth: metrics.sp32 * 12),
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp12 + metrics.sp4 / 2,
        vertical: metrics.sp8 + metrics.sp4 / 2,
      ),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(
          color: colors.tintBorder(accent),
          width: metrics.borderWidth,
        ),
        boxShadow: metrics.overlayShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: metrics.dotSize,
            height: metrics.dotSize,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: metrics.sp8 + metrics.sp4 / 2),
          Flexible(
            child: Text(
              toast.message,
              style: typo.small.copyWith(color: colors.textPrimary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: metrics.sp8),
          Semantics(
            button: true,
            label: 'Dismiss notification',
            child: InkWell(
              onTap: onDismiss,
              borderRadius: BorderRadius.circular(metrics.radiusSmall),
              child: Padding(
                padding: EdgeInsets.all(metrics.sp4),
                child: Icon(
                  LucideIcons.x,
                  size: metrics.iconSm,
                  color: colors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
