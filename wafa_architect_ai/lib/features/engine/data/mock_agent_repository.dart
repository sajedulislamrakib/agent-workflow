import 'dart:async';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../sessions/data/mock_session_repository.dart';
import '../domain/agent_event.dart';
import '../domain/agent_repository.dart';
import '../domain/tool_activity.dart';

/// Deterministic offline mock implementation of [AgentRepository].
class MockAgentRepository implements AgentRepository {
  const MockAgentRepository();

  @override
  Future<Either<Failure, bool>> checkHealth() async => const Right(true);

  @override
  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  }) async {
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  }) async {
    return const Right(unit);
  }

  @override
  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String prompt,
    required List<String> attachedContext,
    required String workspaceId,
    required String model,
    required String stack,
    AgentCancellationToken? cancelToken,
  }) {
    final controller = StreamController<AgentEvent>();
    final timers = <Timer>[];
    var closed = false;

    void closeStream() {
      if (closed) return;
      closed = true;
      for (final t in timers) {
        t.cancel();
      }
      timers.clear();
      if (!controller.isClosed) {
        unawaited(controller.close());
      }
    }

    cancelToken?.addListener(closeStream);

    void schedule(Duration delay, void Function() fn) {
      if (closed || (cancelToken?.isCancelled ?? false)) return;
      timers.add(
        Timer(delay, () {
          if (closed || (cancelToken?.isCancelled ?? false)) return;
          fn();
        }),
      );
    }

    final wantsBlueprint =
        RegExp(r'blueprint|scaffold|phase|app', caseSensitive: false)
            .hasMatch(prompt);
    final baseId = 't-${DateTime.now().microsecondsSinceEpoch}';

    controller.add(
      AgentThinkingEvent(
        message: 'Indexing $stack context via $model...',
        timestamp: DateTime.now(),
      ),
    );

    schedule(const Duration(milliseconds: 60), () {
      controller.add(
        AgentToolStartEvent(
          tool: ToolActivity(
            id: '$baseId-1',
            kind: ToolKind.rag,
            label: 'Searching Personal Codebase (Flutter)',
            status: ToolStatus.running,
          ),
          timestamp: DateTime.now(),
        ),
      );
      controller.add(
        AgentToolStartEvent(
          tool: ToolActivity(
            id: '$baseId-2',
            kind: ToolKind.read,
            label: 'Reading lib/core/theme/wafa_theme.dart',
            status: ToolStatus.queued,
            filePath: 'lib/core/theme/wafa_theme.dart',
            workspaceId: workspaceId,
          ),
          timestamp: DateTime.now(),
        ),
      );
      controller.add(
        AgentToolStartEvent(
          tool: ToolActivity(
            id: '$baseId-3',
            kind: ToolKind.write,
            label: 'Writing lib/features/shell/presentation/workspace_note.dart',
            status: ToolStatus.queued,
            filePath: 'lib/features/shell/presentation/workspace_note.dart',
            workspaceId: workspaceId,
          ),
          timestamp: DateTime.now(),
        ),
      );
    });

    schedule(const Duration(milliseconds: 420), () {
      controller.add(
        AgentToolEndEvent(
          toolId: '$baseId-1',
          status: ToolStatus.done,
          durationLabel: '0.8s',
          timestamp: DateTime.now(),
        ),
      );
      controller.add(
        AgentToolStartEvent(
          tool: ToolActivity(
            id: '$baseId-2',
            kind: ToolKind.read,
            label: 'Reading lib/core/theme/wafa_theme.dart',
            status: ToolStatus.running,
            filePath: 'lib/core/theme/wafa_theme.dart',
            workspaceId: workspaceId,
          ),
          timestamp: DateTime.now(),
        ),
      );
    });

    schedule(const Duration(milliseconds: 850), () {
      controller.add(
        AgentToolEndEvent(
          toolId: '$baseId-2',
          status: ToolStatus.done,
          durationLabel: '0.4s',
          timestamp: DateTime.now(),
        ),
      );
      controller.add(
        AgentToolStartEvent(
          tool: ToolActivity(
            id: '$baseId-3',
            kind: ToolKind.write,
            label: 'Writing lib/features/shell/presentation/workspace_note.dart',
            status: ToolStatus.running,
            filePath: 'lib/features/shell/presentation/workspace_note.dart',
            workspaceId: workspaceId,
          ),
          timestamp: DateTime.now(),
        ),
      );
    });

    const generatedContent = '''import 'package:flutter/foundation.dart';

@immutable
class WorkspaceArchitectureNote {
  const WorkspaceArchitectureNote({
    required this.title,
    required this.verifiedAt,
    required this.checklist,
  });

  final String title;
  final DateTime verifiedAt;
  final List<String> checklist;
}
''';

    final reply = wantsBlueprint
        ? '''
I inspected `wafa_architect_ai` and prepared a 4-phase implementation plan aligned with your `WafaColors` and `WafaMetrics` tokens.

- **Zero hardcoded values**: every component resolves colors and typography from `BuildContext`.
- **Keyboard-first**: all navigation and blueprint actions map cleanly to macOS `SingleActivator` shortcuts.

Review the blueprint below and press **Cmd+Enter** when you are ready for me to scaffold the files.'''
        : '''
I reviewed your workspace context and verified `lib/core/theme/wafa_theme.dart` against your Material 3 macOS guidelines.

### Findings & Generated Artifact

- **Theme isolation**: `WafaColors`, `WafaMetrics`, and `WafaTypography` cleanly separate visual tokens from widget build logic.
- **SSE readiness**: `AgentEvent` sealed subclasses cover `thinking`, `toolStart`, `toolEnd`, `token`, `blueprint`, `fileWritten`, and `error`.

```dart:lib/features/shell/presentation/workspace_note.dart
@immutable
class WorkspaceArchitectureNote {
  const WorkspaceArchitectureNote({
    required this.title,
    required this.verifiedAt,
    required this.checklist,
  });
}
```''';

    schedule(const Duration(milliseconds: 1250), () {
      controller.add(
        AgentToolEndEvent(
          toolId: '$baseId-3',
          status: ToolStatus.done,
          durationLabel: '0.7s',
          timestamp: DateTime.now(),
        ),
      );
      controller.add(
        AgentFileWrittenEvent(
          workspaceId: workspaceId,
          path: 'lib/features/shell/presentation/workspace_note.dart',
          content: generatedContent,
          language: 'dart',
          timestamp: DateTime.now(),
        ),
      );

      final chunks = <String>[];
      for (var i = 0; i < reply.length; i += 24) {
        final end = (i + 24 > reply.length) ? reply.length : i + 24;
        chunks.add(reply.substring(i, end));
      }

      for (var idx = 0; idx < chunks.length; idx++) {
        final isLast = idx == chunks.length - 1;
        final chunk = chunks[idx];
        schedule(Duration(milliseconds: 24 * (idx + 1)), () {
          controller.add(
            AgentTokenEvent(delta: chunk, timestamp: DateTime.now()),
          );
          if (isLast) {
            if (wantsBlueprint) {
              controller.add(
                AgentBlueprintEvent(
                  blueprint: kInitialBlueprint.copyWith(
                    id: 'bp-${DateTime.now().millisecondsSinceEpoch}',
                  ),
                  timestamp: DateTime.now(),
                ),
              );
            }
            closeStream();
          }
        });
      }
    });

    controller.onCancel = closeStream;
    return controller.stream;
  }
}
