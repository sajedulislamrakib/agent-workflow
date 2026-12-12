import 'package:dio/dio.dart';

import '../../features/engine/domain/agent_repository.dart';

/// Bridges the pure-Dart [AgentCancellationToken] used by `domain/` onto Dio's
/// [CancelToken] so every repository cancels identically (DRY).
///
/// Returns `null` when [handle] is null, which Dio treats as "not cancellable".
CancelToken? bindCancelToken(
  AgentCancellationToken? handle, {
  String reason = 'Request stopped',
}) {
  if (handle == null) return null;
  final token = CancelToken();
  handle.addListener(() {
    if (!token.isCancelled) token.cancel(reason);
  });
  return token;
}
