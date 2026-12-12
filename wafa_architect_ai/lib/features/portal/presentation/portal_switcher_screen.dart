import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../application/portal_controller.dart';
import '../domain/portal_models.dart';

/// Post-login portal grid (my-dream.md §2.1): four portal tiles the user
/// picks from before entering a workspace. Shown when the user opens the
/// portal switcher; dismissed by selecting a tile.
class PortalSwitcherScreen extends ConsumerWidget {
  const PortalSwitcherScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Scaffold(
      backgroundColor: colors.bgBase,
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 880),
          child: Padding(
            padding: EdgeInsets.all(metrics.sp24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Wafa Architect AI',
                  textAlign: TextAlign.center,
                  style: typo.heading.copyWith(color: colors.textPrimary),
                ),
                SizedBox(height: metrics.sp8),
                Text(
                  'Choose your workspace',
                  textAlign: TextAlign.center,
                  style: typo.body.copyWith(color: colors.textSecondary),
                ),
                SizedBox(height: metrics.sp24),
                SizedBox(
                  height: metrics.sp32 * 5 + metrics.sp12,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _portalTile(context, ref, PortalKind.productivity)),
                      SizedBox(width: metrics.sp16),
                      Expanded(child: _portalTile(context, ref, PortalKind.client)),
                    ],
                  ),
                ),
                SizedBox(height: metrics.sp16),
                SizedBox(
                  height: metrics.sp32 * 5 + metrics.sp12,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _portalTile(context, ref, PortalKind.production)),
                      SizedBox(width: metrics.sp16),
                      Expanded(child: _portalTile(context, ref, PortalKind.freelance)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _portalTile(BuildContext context, WidgetRef ref, PortalKind kind) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final icon = switch (kind) {
      PortalKind.productivity => LucideIcons.calendar,
      PortalKind.client => LucideIcons.users,
      PortalKind.production => LucideIcons.rocket,
      PortalKind.freelance => LucideIcons.briefcase,
    };

    return Semantics(
      button: true,
      label: 'Open ${kind.label} portal',
      child: InkWell(
        onTap: () =>
            ref.read(portalControllerProvider.notifier).selectPortal(kind),
        borderRadius: BorderRadius.circular(metrics.radiusLarge),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          padding: EdgeInsets.all(metrics.sp20),
          decoration: BoxDecoration(
            color: colors.bgElevated,
            borderRadius: BorderRadius.circular(metrics.radiusLarge),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              Icon(icon, size: 24, color: colors.accentSky),
              SizedBox(height: metrics.sp12),
              Text(
                kind.label,
                style: typo.bodyMedium.copyWith(color: colors.textPrimary),
              ),
              SizedBox(height: metrics.sp4),
              Text(
                kind.tagline,
                style: typo.small.copyWith(color: colors.textSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slim top strip shown above portal bodies: portal switcher trigger plus
/// the Settings shortcut. Portal bodies own their own title bars.
class PortalStrip extends ConsumerWidget {
  const PortalStrip({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final portal = ref.watch(portalControllerProvider);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp12,
        vertical: metrics.sp4,
      ),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
        children: [
          // Reserve the native traffic-light cluster zone on macOS so the
          // portal switcher never slides under the close/minimize/zoom
          // buttons (same inset the title bar uses).
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS)
            const SizedBox(width: LayoutLimits.macTrafficLightInset),
          Semantics(
            button: true,
            label: 'Switch portal, current: ${portal.activePortal.label}',
            child: InkWell(
              onTap: () =>
                  ref.read(portalControllerProvider.notifier).showSwitcher(),
              borderRadius: BorderRadius.circular(metrics.radiusSmall),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: metrics.sp8,
                  vertical: metrics.sp4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.layoutGrid, size: 14, color: colors.textSecondary),
                    SizedBox(width: metrics.sp8),
                    Text(
                      portal.activePortal.label,
                      style: typo.uiLabel.copyWith(color: colors.textPrimary),
                    ),
                    SizedBox(width: metrics.sp4),
                    Icon(LucideIcons.chevronDown, size: 14, color: colors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(),
          Semantics(
            button: true,
            label: 'Open settings',
            child: IconButton(
              icon: Icon(LucideIcons.settings, size: 16, color: colors.textSecondary),
              tooltip: 'Settings (Cmd+,)',
              onPressed: onOpenSettings,
            ),
          ),
        ],
        ),
      ),
    );
  }
}
