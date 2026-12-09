import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../domain/shell_models.dart';

/// Anchored popover for selecting the active reasoning model and target stack context.
class TitleBarContextPopover extends StatefulWidget {
  const TitleBarContextPopover({
    super.key,
    required this.modelContext,
    required this.onUpdate,
  });

  final ModelContextConfig modelContext;
  final ValueChanged<ModelContextConfig> onUpdate;

  @override
  State<TitleBarContextPopover> createState() => _TitleBarContextPopoverState();
}

class _TitleBarContextPopoverState extends State<TitleBarContextPopover> {
  final OverlayPortalController _portalController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final shortModel = widget.modelContext.model.split(' ').first;

    return CompositedTransformTarget(
      link: _layerLink,
      child: OverlayPortal(
        controller: _portalController,
        overlayChildBuilder: (overlayContext) {
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _portalController.hide,
                ),
              ),
              CompositedTransformFollower(
                link: _layerLink,
                targetAnchor: Alignment.bottomRight,
                followerAnchor: Alignment.topRight,
                offset: Offset(0, metrics.sp8),
                child: _PopoverMenu(
                  modelContext: widget.modelContext,
                  onSelectModel: (model) {
                    widget.onUpdate(
                      widget.modelContext.copyWith(model: model),
                    );
                  },
                  onSelectStack: (stack) {
                    widget.onUpdate(
                      widget.modelContext.copyWith(stack: stack),
                    );
                    _portalController.hide();
                  },
                ),
              ),
            ],
          );
        },
        child: Semantics(
          button: true,
          label: 'Switch model or workspace stack',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              onTap: _portalController.toggle,
              child: Tooltip(
                message: 'Switch model or workspace stack',
                child: AnimatedContainer(
                  duration: metrics.motionOrZero(context, metrics.motionFast),
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.sp8 + metrics.sp4 / 2,
                    vertical: metrics.sp4,
                  ),
                  decoration: BoxDecoration(
                    color: _hovered ? colors.bgHover : colors.bgSurface,
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    border: Border.all(
                      color:
                          _hovered ? colors.borderStrong : colors.borderSubtle,
                      width: metrics.borderWidth,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.sparkles,
                        size: metrics.iconSm,
                        color: colors.accentSky,
                      ),
                      SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
                      Text(
                        '$shortModel • ${widget.modelContext.stack}',
                        style: typo.micro.copyWith(
                          color: _hovered
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                      ),
                      SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
                      Icon(
                        LucideIcons.chevronDown,
                        size: metrics.sp12,
                        color: colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PopoverMenu extends StatelessWidget {
  const _PopoverMenu({
    required this.modelContext,
    required this.onSelectModel,
    required this.onSelectStack,
  });

  final ModelContextConfig modelContext;
  final ValueChanged<String> onSelectModel;
  final ValueChanged<String> onSelectStack;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: metrics.sp32 * 8 + metrics.sp24,
        padding: EdgeInsets.all(metrics.sp12),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderStrong),
          boxShadow: metrics.overlayShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('REASONING MODEL', style: typo.sectionLabel),
            SizedBox(height: metrics.sp8),
            for (final model in kModelOptions)
              _PopoverOptionRow(
                label: model,
                selected: modelContext.model == model,
                onTap: () => onSelectModel(model),
              ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: metrics.sp8),
              child: Divider(
                height: metrics.borderWidth,
                thickness: metrics.borderWidth,
                color: colors.borderSubtle,
              ),
            ),
            Text('TARGET STACK CONTEXT', style: typo.sectionLabel),
            SizedBox(height: metrics.sp8),
            for (final stack in kStackOptions)
              _PopoverOptionRow(
                label: stack,
                selected: modelContext.stack == stack,
                onTap: () => onSelectStack(stack),
              ),
          ],
        ),
      ),
    );
  }
}

class _PopoverOptionRow extends StatefulWidget {
  const _PopoverOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_PopoverOptionRow> createState() => _PopoverOptionRowState();
}

class _PopoverOptionRowState extends State<_PopoverOptionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final bg = widget.selected
        ? colors.bgSelected
        : _hovered
            ? colors.bgHover
            : Colors.transparent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp8,
            vertical: metrics.sp4 + metrics.sp4 / 2,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.label,
                  style: typo.small.copyWith(
                    color: widget.selected || _hovered
                        ? colors.textPrimary
                        : colors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.selected)
                Icon(
                  LucideIcons.check,
                  size: metrics.iconSm,
                  color: colors.accentSky,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
