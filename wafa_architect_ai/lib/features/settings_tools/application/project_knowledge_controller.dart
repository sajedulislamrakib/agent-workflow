import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../domain/settings_tools_models.dart';
import 'settings_tools_providers.dart';

@immutable
class ProjectKnowledgeState {
  const ProjectKnowledgeState({
    this.rules = const ProjectRules(),
    this.insights = const [],
    this.projectPath,
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
    this.isOffline = false,
  });

  final ProjectRules rules;
  final List<BrainInsight> insights;
  final String? projectPath;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;
  final bool isOffline;

  ProjectKnowledgeState copyWith({
    ProjectRules? rules,
    List<BrainInsight>? insights,
    String? projectPath,
    bool clearProjectPath = false,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
    bool? isOffline,
  }) {
    return ProjectKnowledgeState(
      rules: rules ?? this.rules,
      insights: insights ?? this.insights,
      projectPath:
          clearProjectPath ? null : (projectPath ?? this.projectPath),
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

final projectKnowledgeControllerProvider =
    NotifierProvider<ProjectKnowledgeController, ProjectKnowledgeState>(
  ProjectKnowledgeController.new,
);

/// Owns WAFA.md project rules, RAG sync, and brain insights for the active
/// project root.
class ProjectKnowledgeController extends Notifier<ProjectKnowledgeState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  ProjectKnowledgeState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });
    ref.listen<String>(
      workspaceControllerProvider.select(
        (s) => '${s.activeProjectPath ?? ''}|${s.activeWorkspaceId}',
      ),
      (_, _) {
        Future<void>.microtask(() {
          if (!_disposed) unawaited(load());
        });
      },
      fireImmediately: true,
    );
    return const ProjectKnowledgeState(isLoading: true);
  }

  Future<void> load() async {
    if (_disposed) return;
    final root = settingsProjectRoot(ref);
    if (root.isEmpty) {
      state = const ProjectKnowledgeState(hasLoaded: true);
      return;
    }
    state = state.copyWith(isLoading: true, projectPath: root);
    final repo = ref.read(settingsToolsRepositoryProvider);
    final rulesResult = await repo.fetchProjectRules(root);
    final insightsResult = await repo.fetchInsights(stack: 'flutter');
    if (_disposed) return;
    final rules = rulesResult.fold((_) => const ProjectRules(), (r) => r);
    final insights =
        insightsResult.fold((_) => const <BrainInsight>[], (i) => i);
    state = state.copyWith(
      isLoading: false,
      hasLoaded: true,
      isOffline: rulesResult.isLeft || insightsResult.isLeft,
      projectPath: root,
      rules: rules,
      insights: insights,
    );
  }

  Future<bool> saveRules(String content) async {
    final root = settingsProjectRoot(ref);
    if (root.isEmpty) {
      _toast('Open a project before saving rules', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref.read(settingsToolsRepositoryProvider).saveProjectRules(
          projectPath: root,
          content: content,
          cancelToken: token,
        );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        state = state.copyWith(
          rules: ProjectRules(
            exists: true,
            filePath: state.rules.filePath.isEmpty
                ? 'WAFA.md'
                : state.rules.filePath,
            content: content,
          ),
        );
        _toast('WAFA.md saved', WafaToastTone.success);
        return true;
      },
    );
  }

  Future<bool> generateRules() async {
    final root = settingsProjectRoot(ref);
    if (root.isEmpty) {
      _toast('Open a project before generating rules', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result =
        await ref.read(settingsToolsRepositoryProvider).generateProjectRules(
              projectPath: root,
              cancelToken: token,
            );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (generated) {
        state = state.copyWith(
          rules: ProjectRules(
            exists: true,
            filePath: generated.filePath,
            content: generated.content,
          ),
        );
        _toast(
          generated.message ?? 'WAFA.md generated',
          WafaToastTone.success,
        );
        return true;
      },
    );
  }

  Future<bool> syncRag({
    required String stack,
    bool fullReindex = false,
  }) async {
    final root = settingsProjectRoot(ref);
    if (root.isEmpty) {
      _toast('Open a project before syncing RAG', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref.read(settingsToolsRepositoryProvider).syncRag(
          projectPath: root,
          stack: stack,
          fullReindex: fullReindex,
          cancelToken: token,
        );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (sync) {
        _toast(
          sync.message ??
              'Synced ${sync.indexedFiles} file(s) to the $stack index',
          WafaToastTone.success,
        );
        return true;
      },
    );
  }

  Future<bool> learn({required String topic, required String stack}) async {
    final trimmed = topic.trim();
    if (trimmed.isEmpty) {
      _toast('Enter a topic to learn', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref.read(settingsToolsRepositoryProvider).learn(
          topic: trimmed,
          stack: stack,
          projectPath: settingsProjectRoot(ref),
          cancelToken: token,
        );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast('Insight queued for $stack', WafaToastTone.success);
        unawaited(load());
        return true;
      },
    );
  }

  void cancelActiveOperation() {
    _activeOp?.cancel();
    _activeOp = null;
    if (!_disposed && state.isBusy) state = state.copyWith(isBusy: false);
  }

  void _toast(String message, WafaToastTone tone) {
    if (_disposed) return;
    ref.read(toastControllerProvider.notifier).push(message, tone);
  }
}
