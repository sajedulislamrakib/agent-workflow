import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../data/remote_commands_repository.dart';
import '../domain/composer_models.dart';
import '../domain/commands_repository.dart';

final commandsRepositoryProvider = Provider<CommandsRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteCommandsRepository(dio: dio);
});

/// Slash-command catalog state. Falls back to [kBundledSlashCommands] on
/// any fetch failure so the composer `/` palette works offline.
final commandsControllerProvider =
    NotifierProvider<CommandsController, List<SlashCommandItem>>(
      CommandsController.new,
    );

class CommandsController extends Notifier<List<SlashCommandItem>> {
  AgentCancellationToken? _activeOp;

  @override
  List<SlashCommandItem> build() {
    ref.onDispose(() => _activeOp?.cancel());
    unawaited(load());
    return kBundledSlashCommands;
  }

  Future<void> load() async {
    final token = AgentCancellationToken();
    _activeOp = token;
    final result = await ref
        .read(commandsRepositoryProvider)
        .fetchCommands(cancelToken: token);
    result.fold((_) => null, (items) {
      if (!token.isCancelled) state = items;
    });
  }
}
