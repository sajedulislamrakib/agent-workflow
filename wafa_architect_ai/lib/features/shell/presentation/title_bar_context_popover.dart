import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/agent_role.dart';
import '../domain/shell_models.dart';

/// Anchored popover for selecting the active reasoning model and target
/// stack context. Models are fuzzy-searchable, grouped by provider, with
/// a pinned ★ Favorites section and per-row star toggles. Selecting a
/// model (or Auto) fires `POST /api/models/select` via [onSelectModel].
///
/// The menu body itself is the shared [ModelSelectorMenu] (also used by
/// the composer picker); this widget only adds the stack footer section.
class TitleBarContextPopover extends StatefulWidget {
  const TitleBarContextPopover({
    super.key,
    required this.modelContext,
    required this.onUpdate,
    this.routerModels = const [],
    this.activeModelId,
    this.onSelectModel,
    this.favoriteModelIds = const {},
    this.onToggleFavorite,
  });

  final ModelContextConfig modelContext;
  final ValueChanged<ModelContextConfig> onUpdate;
  final List<RouterModel> routerModels;
  final String? activeModelId;

  /// `null` selects Auto Smart Routing.
  final ValueChanged<String?>? onSelectModel;
  final Set<String> favoriteModelIds;
  final ValueChanged<String>? onToggleFavorite;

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

    final isAuto =
        widget.activeModelId == null || widget.activeModelId!.isEmpty;
    String shortModel = isAuto ? 'Auto' : widget.activeModelId!;
    if (!isAuto) {
      for (final model in widget.routerModels) {
        if (model.id == widget.activeModelId) {
          shortModel = model.label.split(' ').first;
          break;
        }
      }
    }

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
                child: ModelSelectorMenu(
                  models: widget.routerModels,
                  activeModelId: widget.activeModelId,
                  favoriteModelIds: widget.favoriteModelIds,
                  onToggleFavorite: widget.onToggleFavorite ?? (_) {},
                  onSelectModel: (modelId) {
                    widget.onSelectModel?.call(modelId);
                    _portalController.hide();
                  },
                  footer: _StackSection(
                    currentStack: widget.modelContext.stack,
                    onSelectStack: (stack) {
                      widget.onUpdate(
                        widget.modelContext.copyWith(stack: stack),
                      );
                      _portalController.hide();
                    },
                  ),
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
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width < 1400
                        ? metrics.sp32 * 6
                        : metrics.sp32 * 10,
                  ),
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
                        color: _hovered
                            ? colors.borderStrong
                            : colors.borderSubtle,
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
                        Flexible(
                          child: Text(
                            '$shortModel • ${widget.modelContext.stack}',
                            style: typo.micro.copyWith(
                              color: _hovered
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
      ),
    );
  }
}

/// "TARGET STACK CONTEXT" footer section of the title-bar popover menu.
class _StackSection extends StatelessWidget {
  const _StackSection({
    required this.currentStack,
    required this.onSelectStack,
  });

  final String currentStack;
  final ValueChanged<String> onSelectStack;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
          _StackOptionRow(
            label: stack,
            selected: currentStack == stack,
            onTap: () => onSelectStack(stack),
          ),
      ],
    );
  }
}

class _StackOptionRow extends StatefulWidget {
  const _StackOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_StackOptionRow> createState() => _StackOptionRowState();
}

class _StackOptionRowState extends State<_StackOptionRow> {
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
