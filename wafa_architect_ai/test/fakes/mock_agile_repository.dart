import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/agile/domain/agile_models.dart';
import 'package:wafa_architect_ai/features/agile/domain/agile_repository.dart';

/// Deterministic offline-first backlog repository for tests and mock sessions.
class MockAgileRepository implements AgileRepository {
  MockAgileRepository({List<BacklogItem>? seed}) : _items = [...?seed];

  final List<BacklogItem> _items;
  int _seq = 0;

  bool paused = false;
  bool workerActive = false;

  List<BacklogItem> get items => List.unmodifiable(_items);

  @override
  Future<Either<Failure, List<BacklogItem>>> listBacklog({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    final filtered = projectPath == null || projectPath.isEmpty
        ? _items
        : _items.where((i) => i.projectPath == projectPath);
    return Right(List.unmodifiable(filtered.toList(growable: false)));
  }

  @override
  Future<Either<Failure, EnqueuedBacklogItem>> enqueue({
    required String projectPath,
    required String title,
    required String requirements,
    required BacklogPriority priority,
    required BacklogExecutionMode executionMode,
    String? modelId,
    AgentCancellationToken? cancelToken,
  }) async {
    _seq += 1;
    final item = BacklogItem(
      id: 'bl-new-$_seq',
      projectPath: projectPath,
      title: title,
      requirements: requirements,
      priority: priority,
      status: BacklogStatus.queued,
      executionMode: executionMode,
    );
    _items.add(item);
    final queued = _items.where((i) => i.status.isQueued).length;
    return Right(
      EnqueuedBacklogItem(
        item: item,
        queuePosition: queued,
        workerActive: workerActive,
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> updateItem({
    required String id,
    BacklogPriority? priority,
    String? title,
    String? requirements,
    AgentCancellationToken? cancelToken,
  }) async {
    final index = _items.indexWhere((i) => i.id == id);
    if (index >= 0) {
      _items[index] = _items[index].copyWith(
        priority: priority,
        title: title,
        requirements: requirements,
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> removeItem(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async {
    _items.removeWhere((i) => i.id == id);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> controlQueue({
    required String projectPath,
    required bool paused,
    AgentCancellationToken? cancelToken,
  }) async {
    this.paused = paused;
    return const Right(unit);
  }

  /// Test helper: mutates a stored item's status (+ optional summary).
  void setStatus(String id, BacklogStatus status, {String? summary}) {
    final index = _items.indexWhere((i) => i.id == id);
    if (index < 0) return;
    _items[index] = _items[index].copyWith(status: status, summary: summary);
  }
}
