import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../data/remote_settings_tools_repository.dart';
import '../domain/settings_tools_repository.dart';

/// Live Dio-backed settings-tools repository (rules/RAG, Flutter, telemetry).
final settingsToolsRepositoryProvider = Provider<SettingsToolsRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteSettingsToolsRepository(dio: dio);
});

/// The root used by settings tooling: the global project path when one is
/// open, otherwise the active workspace root (empty when neither exists).
String settingsProjectRoot(Ref ref) {
  final state = ref.read(workspaceControllerProvider);
  final activePath = (state.activeProjectPath ?? '').trim();
  if (activePath.isNotEmpty) return activePath;
  final root = (state.activeWorkspace?.rootPath ?? '').trim();
  return root;
}
