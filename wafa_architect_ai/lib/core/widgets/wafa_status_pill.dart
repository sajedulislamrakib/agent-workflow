import 'package:flutter/material.dart';

import '../theme/wafa_theme.dart';
import 'wafa_button.dart';

/// Engine connection status indicator with optional Retry action when offline.
class WafaStatusPill extends StatelessWidget {
  const WafaStatusPill({
    super.key,
    required this.connected,
    required this.label,
    this.onRetry,
  });

  final bool connected;
  final String label;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final accent = connected ? colors.statusSuccess : colors.statusError;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Semantics(
            liveRegion: true,
            label: label,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp8 + metrics.sp4 / 2,
                vertical: metrics.sp4,
              ),
              decoration: BoxDecoration(
                color: colors.tintFill(accent),
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
                border: Border.all(
                  color: colors.tintBorder(accent),
                  width: metrics.borderWidth,
                ),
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
                  SizedBox(width: metrics.sp8),
                  Flexible(
                    child: Text(
                      label,
                      style: typo.micro.copyWith(color: accent),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!connected && onRetry != null) ...[
          SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
          WafaButton(
            variant: WafaButtonVariant.ghost,
            compact: true,
            label: 'Retry',
            onPressed: onRetry,
            tooltip: 'Reconnect to local engine',
          ),
        ],
      ],
    );
  }
}
