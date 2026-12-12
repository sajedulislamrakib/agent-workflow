import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/chat_models.dart';

/// True when the message carries any routing/fallback badge to display.
bool hasMessageRouteBadges(ChatMessage message) =>
    message.commandRoute != null ||
    message.modelRoute != null ||
    message.fallback != null;

/// Right-aligned routing chips: command route, model route, model fallback, and
/// the instant-mode badge.
class MessageRoutePills extends StatelessWidget {
  const MessageRoutePills({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    return Wrap(
      spacing: metrics.sp4 + metrics.sp4 / 2,
      runSpacing: metrics.sp4,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (message.commandRoute != null)
          WafaChip(
            label: message.commandRoute!.badgeLabel,
            tone: WafaChipTone.sky,
          ),
        if (message.modelRoute != null)
          WafaChip(
            label: message.modelRoute!.badgeLabel,
            tone: WafaChipTone.neutral,
          ),
        if (message.fallback != null)
          WafaChip(
            label: message.fallback!.badgeLabel,
            tone: WafaChipTone.amber,
          ),
        if (message.modelRoute?.instantMode ?? false) const InstantBadge(),
      ],
    );
  }
}

/// Compact "Instant" badge shown when `model_routed.instantMode == true`.
class InstantBadge extends StatelessWidget {
  const InstantBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp4 + metrics.sp4 / 2,
        vertical: metrics.sp4 / 2,
      ),
      decoration: BoxDecoration(
        color: colors.tintFill(colors.accentAmber),
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.tintBorder(colors.accentAmber)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.zap, size: metrics.sp12, color: colors.accentAmber),
          SizedBox(width: metrics.sp4),
          Text(
            'Instant',
            style: typo.micro.copyWith(
              color: colors.accentAmber,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
