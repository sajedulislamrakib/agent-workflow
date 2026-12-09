/// Single source of truth for local engine configuration, endpoint routes,
/// and SSE JSON field names.
///
/// Toggle [useMockEngine] to `false` once the local Node.js + LangGraph server
/// is running on [defaultBaseUrl] and the `TODO(confirm)` entries below are
/// verified against your backend contract.
abstract final class EngineConfig {
  /// Switch between [MockAgentRepository] (`true`) and [SseAgentRepository] (`false`).
  static const bool useMockEngine = true;

  static const String defaultBaseUrl = 'http://localhost:3333';

  static const Duration healthPollInterval = Duration(seconds: 5);
  static const Duration healthTimeout = Duration(seconds: 3);
  static const Duration autoRetryDelay = Duration(seconds: 3);

  // ===========================================================================
  // HTTP Endpoint Paths — TODO(confirm) against real backend routes
  // ===========================================================================

  /// TODO(confirm): Health check route returning HTTP 200 when engine is ready.
  static const String healthPath = '/health';

  /// TODO(confirm): SSE streaming endpoint accepting POST prompt payload.
  static const String streamPromptPath = '/api/agent/stream';

  /// TODO(confirm): Endpoint called when user approves a 4-phase Blueprint.
  static const String approveBlueprintPath = '/api/agent/blueprint/approve';

  /// TODO(confirm): Endpoint called when user submits Blueprint revision notes.
  static const String reviseBlueprintPath = '/api/agent/blueprint/revise';

  // ===========================================================================
  // Request JSON Payload Keys — TODO(confirm) against backend request schema
  // ===========================================================================

  /// TODO(confirm): Request payload keys sent to [streamPromptPath].
  static const String reqSessionIdKey = 'sessionId';
  static const String reqPromptKey = 'prompt';
  static const String reqAttachedContextKey = 'attachedContext';
  static const String reqWorkspaceIdKey = 'workspaceId';
  static const String reqModelKey = 'model';
  static const String reqStackKey = 'stack';

  /// TODO(confirm): Request payload keys sent to blueprint endpoints.
  static const String reqBlueprintIdKey = 'blueprintId';
  static const String reqFeedbackKey = 'feedback';

  // ===========================================================================
  // Health Response JSON Keys — TODO(confirm) against /health response body
  // ===========================================================================

  /// TODO(confirm): Key and expected healthy value in `/health` JSON response.
  static const String healthStatusKey = 'status';
  static const String healthOkValue = 'ok';

  // ===========================================================================
  // SSE Event Names — TODO(confirm) against LangGraph SSE `event:` frames
  // ===========================================================================

  static const String eventThinking = 'thinking';
  static const String eventToolStart = 'toolStart';
  static const String eventToolEnd = 'toolEnd';
  static const String eventToken = 'token';
  static const String eventBlueprint = 'blueprint';
  static const String eventFileWritten = 'fileWritten';
  static const String eventError = 'error';
  static const String eventDone = 'done';

  // ===========================================================================
  // SSE Payload JSON Field Names — TODO(confirm) against backend `data:` JSON
  // ===========================================================================

  /// TODO(confirm): Common event timestamp / message keys.
  static const String fieldTimestamp = 'timestamp';
  static const String fieldMessage = 'message';
  static const String fieldCode = 'code';
  static const String fieldRecoverable = 'recoverable';

  /// TODO(confirm): `toolStart` / `toolEnd` payload keys.
  static const String fieldTool = 'tool';
  static const String fieldToolId = 'toolId';
  static const String fieldId = 'id';
  static const String fieldKind = 'kind';
  static const String fieldLabel = 'label';
  static const String fieldStatus = 'status';
  static const String fieldDurationLabel = 'durationLabel';
  static const String fieldErrorDetails = 'errorDetails';

  /// TODO(confirm): `token` payload key.
  static const String fieldDelta = 'delta';

  /// TODO(confirm): `fileWritten` payload keys.
  static const String fieldWorkspaceId = 'workspaceId';
  static const String fieldPath = 'path';
  static const String fieldFilePath = 'filePath';
  static const String fieldContent = 'content';
  static const String fieldLanguage = 'language';

  /// TODO(confirm): `blueprint` payload keys.
  static const String fieldBlueprint = 'blueprint';
  static const String fieldProjectName = 'projectName';
  static const String fieldSummary = 'summary';
  static const String fieldStack = 'stack';
  static const String fieldPhases = 'phases';
  static const String fieldNumber = 'number';
  static const String fieldTitle = 'title';
  static const String fieldFileCount = 'fileCount';
  static const String fieldItems = 'items';
  static const String fieldDone = 'done';
  static const String fieldRevisionNote = 'revisionNote';
}
