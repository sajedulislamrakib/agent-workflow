import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';

/// Drafted cover-letter panel: the streamed proposal with copy action and
/// the explicit manual-submit note (intent: submission stays human —
/// the app drafts, the freelancer decides).
class CoverLetterPanel extends ConsumerWidget {
  const CoverLetterPanel({super.key, required this.draft});

  final String draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.all(metrics.sp16),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.accentSky),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.fileText,
                size: metrics.iconSm,
                color: colors.accentSky,
              ),
              SizedBox(width: metrics.sp8),
              Text(
                'Cover letter draft',
                style: typo.uiLabel.copyWith(color: colors.textPrimary),
              ),
            ],
          ),
          SizedBox(height: metrics.sp8),
          Text(
            draft,
            style: typo.body.copyWith(color: colors.textSecondary),
          ),
          SizedBox(height: metrics.sp12),
          Row(
            children: [
              WafaButton(
                label: 'Copy to clipboard',
                icon: LucideIcons.copy,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: draft));
                  if (!context.mounted) return;
                  ref.read(toastControllerProvider.notifier).push(
                    'Cover letter copied — paste it into Upwork when ready',
                    WafaToastTone.success,
                  );
                },
              ),
              const Spacer(),
              Text(
                'Manual submit — the app never sends for you',
                style: typo.micro.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
