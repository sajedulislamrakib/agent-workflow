import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/provider_grouping.dart';

/// One connected-provider tile in Settings → Models & 3rd-Party APIs.
///
/// Shows provider title, type badge, base URL preview, and configured
/// model count. Tapping the tile opens the [ProviderModelsExplorerDialog];
/// quick actions test the first model (`POST /api/models/:id/test`),
/// add more models, or remove the provider's deletable models.
class ProviderTileCard extends StatelessWidget {
  const ProviderTileCard({
    super.key,
    required this.group,
    required this.busy,
    required this.testing,
    required this.onOpen,
    required this.onTest,
    required this.onAddModels,
    this.onRemoveProvider,
  });

  final ProviderGroup group;
  final bool busy;
  final bool testing;
  final VoidCallback onOpen;
  final VoidCallback onTest;
  final VoidCallback onAddModels;
  final VoidCallback? onRemoveProvider;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Semantics(
      button: true,
      label: 'Open ${group.name} models, ${group.modelCount} models configured',
      child: InkWell(
        onTap: busy ? null : onOpen,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        child: Container(
          padding: EdgeInsets.all(metrics.sp12),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusMedium),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    group.isLocalOllama
                        ? LucideIcons.hardDrive
                        : LucideIcons.cloud,
                    size: metrics.iconMd,
                    color: group.isLocalOllama
                        ? colors.accentAmber
                        : colors.accentSky,
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      group.name,
                      style: typo.small.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp8),
              Text(
                group.baseURL.isEmpty ? 'Endpoint not reported' : group.baseURL,
                style: typo.codeSmall.copyWith(color: colors.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: metrics.sp4),
              Wrap(
                spacing: metrics.sp8,
                runSpacing: metrics.sp4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  WafaChip(label: group.type, tone: WafaChipTone.neutral),
                  Text(
                    '${group.modelCount} model${group.modelCount == 1 ? '' : 's'}',
                    style: typo.micro.copyWith(color: colors.textSecondary),
                  ),
                  if (group.favoriteCount > 0)
                    Text(
                      '★ ${group.favoriteCount} favorite${group.favoriteCount == 1 ? '' : 's'}',
                      style: typo.micro.copyWith(color: colors.accentAmber),
                    ),
                ],
              ),
              SizedBox(height: metrics.sp12),
              Wrap(
                spacing: metrics.sp8,
                runSpacing: metrics.sp8,
                children: [
                  WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    icon: LucideIcons.plug,
                    label: testing ? 'Testing…' : 'Test Connection',
                    semanticLabel: 'Test connection for ${group.name}',
                    onPressed: busy || testing ? null : onTest,
                  ),
                  WafaButton(
                    variant: WafaButtonVariant.ghost,
                    compact: true,
                    icon: LucideIcons.plus,
                    label: 'Add More Models',
                    semanticLabel: 'Add more models to ${group.name}',
                    onPressed: busy ? null : onAddModels,
                  ),
                  if (onRemoveProvider != null)
                    WafaButton(
                      variant: WafaButtonVariant.ghost,
                      compact: true,
                      icon: LucideIcons.trash2,
                      label: 'Remove Provider',
                      semanticLabel: 'Remove ${group.name} provider',
                      foregroundOverride: colors.statusError,
                      onPressed: busy ? null : onRemoveProvider,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
