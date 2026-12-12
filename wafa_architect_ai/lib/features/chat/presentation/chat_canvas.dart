import 'package:flutter/material.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/agent_role.dart';
import '../../orchestrator/domain/orchestrator_models.dart';
import '../domain/chat_models.dart';
import '../domain/composer_models.dart';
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
    this.fastMode = false,
    this.onToggleFastMode,
    this.onApprovePlan,
    this.onRejectPlan,
    this.onResolveApproval,
    this.orchestratorBusy = false,
    this.commands = kBundledSlashCommands,
    this.routerModels = const [],
    this.activeModelId,
    this.favoriteModelIds = const {},
    this.onSelectModel,
    this.onToggleFavorite,
    this.supervisorEffort,
    this.onSelectEffort,
    this.pendingApprovalCount = 0,
    this.onPendingApprovalTap,
    this.footerBranch,
    this.sessionInputTokens = 0,
    this.sessionOutputTokens = 0,
    this.sessionCostUsd = 0,
  });

  final List<ChatMessage> messages;
  final bool isStreaming;
  final bool isLoading;
  final bool engineConnected;
  final String endpoint;
  final String activeWorkspaceId;
  final String? activeWorkspaceName;
  final List<String> attachableFilePaths;
  final void Function(String prompt, List<String> mentions, bool fastMode)
  onSendPrompt;
  final VoidCallback onStopGeneration;
  final ValueChanged<String> onApproveBlueprint;
  final void Function(String blueprintId, String feedback) onRequestRevision;
  final ValueChanged<BlueprintData> onCopyPlan;
  final void Function(String workspaceId, String filePath) onOpenFile;
  final ValueChanged<String> onRetryTool;
  final VoidCallback onRetryEngine;
  final ValueChanged<String> onToast;
  final bool fastMode;
  final VoidCallback? onToggleFastMode;
  final ValueChanged<ExecutionPlan>? onApprovePlan;
  final ValueChanged<ExecutionPlan>? onRejectPlan;
  final void Function(ApprovalItem item, bool approved)? onResolveApproval;
  final bool orchestratorBusy;
  final List<SlashCommandItem> commands;
  final List<RouterModel> routerModels;
  final String? activeModelId;
  final Set<String> favoriteModelIds;
  final ValueChanged<String?>? onSelectModel;
  final ValueChanged<String>? onToggleFavorite;
  final ReasoningEffort? supervisorEffort;
  final ValueChanged<ReasoningEffort>? onSelectEffort;
  final int pendingApprovalCount;
  final VoidCallback? onPendingApprovalTap;
  final String? footerBranch;
  final int sessionInputTokens;
  final int sessionOutputTokens;
  final double sessionCostUsd;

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
          Expanded(child: _buildTimeline(context, metrics)),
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
                  fastMode: widget.fastMode,
                  onToggleFastMode: widget.onToggleFastMode,
                  onSendPrompt: widget.onSendPrompt,
                  onStopGeneration: widget.onStopGeneration,
                  onRetryEngine: widget.onRetryEngine,
                  commands: widget.commands,
                  routerModels: widget.routerModels,
                  activeModelId: widget.activeModelId,
                  favoriteModelIds: widget.favoriteModelIds,
                  onSelectModel: widget.onSelectModel,
                  onToggleFavorite: widget.onToggleFavorite,
                  supervisorEffort: widget.supervisorEffort,
                  onSelectEffort: widget.onSelectEffort,
                  pendingApprovalCount: widget.pendingApprovalCount,
                  onPendingApprovalTap: widget.onPendingApprovalTap,
                  footerBranch: widget.footerBranch,
                  sessionInputTokens: widget.sessionInputTokens,
                  sessionOutputTokens: widget.sessionOutputTokens,
                  sessionCostUsd: widget.sessionCostUsd,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Message timeline. Loading/empty states keep the simple scroll view;
  /// real threads use a lazy builder so only visible messages (plus the
  /// streaming tail) are built per frame, never the whole history.
  Widget _buildTimeline(BuildContext context, WafaMetrics metrics) {
    if (widget.isLoading || widget.messages.isEmpty) {
      // Bounded-height viewport so Center truly centers the hero; content
      // taller than the viewport scrolls instead of sliding under the
      // pinned composer (the screenshot overlap bug).
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp24,
              vertical: metrics.sp24,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LayoutLimits.chatMaxWidth,
                  ),
                  child: _buildBody(context),
                ),
              ),
            ),
          );
        },
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp24,
        vertical: metrics.sp24,
      ),
      itemCount: widget.messages.length + 1,
      itemBuilder: (context, index) {
        if (index >= widget.messages.length) {
          return SizedBox(height: metrics.sp24);
        }
        final message = widget.messages[index];
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LayoutLimits.chatMaxWidth,
            ),
            child: Padding(
              padding: EdgeInsets.only(
                bottom: index == widget.messages.length - 1
                    ? 0
                    : metrics.sp24 + metrics.sp4,
              ),
              child: message.role == ChatRole.user
                  ? UserMessageBubble(
                      key: ValueKey('msg-${message.id}'),
                      message: message,
                    )
                  : AssistantMessageColumn(
                      key: ValueKey('msg-${message.id}'),
                      message: message,
                      activeWorkspaceId: widget.activeWorkspaceId,
                      onOpenFile: widget.onOpenFile,
                      onRetryTool: widget.onRetryTool,
                      onApproveBlueprint: widget.onApproveBlueprint,
                      onRequestRevision: widget.onRequestRevision,
                      onCopyPlan: widget.onCopyPlan,
                      onToast: widget.onToast,
                      onApprovePlan: widget.onApprovePlan,
                      onRejectPlan: widget.onRejectPlan,
                      onResolveApproval: widget.onResolveApproval,
                      orchestratorBusy: widget.orchestratorBusy,
                    ),
            ),
          ),
        );
      },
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
        onSelectPrompt: (prompt) =>
            widget.onSendPrompt(prompt, const [], widget.fastMode),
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
              onApprovePlan: widget.onApprovePlan,
              onRejectPlan: widget.onRejectPlan,
              onResolveApproval: widget.onResolveApproval,
              orchestratorBusy: widget.orchestratorBusy,
            ),
        ],
        SizedBox(height: metrics.sp24),
      ],
    );
  }
}
