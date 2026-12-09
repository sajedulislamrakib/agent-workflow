import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/chat_models.dart';
import 'activity_timeline.dart';
import 'blueprint_card.dart';

/// Right-aligned user prompt bubble with optional attached context chips.
class UserMessageBubble extends StatelessWidget {
  const UserMessageBubble({
    super.key,
    required this.message,
  });

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: metrics.sp32 * 19,
            ),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp16,
                vertical: metrics.sp12,
              ),
              decoration: BoxDecoration(
                color: colors.bgElevated,
                borderRadius: BorderRadius.circular(metrics.radiusLarge),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.attachedContext.isNotEmpty) ...[
                    Wrap(
                      spacing: metrics.sp4 + metrics.sp4 / 2,
                      runSpacing: metrics.sp4,
                      children: [
                        for (final ctx in message.attachedContext)
                          WafaChip(label: ctx, tone: WafaChipTone.sky),
                      ],
                    ),
                    SizedBox(height: metrics.sp8),
                  ],
                  SelectableText(
                    message.content,
                    style: typo.body,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
          Padding(
            padding: EdgeInsets.only(right: metrics.sp4),
            child: Text(
              message.timestamp,
              style: typo.micro.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Assistant response column with Wafa avatar, activity timeline, Markdown
/// prose/tables/code blocks, streaming indicator, and interactive Blueprint card.
class AssistantMessageColumn extends StatelessWidget {
  const AssistantMessageColumn({
    super.key,
    required this.message,
    required this.activeWorkspaceId,
    required this.onOpenFile,
    required this.onRetryTool,
    required this.onApproveBlueprint,
    required this.onRequestRevision,
    required this.onCopyPlan,
    required this.onToast,
  });

  final ChatMessage message;
  final String activeWorkspaceId;
  final void Function(String workspaceId, String filePath) onOpenFile;
  final ValueChanged<String> onRetryTool;
  final ValueChanged<String> onApproveBlueprint;
  final void Function(String blueprintId, String feedback) onRequestRevision;
  final ValueChanged<BlueprintData> onCopyPlan;
  final ValueChanged<String> onToast;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const WafaAvatarMark(),
            SizedBox(width: metrics.sp8),
            Text(
              'Wafa',
              style: typo.bodyMedium.copyWith(fontWeight: FontWeight.w600),
            ),
            SizedBox(width: metrics.sp8),
            Text(
              message.timestamp,
              style: typo.micro.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        SizedBox(height: metrics.sp8 + metrics.sp4 / 2),
        Padding(
          padding: EdgeInsets.only(left: metrics.sp32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.activities.isNotEmpty)
                ActivityTimeline(
                  activities: message.activities,
                  summary: message.activitySummary,
                  defaultExpanded: message.activitiesExpandedDefault,
                  onOpenFile: onOpenFile,
                  onRetryTool: onRetryTool,
                ),
              if (message.content.isNotEmpty)
                MarkdownBody(
                  data: message.content,
                  selectable: true,
                  extensionSet: md.ExtensionSet.gitHubFlavored,
                  styleSheet: _buildMarkdownStyleSheet(colors, metrics, typo),
                  builders: {
                    'pre': _WafaPreCodeBuilder(
                      onOpenInInspector: (path) =>
                          onOpenFile(activeWorkspaceId, path),
                      onCopied: onToast,
                    ),
                  },
                ),
              if (message.isStreaming) ...[
                SizedBox(height: metrics.sp4),
                const _StreamingCaret(),
              ],
              if (message.blueprint != null)
                BlueprintCard(
                  blueprint: message.blueprint!,
                  onApprove: onApproveBlueprint,
                  onRequestRevision: onRequestRevision,
                  onCopyPlan: onCopyPlan,
                ),
            ],
          ),
        ),
      ],
    );
  }

  MarkdownStyleSheet _buildMarkdownStyleSheet(
    WafaColors colors,
    WafaMetrics metrics,
    WafaTypography typo,
  ) {
    return MarkdownStyleSheet(
      p: typo.body,
      h1: typo.title,
      h2: typo.heading,
      h3: typo.heading,
      strong: typo.body.copyWith(fontWeight: FontWeight.w600),
      em: typo.body.copyWith(fontStyle: FontStyle.italic),
      code: typo.codeSmall.copyWith(
        color: colors.accentSky,
        backgroundColor: colors.bgElevated,
      ),
      listBullet: typo.body.copyWith(color: colors.textSecondary),
      blockSpacing: metrics.sp12,
      tableHead: typo.sectionLabel.copyWith(color: colors.textSecondary),
      tableBody: typo.small.copyWith(color: colors.textPrimary),
      tableBorder: TableBorder.all(
        color: colors.borderSubtle,
        width: metrics.borderWidth,
      ),
      tableCellsPadding: EdgeInsets.symmetric(
        horizontal: metrics.sp12,
        vertical: metrics.sp8,
      ),
      tableHeadAlign: TextAlign.left,
    );
  }
}

class _WafaPreCodeBuilder extends MarkdownElementBuilder {
  _WafaPreCodeBuilder({
    required this.onOpenInInspector,
    required this.onCopied,
  });

  final ValueChanged<String> onOpenInInspector;
  final ValueChanged<String> onCopied;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    String language = 'dart';
    String? filePath;
    String code = element.textContent;

    final children = element.children;
    if (children != null && children.isNotEmpty) {
      final first = children.first;
      if (first is md.Element && first.tag == 'code') {
        code = first.textContent;
        final cls = first.attributes['class'] ?? '';
        if (cls.startsWith('language-')) {
          final rawHeader = cls.substring('language-'.length);
          final colonIdx = rawHeader.indexOf(':');
          if (colonIdx >= 0) {
            language = rawHeader.substring(0, colonIdx);
            filePath = rawHeader.substring(colonIdx + 1);
          } else {
            language = rawHeader;
          }
        }
      }
    }

    return WafaCodeBlock(
      language: language,
      filePath: filePath,
      code: code.trimRight(),
      onOpenInInspector: filePath != null ? onOpenInInspector : null,
      onCopied: onCopied,
    );
  }
}

class _StreamingCaret extends StatefulWidget {
  const _StreamingCaret();

  @override
  State<_StreamingCaret> createState() => _StreamingCaretState();
}

class _StreamingCaretState extends State<_StreamingCaret>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    return FadeTransition(
      opacity: _controller,
      child: Container(
        width: metrics.sp8,
        height: metrics.sp16,
        decoration: BoxDecoration(
          color: colors.accentSky,
          borderRadius: BorderRadius.circular(metrics.accentBarWidth),
        ),
      ),
    );
  }
}
