import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../shell/application/layout_controller.dart';
import '../data/remote_portfolio_repository.dart';
import '../domain/portfolio_models.dart';
import '../domain/portfolio_repository.dart';

/// Dio-backed portfolio repository provider (single client source).
final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemotePortfolioRepository(dio: dio);
});

@immutable
class PortfolioState {
  const PortfolioState({
    this.categories = const [],
    this.projects = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<String> categories;
  final List<PortfolioProject> projects;
  final bool isLoading;
  final String? errorMessage;

  /// Projects filtered to [category] (null = all).
  List<PortfolioProject> projectsIn(String? category) {
    if (category == null) return projects;
    return projects.where((p) => p.category == category).toList();
  }

  PortfolioState copyWith({
    List<String>? categories,
    List<PortfolioProject>? projects,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PortfolioState(
      categories: categories ?? this.categories,
      projects: projects ?? this.projects,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Owns the portfolio project registry state (AGENTS.md §10).
class PortfolioController extends Notifier<PortfolioState> {
  @override
  PortfolioState build() => const PortfolioState();

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final Either<Failure, ({List<String> categories, List<PortfolioProject> projects})> result;
    try {
      result = await ref.read(portfolioRepositoryProvider).listProjects();
    } catch (e) {
      // Never leave the spinner up forever on unexpected failures.
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return;
    }
    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        errorMessage: failure.message,
      ),
      (data) => state = PortfolioState(
        categories: data.categories,
        projects: data.projects,
        isLoading: false,
      ),
    );
  }

  Future<bool> addProject(PortfolioProjectDraft draft) async {
    final result = await ref.read(portfolioRepositoryProvider).addProject(draft);
    return result.fold(
      (failure) {
        state = state.copyWith(errorMessage: failure.message);
        return false;
      },
      (_) {
        unawaited(load());
        return true;
      },
    );
  }

  Future<void> removeProject(String id) async {
    final result = await ref.read(portfolioRepositoryProvider).removeProject(id);
    result.fold(
      (failure) => state = state.copyWith(errorMessage: failure.message),
      (_) => state = state.copyWith(
        projects: state.projects.where((p) => p.id != id).toList(),
      ),
    );
  }
}

/// Portfolio registry state.
final portfolioControllerProvider =
    NotifierProvider<PortfolioController, PortfolioState>(PortfolioController.new);
