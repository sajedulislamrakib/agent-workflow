import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/posix_path.dart';
import '../../../core/widgets/widgets.dart';
import '../application/project_knowledge_controller.dart';

/// Project Rules & RAG settings pane: WAFA.md editor, auto-generation,
/// incremental/full RAG sync, and brain topic learning + insights.
class ProjectRulesSection extends ConsumerStatefulWidget {
  const ProjectRulesSection({super.key});

  @override
  ConsumerState<ProjectRulesSection> createState() => _ProjectRulesSectionState();
}

class _ProjectRulesSectionState extends ConsumerState<ProjectRulesSection> {
  final TextEditingController _rules = TextEditingController();
  final TextEditingController _topic = TextEditingController();
  String _stack = 'flutter';
  bool _fullReindex = false;
  String? _syncedPath;

  @override
  void dispose() {
    _rules.dispose();
    _topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(projectKnowledgeControllerProvider);
    final notifier = ref.read(projectKnowledgeControllerProvider.notifier);

    if (state.hasLoaded &&
        state.projectPath != null &&
        _syncedPath != state.projectPath) {
      _syncedPath = state.projectPath;
      _rules.text = state.rules.content;
    }

    if (state.projectPath == null || state.projectPath!.isEmpty) {
      return WafaEmptyState(
        compact: true,
        icon: LucideIcons.fileText,
        title: 'No project selected',
        description:
            'Open a project folder to load and edit its WAFA.md rules and sync '
            'its RAG index.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Project rules',
                style: typo.sectionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              state.rules.exists
                  ? truncatePosixPath(state.projectPath!)
                  : 'not generated',
              style: typo.micro.copyWith(color: colors.textMuted),
            ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        WafaLabeledField(
          label: 'WAFA.MD CONTENT',
          controller: _rules,
          hintText: '# Stack\n- Follow the detected backend stack…',
          maxLines: 9,
          enabled: !state.isBusy,
        ),
        SizedBox(height: metrics.sp8),
        Wrap(
          spacing: metrics.sp8,
          runSpacing: metrics.sp8,
          children: [
            WafaButton(
              variant: WafaButtonVariant.primary,
              compact: true,
              icon: LucideIcons.save,
              label: state.isBusy ? 'Working…' : 'Save Rules',
              onPressed: state.isBusy ? null : () => notifier.saveRules(_rules.text),
            ),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.sparkles,
              label: 'Auto-Generate',
              onPressed: state.isBusy ? null : notifier.generateRules,
            ),
          ],
        ),
        SizedBox(height: metrics.sp20),
        Text('Codebase memory', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Wrap(
          spacing: metrics.sp4 + metrics.sp4 / 2,
          runSpacing: metrics.sp4,
          children: [
            for (final stack in const ['flutter', 'nextjs', 'react', 'react-native'])
              WafaChip(
                label: stack,
                tone: _stack == stack ? WafaChipTone.sky : WafaChipTone.neutral,
                onTap: state.isBusy ? null : () => setState(() => _stack = stack),
              ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        Row(
          children: [
            Expanded(
              child: Text('Full reindex (clear + rebuild)', style: typo.small),
            ),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              active: _fullReindex,
              label: _fullReindex ? 'On' : 'Off',
              onPressed: state.isBusy
                  ? null
                  : () => setState(() => _fullReindex = !_fullReindex),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.primary,
              compact: true,
              icon: LucideIcons.refreshCw,
              label: 'Sync RAG',
              onPressed: state.isBusy
                  ? null
                  : () => notifier.syncRag(stack: _stack, fullReindex: _fullReindex),
            ),
          ],
        ),
        SizedBox(height: metrics.sp20),
        Text('Learned insights', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: WafaLabeledField(
                label: 'Topic',
                controller: _topic,
                hintText: 'Riverpod 3 migration patterns',
                enabled: !state.isBusy,
              ),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.brain,
              label: 'Learn',
              onPressed: state.isBusy
                  ? null
                  : () => notifier.learn(topic: _topic.text, stack: _stack),
            ),
          ],
        ),
        SizedBox(height: metrics.sp12),
        if (state.insights.isEmpty)
          Text('No insights yet for $_stack.', style: typo.small)
        else
          for (final insight in state.insights.take(8)) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(metrics.sp12),
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    insight.topic,
                    style: typo.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (insight.summary.isNotEmpty) ...[
                    SizedBox(height: metrics.sp4),
                    Text(insight.summary, style: typo.small),
                  ],
                  if (insight.sourceUrls.isNotEmpty) ...[
                    SizedBox(height: metrics.sp4),
                    Text(
                      insight.sourceUrls.first,
                      style: typo.micro.copyWith(color: colors.accentSky),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: metrics.sp8),
          ],
      ],
    );
  }
}
