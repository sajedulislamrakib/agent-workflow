import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../chat/application/chat_controller.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../shell/application/layout_controller.dart';
import '../data/upwork_api_repository.dart';
import '../domain/upwork_job_models.dart';
import '../domain/upwork_repository.dart';

/// Dio-backed Upwork repository provider (single client source).
final upworkRepositoryProvider = Provider<UpworkRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return UpworkApiRepository(dio: dio);
});

/// Freelance portal state: Upwork connection, job search, cover letter
/// drafting. One owner (AGENTS.md §10). Job search surfaces the backend's
/// honest 502 until the keyed GraphQL search lands — listings are never
/// fabricated. Cover letters draft through the normal chat pipeline so the
/// user's model pinning + coding-style RAG apply.
class FreelanceController extends Notifier<FreelanceState> {
  @override
  FreelanceState build() {
    Future.microtask(_probeConnection);
    return const FreelanceReady();
  }

  Future<void> _probeConnection() async {
    try {
      final result = await ref.read(upworkRepositoryProvider).isConnected();
      final connected = result.fold((_) => false, (value) => value);
      if (connected && state is FreelanceReady) {
        state = const FreelanceConnected(jobs: []);
      }
    } catch (_) {
      // Engine offline → stay honestly disconnected.
    }
  }

  /// Saves an Upwork API key on the backend (stored 0600, never echoed).
  Future<void> connectUpwork(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      state = const FreelanceError(message: 'Enter an Upwork API key first.');
      return;
    }
    final result = await ref.read(upworkRepositoryProvider).saveApiKey(trimmed);
    result.fold(
      (failure) => state = FreelanceError(message: failure.message),
      (_) => state = const FreelanceConnected(jobs: []),
    );
  }

  /// Searches all available sources (V2): keyed GraphQL + Gmail alerts.
  /// Per-source failures are isolated — one dead source never sinks the
  /// others. Only when *every* source fails do we surface an error.
  Future<void> searchJobs(String query) async {
    state = const FreelanceSearching();
    final repo = ref.read(upworkRepositoryProvider);

    final results = await Future.wait([
      repo.searchJobs(query),
      repo.searchAlertJobs(),
    ]);
    final failures = <Failure>[
      for (final r in results)
        if (r is Left<Failure, List<UpworkJob>>) r.value,
    ];
    final merged = <UpworkJob>[
      for (final r in results)
        ...r.fold((_) => const <UpworkJob>[], (jobs) => jobs),
    ];

    if (merged.isEmpty && failures.length == results.length) {
      state = FreelanceError(message: failures.first.message);
      return;
    }

    // Dedupe by URL (fallback id): the same job can arrive via alerts and API.
    final seen = <String>{};
    final deduped = merged.where((j) {
      final key = j.url ?? j.id;
      return seen.add(key);
    }).toList();

    // Rank by budget → trust → freshness (domain comparator), then split
    // at the budget floor so below-floor jobs collapse, never vanish.
    final split = rankAndSplitJobs(deduped);
    state = FreelanceConnected(
      jobs: [...split.above, ...split.below],
      aboveFloorCount: split.above.length,
    );
  }

  /// Merges a browser-captured job into the ranked list (V2 Task 7).
  /// Captured jobs go through the same rank/split path as discovered ones.
  void addCapturedJob(UpworkJob job) {
    final current = state;
    final existing = current is FreelanceConnected ? current.jobs : const <UpworkJob>[];
    final merged = [
      job,
      ...existing.where((j) => (j.url ?? j.id) != (job.url ?? job.id)),
    ];
    final split = rankAndSplitJobs(merged);
    state = FreelanceConnected(
      jobs: [...split.above, ...split.below],
      aboveFloorCount: split.above.length,
      coverLetterDraft:
          current is FreelanceConnected ? current.coverLetterDraft : null,
    );
  }

  /// Drafts a cover letter: fetch the prompt scaffold, dispatch it through
  /// the chat pipeline, then read the streamed reply back from sessions.
  Future<void> draftCoverLetter(UpworkJob job) async {
    final current = state;
    if (current is! FreelanceConnected) return;

    final promptResult = await ref
        .read(upworkRepositoryProvider)
        .coverLetterPrompt(job);
    final prompt = promptResult.fold<String?>((_) => null, (value) => value);
    if (prompt == null) {
      state = FreelanceError(
        message: 'Could not prepare the cover-letter prompt.',
      );
      return;
    }

    final sessionsBefore = ref.read(sessionsControllerProvider);
    final activeBefore = sessionsBefore.activeSession?.id;
    ref.read(chatControllerProvider.notifier).sendPrompt(prompt, const []);

    // Poll sessions state until the assistant reply lands (streaming) —
    // bounded so the portal never spins forever.
    String? draft;
    for (var attempt = 0; attempt < 60 && draft == null; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      final sessions = ref.read(sessionsControllerProvider);
      final session =
          sessions.sessions
              .where((s) => s.id == activeBefore)
              .firstOrNull ??
          sessions.activeSession;
      final messages = session?.messages ?? const [];
      for (final message in messages.reversed) {
        if (message.role.name == 'assistant' &&
            !message.isStreaming &&
            message.content.trim().isNotEmpty) {
          draft = message.content.trim();
          break;
        }
      }
    }

    final latest = state;
    final jobs = latest is FreelanceConnected ? latest.jobs : current.jobs;
    if (draft == null) {
      state = FreelanceError(
        message:
            'Cover letter is still drafting in chat — check the Client '
            'portal chat for the streamed reply.',
      );
      // Keep jobs visible behind the error copy by re-emitting connected.
      state = FreelanceConnected(jobs: jobs);
      return;
    }
    state = FreelanceConnected(jobs: jobs, coverLetterDraft: draft);
  }

  /// Returns to the ready state (capture pane + sources remain available).
  void disconnect() => state = const FreelanceReady();
}

/// Freelance portal state provider.
final freelanceControllerProvider =
    NotifierProvider<FreelanceController, FreelanceState>(
      FreelanceController.new,
    );
