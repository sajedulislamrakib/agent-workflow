import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/widgets.dart';
import '../../chat/application/chat_controller.dart';
import '../../chat/application/commands_controller.dart';
import '../../chat/domain/chat_models.dart';
import '../../chat/presentation/chat_canvas.dart';
import '../../engine/application/engine_controller.dart';
import '../../engine/application/model_router_controller.dart';
import '../../engine/domain/agent_role.dart';
import '../../orchestrator/application/orchestrator_controller.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../../workspace/application/worktree_controller.dart';
import '../../workspace/domain/workspace_models.dart';
import '../application/layout_controller.dart';
import 'shell_project_actions.dart';

/// Central canvas pane. This is the only pane that rebuilds on SSE token
/// flushes: it watches message/session state, while the title bar,
/// sidebar, and explorer keep their own narrow watches.
class ShellCanvasPane extends ConsumerWidget {
  const ShellCanvasPane({super.key, required this.projectActions});

  final ShellProjectActions projectActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsState = ref.watch(sessionsControllerProvider);
    final activeSession = sessionsState.activeSession;
    final isHydratingSession =
        sessionsState.loadingSessionId != null &&
        sessionsState.loadingSessionId == sessionsState.activeSessionId;
    final activeMessages = isHydratingSession
        ? const <ChatMessage>[]
        : (activeSession?.messages ?? const <ChatMessage>[]);

    final isStreaming = ref.watch(
      chatControllerProvider.select((s) => s.isStreaming),
    );
    final engineConnected = ref.watch(
      engineControllerProvider.select((e) => e.isConnected),
    );
    final isChecking = ref.watch(
      engineControllerProvider.select((e) => e.isChecking && !e.isConnected),
    );
    final modelContext = ref.watch(modelContextProvider);
    final orchestratorBusy = ref.watch(
      orchestratorControllerProvider.select((s) => s.isBusy),
    );
    final approvalsBusy = ref.watch(
      approvalsControllerProvider.select((s) => s.isBusy),
    );
    final wsState = ref.watch(workspaceControllerProvider);
    final activeWorkspace =
        wsState.workspaces
            .where((w) => w.id == wsState.activeWorkspaceId)
            .firstOrNull ??
        wsState.workspaces.firstOrNull;
    final attachableFilePaths = activeWorkspace != null
        ? WorkspaceTreeUtils.flattenFiles(activeWorkspace.files)
              .map((f) => f.path)
              .toList(growable: false)
        : const <String>[];

    // Kilo composer state: slash commands, model picker, approval badge,
    // footer branch + per-session token totals (summed from messages).
    final commands = ref.watch(commandsControllerProvider);
    final routerState = ref.watch(modelRouterControllerProvider);
    final supervisorEffort = routerState
        .assignmentFor(AgentRole.supervisor)
        ?.reasoningEffort;
    final pendingApprovalCount = ref.watch(
      approvalsControllerProvider.select((s) => s.pending.length),
    );
    final footerBranch = ref.watch(
      worktreeControllerProvider.select(
        (s) =>
            s.worktrees.where((w) => w.isMain).firstOrNull?.branchLabel ??
            s.worktrees.firstOrNull?.branchLabel,
      ),
    );
    var sessionInputTokens = 0;
    var sessionOutputTokens = 0;
    var sessionCostUsd = 0.0;
    for (final m in activeMessages) {
      final usage = m.tokenUsage;
      if (usage != null) {
        sessionInputTokens += usage.inputTokens;
        sessionOutputTokens += usage.outputTokens;
        sessionCostUsd += usage.estimatedCostUsd;
      }
    }

    final chatNotifier = ref.read(chatControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);
    final orchestratorNotifier = ref.read(
      orchestratorControllerProvider.notifier,
    );
    final approvalsNotifier = ref.read(approvalsControllerProvider.notifier);

    return ChatCanvas(
      key: const Key('pane-canvas'),
      messages: activeMessages,
      isStreaming: isStreaming,
      isLoading: isChecking || isHydratingSession,
      engineConnected: engineConnected,
      endpoint: modelContext.endpoint,
      activeWorkspaceId: activeWorkspace?.id ?? 'ws-wafa-architect',
      activeWorkspaceName: activeWorkspace?.name,
      attachableFilePaths: attachableFilePaths,
      fastMode: modelContext.fastMode,
      onToggleFastMode: () {
        ref
            .read(modelContextProvider.notifier)
            .update(modelContext.copyWith(fastMode: !modelContext.fastMode));
      },
      onSendPrompt: (prompt, mentions, fastMode) {
        chatNotifier.sendPrompt(
          prompt,
          mentions,
          fastMode: fastMode,
          activeProjectPath:
              wsState.activeProjectPath ?? activeWorkspace?.rootPath ?? '',
          activeWorkspaceId: activeWorkspace?.id ?? 'ws-wafa-architect',
        );
      },
      onStopGeneration: chatNotifier.stopGeneration,
      onApproveBlueprint: chatNotifier.approveBlueprint,
      onRequestRevision: chatNotifier.requestRevision,
      onCopyPlan: chatNotifier.copyPlan,
      onOpenFile: (wsId, path) =>
          unawaited(projectActions.openFile(wsId, path)),
      onRetryTool: (_) {
        toastNotifier.push(
          'Retried Tavily lookup — recovered cleanly',
          WafaToastTone.success,
        );
      },
      onRetryEngine: () {
        unawaited(
          ref.read(engineControllerProvider.notifier).retryConnection(),
        );
      },
      onToast: (msg) => toastNotifier.push(msg, WafaToastTone.success),
      orchestratorBusy: orchestratorBusy || approvalsBusy,
      onApprovePlan: (plan) =>
          unawaited(orchestratorNotifier.approvePlan(plan, approved: true)),
      onRejectPlan: (plan) =>
          unawaited(orchestratorNotifier.approvePlan(plan, approved: false)),
      onResolveApproval: (item, approved) =>
          unawaited(approvalsNotifier.resolve(item, approved: approved)),
      commands: commands,
      routerModels: routerState.models,
      activeModelId: routerState.activeOverrideId.isEmpty
          ? null
          : routerState.activeOverrideId,
      favoriteModelIds: routerState.favoriteModelIds,
      onSelectModel: (modelId) => unawaited(
        ref.read(modelRouterControllerProvider.notifier).selectModel(modelId),
      ),
      onToggleFavorite: (modelId) => ref
          .read(modelRouterControllerProvider.notifier)
          .toggleFavorite(modelId),
      supervisorEffort: supervisorEffort,
      onSelectEffort: (effort) {
        final assignment = routerState.assignmentFor(AgentRole.supervisor);
        if (assignment == null) return;
        unawaited(
          ref
              .read(modelRouterControllerProvider.notifier)
              .updateRole(
                AgentRole.supervisor,
                modelId: assignment.pinnedModelId,
                reasoningEffort: effort,
              ),
        );
      },
      pendingApprovalCount: pendingApprovalCount,
      onPendingApprovalTap: () => toastNotifier.push(
        pendingApprovalCount > 0
            ? '$pendingApprovalCount approval(s) pending in the timeline below'
            : 'No pending approvals',
        WafaToastTone.warning,
      ),
      footerBranch: footerBranch,
      sessionInputTokens: sessionInputTokens,
      sessionOutputTokens: sessionOutputTokens,
      sessionCostUsd: sessionCostUsd,
    );
  }
}
