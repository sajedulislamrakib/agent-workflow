import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../engine/domain/agent_role.dart';
import '../domain/chat_models.dart';

/// Horizontal strip of specialist agent lane badges for a message.
///
/// Active lanes show a pulsating dot in `accentSky`; settled lanes show a solid
/// success check. Ordered by execution phase.
class AgentLaneStrip extends StatelessWidget {
  const AgentLaneStrip({super.key, required this.lanes});

  final List<AgentLaneInfo> lanes;

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final ordered = List<AgentLaneInfo>.from(lanes)
      ..sort((a, b) {
        final roleA = agentRoleFromId(a.role);
        final roleB = agentRoleFromId(b.role);
        final phaseA = roleA?.phase.index ?? 99;
        final phaseB = roleB?.phase.index ?? 99;
        if (phaseA != phaseB) return phaseA.compareTo(phaseB);
        return (roleA?.index ?? 99).compareTo(roleB?.index ?? 99);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SPECIALIST LANES', style: typo.sectionLabel),
        SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
        Wrap(
          spacing: metrics.sp4 + metrics.sp4 / 2,
          runSpacing: metrics.sp4,
          children: [for (final lane in ordered) _LaneBadge(lane: lane)],
        ),
      ],
    );
  }
}

class _LaneBadge extends StatelessWidget {
  const _LaneBadge({required this.lane});

  final AgentLaneInfo lane;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final role = agentRoleFromId(lane.role);
    final label = role?.label ?? agentRoleLabel(lane.role);
    final phaseLabel = role?.phase.label ?? 'Agent';
    final accent = lane.active ? colors.accentSky : colors.statusSuccess;
    final hasStatus = lane.status.trim().isNotEmpty;

    return Tooltip(
      message: hasStatus ? '$phaseLabel · ${lane.status}' : phaseLabel,
      child: Container(
        constraints: BoxConstraints(maxWidth: metrics.sp32 * 7),
        padding: EdgeInsets.symmetric(
          horizontal: metrics.sp8,
          vertical: metrics.sp4 + metrics.sp4 / 2,
        ),
        decoration: BoxDecoration(
          color: colors.tintFill(accent),
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
          border: Border.all(color: colors.tintBorder(accent)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (lane.active)
              _PulseDot(color: accent)
            else
              Icon(LucideIcons.check, size: metrics.sp12, color: accent),
            SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: typo.micro.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hasStatus)
                    Text(
                      lane.status,
                      style: typo.micro.copyWith(
                        color: colors.textMuted,
                        fontSize: typo.micro.fontSize != null
                            ? typo.micro.fontSize! - 0.5
                            : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color});

  final Color color;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final dot = Container(
      width: metrics.dotSize,
      height: metrics.dotSize,
      decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
    );
    if (MediaQuery.disableAnimationsOf(context)) return dot;
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.35,
        end: 1,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: dot,
    );
  }
}
