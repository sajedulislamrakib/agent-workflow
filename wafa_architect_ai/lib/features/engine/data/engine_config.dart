import '../../../core/network/api_endpoints.dart';

/// Engine feature configuration pointing to [ApiEndpoints] as the single source of truth.
abstract final class EngineConfig {
  /// Switch between [MockAgentRepository] (`true`) and [SseAgentRepository] (`false`).
  static const bool useMockEngine = false;

  static const String defaultBaseUrl = ApiEndpoints.defaultBaseUrl;
  static const Duration healthPollInterval = ApiEndpoints.healthPollInterval;
  static const Duration healthTimeout = ApiEndpoints.healthTimeout;
  static const Duration autoRetryDelay = ApiEndpoints.autoRetryDelay;
}
