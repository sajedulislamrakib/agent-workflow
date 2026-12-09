/// Single source of truth for all Wafa Architect AI backend API endpoints,
/// timeouts, JSON keys, SSE event types, and tool identifiers.
abstract final class ApiEndpoints {
  // Base configuration
  static const String defaultBaseUrl = 'http://localhost:3333';
  static const String defaultHostPort = 'localhost:3333';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(minutes: 5);
  static const Duration healthTimeout = Duration(seconds: 3);
  static const Duration healthPollInterval = Duration(seconds: 5);
  static const Duration autoRetryDelay = Duration(seconds: 3);

  // REST & SSE endpoint paths
  static const String health = '/api/health';
  static const String chatStream = '/api/chat/stream';
  static const String resetSession = '/api/reset';
  static const String workspaces = '/api/workspaces';

  /// Path for reading a single workspace file: `GET /api/workspaces/:project/file?path=...`
  static String workspaceFile(String projectName) =>
      '/api/workspaces/${Uri.encodeComponent(projectName)}/file';

  // Request / response JSON keys
  static const String keySessionId = 'sessionId';
  static const String keyMessage = 'message';
  static const String keyPath = 'path';
  static const String keyContent = 'content';
  static const String keyProjects = 'projects';
  static const String keyName = 'name';
  static const String keyFiles = 'files';
  static const String keyOk = 'ok';
  static const String keyError = 'error';
  static const String keyStatus = 'status';
  static const String keyEngine = 'engine';
  static const String healthStatusOnline = 'online';

  // SSE envelope keys (`data: {"type": string, "data": any}`)
  static const String sseTypeKey = 'type';
  static const String sseDataKey = 'data';
  static const String sseToolNameKey = 'name';
  static const String sseToolArgsKey = 'args';

  // SSE event type names
  static const String sseEventToolStart = 'tool_start';
  static const String sseEventToolEnd = 'tool_end';
  static const String sseEventMessage = 'message';
  static const String sseEventError = 'error';
  static const String sseEventDone = 'done';

  // Known LangGraph tool identifiers
  static const String toolFetchPersonalCodingStyle =
      'fetch_personal_coding_style';
  static const String toolListWorkspaceProjects = 'list_workspace_projects';
  static const String toolListProjectFiles = 'list_project_files';
  static const String toolReadProjectFile = 'read_project_file';
  static const String toolWriteProjectFile = 'write_project_file';
  static const String toolDeleteWorkspaceProject = 'delete_workspace_project';
  static const String toolTavilySearch = 'tavily_search';
  static const String toolReadWebpage = 'read_webpage';
}
