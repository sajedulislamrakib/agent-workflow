import 'package:flutter/material.dart';

import '../theme/wafa_theme.dart';

/// Centered empty-state component for sidebar, chat canvas, explorer, and inspector.
class WafaEmptyState extends StatelessWidget {
  const WafaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final boxSize = metrics.sp32 + metrics.sp8;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? metrics.sp16 : metrics.sp24,
          vertical: compact ? metrics.sp32 : metrics.sp32 + metrics.sp16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: boxSize,
              height: boxSize,
              decoration: BoxDecoration(
                color: colors.bgElevated,
                borderRadius: BorderRadius.circular(metrics.radiusMedium),
                border: Border.all(color: colors.borderSubtle),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: metrics.iconMd,
                color: colors.textMuted,
              ),
            ),
            SizedBox(height: metrics.sp12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: typo.bodyMedium.copyWith(color: colors.textPrimary),
            ),
            if (description != null) ...[
              SizedBox(height: metrics.sp4),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: metrics.sp32 * 8),
                child: Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: typo.small.copyWith(color: colors.textMuted),
                ),
              ),
            ],
            if (action != null) ...[
              SizedBox(height: metrics.sp16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
