import 'package:flutter/material.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/chat_models.dart';
import 'chat_empty_state.dart';
import 'message_widgets.dart';
import 'smart_composer.dart';

/// Center conversational workspace canvas (max 760px prose column + floating composer).
class ChatCanvas extends StatefulWidget {
  const ChatCanvas({
    super.key,
    required this.messages,
    required this.isStreaming,
    required this.isLoading,
    required this.engineConnected,
    required this.endpoint,
    required this.activeWorkspaceId,
    required this.activeWorkspaceName,
    required this.attachableFilePaths,
    required this.onSendPrompt,
    required this.onStopGeneration,
    required this.onApproveBlueprint,
    required this.onRequestRevision,
    required this.onCopyPlan,
    required this.onOpenFile,
    required this.onRetryTool,
    required this.onRetryEngine,
    required this.onToast,
  });

  final List<ChatMessage> messages;
  final bool isStreaming;
  final bool isLoading;
  final bool engineConnected;
  final String endpoint;
  final String activeWorkspaceId;
  final String? activeWorkspaceName;
  final List<String> attachableFilePaths;
  final void Function(String prompt, List<String> attachedContext) onSendPrompt;
  final VoidCallback onStopGeneration;
  final ValueChanged<String> onApproveBlueprint;
  final void Function(String blueprintId, String feedback) onRequestRevision;
  final ValueChanged<BlueprintData> onCopyPlan;
  final void Function(String workspaceId, String filePath) onOpenFile;
  final ValueChanged<String> onRetryTool;
  final VoidCallback onRetryEngine;
  final ValueChanged<String> onToast;

  @override
  State<ChatCanvas> createState() => _ChatCanvasState();
}

class _ChatCanvasState extends State<ChatCanvas> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant ChatCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final grew = widget.messages.length > oldWidget.messages.length;
    if (grew || widget.isStreaming) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        final max = _scrollController.position.maxScrollExtent;
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        if (reduceMotion) {
          _scrollController.jumpTo(max);
        } else {
          _scrollController.animateTo(
            max,
            duration: context.wafaMetrics.motionSlow,
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    return ColoredBox(
      color: colors.bgBase,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp24,
                vertical: metrics.sp24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LayoutLimits.chatMaxWidth,
                  ),
                  child: _buildBody(context),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              metrics.sp24,
              metrics.sp8,
              metrics.sp24,
              metrics.sp16,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: LayoutLimits.chatMaxWidth,
                ),
                child: SmartComposer(
                  isStreaming: widget.isStreaming,
                  engineConnected: widget.engineConnected,
                  endpoint: widget.endpoint,
                  activeWorkspaceName: widget.activeWorkspaceName,
                  attachableFilePaths: widget.attachableFilePaths,
                  onSendPrompt: widget.onSendPrompt,
                  onStopGeneration: widget.onStopGeneration,
                  onRetryEngine: widget.onRetryEngine,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    if (widget.isLoading) {
      return Padding(
        padding: EdgeInsets.only(top: metrics.sp16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: metrics.sp32 * 14,
                padding: EdgeInsets.all(metrics.sp16),
                decoration: BoxDecoration(
                  color: colors.bgElevated,
                  borderRadius: BorderRadius.circular(metrics.radiusLarge),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WafaSkeletonLine(height: metrics.sp12),
                    SizedBox(height: metrics.sp8),
                    WafaSkeletonLine(
                      width: metrics.sp32 * 9,
                      height: metrics.sp12,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: metrics.sp24),
            Row(
              children: [
                WafaSkeletonLine(width: metrics.sp24, height: metrics.sp24),
                SizedBox(width: metrics.sp8),
                WafaSkeletonLine(width: metrics.sp32 * 2, height: metrics.sp12),
              ],
            ),
            SizedBox(height: metrics.sp12),
            Container(
              padding: EdgeInsets.all(metrics.sp12),
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: BorderRadius.circular(metrics.radiusMedium),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: WafaSkeletonLine(
                width: metrics.sp32 * 8,
                height: metrics.sp12,
              ),
            ),
            SizedBox(height: metrics.sp12),
            WafaSkeletonLine(height: metrics.sp12),
            SizedBox(height: metrics.sp8),
            WafaSkeletonLine(width: metrics.sp32 * 18, height: metrics.sp12),
            SizedBox(height: metrics.sp8),
            WafaSkeletonLine(width: metrics.sp32 * 14, height: metrics.sp12),
          ],
        ),
      );
    }

    if (widget.messages.isEmpty) {
      return ChatEmptyState(
        onSelectPrompt: (prompt) => widget.onSendPrompt(prompt, const []),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.messages.length; i++) ...[
          if (i > 0) SizedBox(height: metrics.sp24 + metrics.sp4),
          if (widget.messages[i].role == ChatRole.user)
            UserMessageBubble(
              key: ValueKey('msg-${widget.messages[i].id}'),
              message: widget.messages[i],
            )
          else
            AssistantMessageColumn(
              key: ValueKey('msg-${widget.messages[i].id}'),
              message: widget.messages[i],
              activeWorkspaceId: widget.activeWorkspaceId,
              onOpenFile: widget.onOpenFile,
              onRetryTool: widget.onRetryTool,
              onApproveBlueprint: widget.onApproveBlueprint,
              onRequestRevision: widget.onRequestRevision,
              onCopyPlan: widget.onCopyPlan,
              onToast: widget.onToast,
            ),
        ],
        SizedBox(height: metrics.sp24),
      ],
    );
  }
}
