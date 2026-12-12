/// Single source of truth for all Wafa Architect AI backend API endpoints,
/// timeouts, JSON keys, SSE event types, and tool identifiers.
///
/// Mirrors `docs/BACKEND_API_SPEC.md` exactly. Never hardcode a route, payload
/// key, or SSE event type anywhere else in the app.
abstract final class ApiEndpoints {
  // ── Base configuration ────────────────────────────────────────────────────
  static const String defaultBaseUrl = 'http://localhost:3333';
  static const String defaultHostPort = 'localhost:3333';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(minutes: 5);

  /// Per-request receive cap for interactive reads (digest/triage): these
  /// must fail fast with an honest error instead of spinning for minutes.
  /// The 5-minute default stays for SSE streams.
  static const Duration interactiveReceiveTimeout = Duration(seconds: 30);
  static const Duration healthTimeout = Duration(seconds: 3);
  static const Duration healthPollInterval = Duration(seconds: 5);
  static const Duration autoRetryDelay = Duration(seconds: 3);

  // ── Health & capabilities ─────────────────────────────────────────────────
  static const String health = '/api/health';

  // ── Global project workspace ──────────────────────────────────────────────
  static const String projectOpen = '/api/project/open';
  static const String projectTree = '/api/project/tree';
  static const String projectFile = '/api/project/file';
  static const String projectBackendInfo = '/api/project/backend-info';

  // ── Streaming chat (SSE) ──────────────────────────────────────────────────
  static const String chatStream = '/api/chat/stream';

  // ── Persistent chat history ───────────────────────────────────────────────
  static const String sessions = '/api/sessions';
  static const String resetSession = '/api/reset';
  static String sessionById(String sessionId) =>
      '/api/sessions/${Uri.encodeComponent(sessionId)}';

  // ── Non-blocking background jobs ──────────────────────────────────────────
  static const String jobs = '/api/jobs';
  static const String jobSpawn = '/api/jobs/spawn';
  static const String sdlcRun = '/api/sdlc/run';
  static String jobById(String id) => '/api/jobs/${Uri.encodeComponent(id)}';

  // ── Smart model router ────────────────────────────────────────────────────
  static const String models = '/api/models';
  static const String modelsRegister = '/api/models/register';
  static const String modelsOllamaLocal = '/api/models/ollama/local';
  static const String modelsSelect = '/api/models/select';
  static const String modelsDiscover = '/api/models/discover';
  static String modelById(String id) =>
      '/api/models/${Uri.encodeComponent(id)}';
  static String modelTest(String id) =>
      '/api/models/${Uri.encodeComponent(id)}/test';

  // Model registration / discovery keys
  static const String keyModel = 'model';
  static const String keyModels = 'models';
  static const String keyActiveOverride = 'activeOverride';
  static const String keyProvider = 'provider';
  static const String keyBaseURL = 'baseURL';
  static const String keyApiKeyEnv = 'apiKeyEnv';
  static const String keyApiKey = 'apiKey';
  static const String keyIsLocalOllama = 'isLocalOllama';
  static const String keyLatencyMs = 'latencyMs';
  static const String keyAutoApprove = 'autoApprove';

  // ── Specialist agent roles ────────────────────────────────────────────────
  static const String agentsRoles = '/api/agents/roles';
  static String agentRole(String role) =>
      '/api/agents/roles/${Uri.encodeComponent(role)}';

  // ── Integrations (Google Workspace / Upwork) ─────────────────────────────
  static const String integrations = '/api/integrations';
  static const String googleConfig = '/api/integrations/google/config';
  static const String googleOauthStart = '/api/integrations/google/oauth/start';
  static const String googleOauthCallback =
      '/api/integrations/google/callback';
  static const String googleDigest = '/api/integrations/google/digest';
  static const String googleTriage = '/api/integrations/google/triage';
  static const String googleMailDraft = '/api/integrations/google/mail/draft';
  static const String googleMailSend = '/api/integrations/google/mail/send';
  static const String googleCalendarEvents =
      '/api/integrations/google/calendar/events';
  static const String googleMail = '/api/integrations/google/mail';
  static const String googleDriveFiles = '/api/integrations/google/drive/files';
  static const String googleDriveFolders =
      '/api/integrations/google/drive/folders';
  static const String googleDriveUpload =
      '/api/integrations/google/drive/files/upload';
  static const String googleTriageRules =
      '/api/integrations/google/triage-rules';

  static String googleMailById(String id) => '$googleMail/$id';
  static String googleMailModify(String id) => '$googleMail/$id/modify';
  static String googleMailTrash(String id) => '$googleMail/$id/trash';
  static String googleCalendarEventById(String id) =>
      '$googleCalendarEvents/$id';
  static String googleDriveFileById(String id) => '$googleDriveFiles/$id';
  static const String googleDisconnect = '/api/integrations/google';
  static const String upworkKey = '/api/integrations/upwork/key';
  static const String upworkJobs = '/api/integrations/upwork/jobs';
  static const String upworkAlerts = '/api/integrations/upwork/alerts';
  static const String upworkCoverLetter =
      '/api/integrations/upwork/cover-letter';

  static const String keyGoogle = 'google';
  static const String keyUpwork = 'upwork';
  static const String keyClientId = 'clientId';
  static const String keyClientSecret = 'clientSecret';
  static const String keyConfigured = 'configured';
  static const String keySource = 'source';
  static const String keyGmailAlert = 'gmail-alert';
  static const String keyAuthUrl = 'authUrl';
  static const String keyState = 'state';
  static const String keyRedirectUri = 'redirectUri';
  static const String keyCode = 'code';
  static const String keyVerifier = 'verifier';
  static const String keyUnreadEmailCount = 'unreadEmailCount';
  static const String keyRecentEmails = 'recentEmails';
  static const String keyUpcomingEvents = 'upcomingEvents';
  static const String keyRecentFiles = 'recentFiles';
  static const String keyFetchedAt = 'fetchedAt';
  static const String keyImportant = 'important';
  static const String keyOther = 'other';
  static const String keyFrom = 'from';
  static const String keySnippet = 'snippet';
  static const String keySubject = 'subject';
  static const String keyIsStarred = 'isStarred';
  static const String keyIsUnread = 'isUnread';
  static const String keyReasons = 'reasons';
  static const String keyTo = 'to';
  static const String keyBody = 'body';
  static const String keyConfirmed = 'confirmed';
  static const String keySummary = 'summary';
  static const String keyStartIso = 'startIso';
  static const String keyEndIso = 'endIso';
  static const String keyDescription = 'description';
  static const String keyIncludeWriteScopes = 'includeWriteScopes';
  static const String keyJobs = 'jobs';
  static const String keyJobTitle = 'jobTitle';
  static const String keyJobDescription = 'jobDescription';
  static const String keyPrompt = 'prompt';
  static const String keyBudget = 'budget';
  static const String keyBudgetMaxUsd = 'budgetMaxUsd';
  static const String keyBudgetMinUsd = 'budgetMinUsd';
  static const String keyClientPaymentVerified = 'clientPaymentVerified';
  static const String keyConnectsCost = 'connectsCost';
  static const String keyPostedAt = 'postedAt';

  // ── Project portfolio ─────────────────────────────────────────────────────
  static const String keyCategories = 'categories';
  static const String keyCategory = 'category';
  static const String keyProject = 'project';
  static const String keyLastOpenedAt = 'lastOpenedAt';
  static const String keyCreateDirectory = 'createDirectory';
  static const String portfolioProjects = '/api/portfolio/projects';
  static String portfolioProjectById(String id) =>
      '/api/portfolio/projects/${Uri.encodeComponent(id)}';
  static String portfolioLaunch(String id) =>
      '/api/portfolio/projects/${Uri.encodeComponent(id)}/launch';

  // ── Agile sprint backlog ──────────────────────────────────────────────────
  static const String agileBacklog = '/api/agile/backlog';
  static const String agileBacklogControl = '/api/agile/backlog/control';
  static String agileBacklogItem(String id) =>
      '/api/agile/backlog/${Uri.encodeComponent(id)}';

  // Agile backlog keys/values
  static const String keyItems = 'items';
  static const String keyItem = 'item';
  static const String keyTitle = 'title';
  static const String keyRequirements = 'requirements';
  static const String keyPriority = 'priority';
  static const String keyExecutionMode = 'executionMode';
  static const String keyQueuePosition = 'queuePosition';
  static const String keyWorkerActive = 'workerActive';
  static const String keyCreatedAt = 'createdAt';
  static const String keyStartedAt = 'startedAt';
  static const String keyCompletedAt = 'completedAt';
  static const String keyAction = 'action';

  static const String backlogStatusQueued = 'queued';
  static const String backlogStatusInProgress = 'in_progress';
  static const String backlogStatusCompleted = 'completed';
  static const String backlogStatusFailed = 'failed';

  static const String backlogPriorityHigh = 'high';
  static const String backlogPriorityMedium = 'medium';
  static const String backlogPriorityLow = 'low';

  static const String backlogModeSdlc = 'sdlc';
  static const String backlogModeParallelTeam = 'parallel-team';

  static const String backlogControlPause = 'pause';
  static const String backlogControlResume = 'resume';

  // ── Slash commands & attachments ──────────────────────────────────────────
  static const String commands = '/api/commands';
  static const String attachmentsUpload = '/api/attachments/upload';

  // Slash command payload keys (GET /api/commands)
  static const String keyCommands = 'commands';
  static const String keyCommandName = 'command';
  static const String keyCommandRole = 'role';
  static const String keyCommandLabel = 'label';

  static const String keyPreferredTier = 'preferredTier';

  // ── Token & cost analytics ────────────────────────────────────────────────
  static const String analyticsUsage = '/api/analytics/usage';

  // ── Flutter DevTools / DTD bridge ─────────────────────────────────────────
  static const String flutterStatus = '/api/flutter/status';
  static const String flutterDtdConnect = '/api/flutter/dtd/connect';
  static const String flutterHotReload = '/api/flutter/hot-reload';
  static const String flutterAudit = '/api/flutter/audit';
  static const String flutterGoldenQa = '/api/flutter/golden-qa';
  static const String flutterReleasePrepare = '/api/flutter/release/prepare';

  // ── Domain blueprints & native permissions ────────────────────────────────
  static const String blueprints = '/api/blueprints';
  static const String blueprintsScaffold = '/api/blueprints/scaffold';
  static const String blueprintsPermissions = '/api/blueprints/permissions';

  // ── MCP hub & budget guard ────────────────────────────────────────────────
  static const String mcpServers = '/api/mcp/servers';
  static const String budget = '/api/budget';
  static String mcpServerById(String id) =>
      '/api/mcp/servers/${Uri.encodeComponent(id)}';
  static String mcpServerTest(String id) =>
      '/api/mcp/servers/${Uri.encodeComponent(id)}/test';

  // MCP server keys/values
  static const String keyServers = 'servers';
  static const String keyPresets = 'presets';
  static const String keyDetectedProjectStacks = 'detectedProjectStacks';
  static const String keyEnabled = 'enabled';
  static const String keyTransport = 'transport';
  static const String keyActivationMode = 'activationMode';
  static const String keyTargetStacks = 'targetStacks';
  static const String keyMatchedForProject = 'matchedForProject';
  static const String keyArgs = 'args';
  static const String keyEnv = 'env';
  static const String keyUrl = 'url';
  static const String keyHeaders = 'headers';
  static const String keyToolsCount = 'toolsCount';
  static const String keyTools = 'tools';

  static const String mcpTransportStdio = 'stdio';
  static const String mcpTransportHttp = 'http';
  static const String mcpTransportSse = 'sse';

  static const String mcpActivationAutoStack = 'auto-stack';
  static const String mcpActivationAlways = 'always';
  static const String mcpActivationManual = 'manual';

  // Budget guard keys
  static const String keyDailyBudgetUsd = 'dailyBudgetUsd';
  static const String keyMonthlyBudgetUsd = 'monthlyBudgetUsd';
  static const String keySlidingWindowMessages = 'slidingWindowMessages';
  static const String keyAutoDowngradeOnBudget = 'autoDowngradeOnBudget';
  static const String keyFallbackOrder = 'fallbackOrder';

  // ── Project rules, RAG, approvals, voice ──────────────────────────────────
  static const String projectRules = '/api/project/rules';
  static const String projectRulesGenerate = '/api/project/rules/generate';
  static const String ragSync = '/api/rag/sync';
  static const String approvalsPending = '/api/approvals/pending';
  static String approvalResolve(String id) =>
      '/api/approvals/${Uri.encodeComponent(id)}/resolve';
  static const String voiceTranscribe = '/api/voice/transcribe';

  // ── Self-learning brain ───────────────────────────────────────────────────
  static const String brainLearn = '/api/brain/learn';
  static const String brainInsights = '/api/brain/insights';
  static const String brainRecommend = '/api/brain/recommend';

  // ── Autonomous orchestrator ───────────────────────────────────────────────
  static const String orchestratorPlan = '/api/orchestrator/plan';
  static const String orchestratorPlans = '/api/orchestrator/plans';
  static String orchestratorPlanById(String id) =>
      '/api/orchestrator/plans/${Uri.encodeComponent(id)}';
  static String orchestratorApprove(String id) =>
      '/api/orchestrator/plans/${Uri.encodeComponent(id)}/approve';

  // ── Git worktrees ─────────────────────────────────────────────────────────
  static const String worktrees = '/api/worktrees';
  static const String worktreesMerge = '/api/worktrees/merge';

  // Worktree keys/values
  static const String keyWorktrees = 'worktrees';
  static const String keyWorktreePath = 'worktreePath';
  static const String keyBranch = 'branch';
  static const String keyHead = 'head';
  static const String keyIsMain = 'isMain';
  static const String keyFeatureName = 'featureName';
  static const String keyBaseBranch = 'baseBranch';
  static const String keyBranchName = 'branchName';
  static const String keyTargetBranch = 'targetBranch';
  static const String keyDeleteBranchAfterMerge = 'deleteBranchAfterMerge';
  static const String keyMergedInto = 'mergedInto';
  static const String keyRemovedWorktree = 'removedWorktree';
  static const String keyWorktreeAction = 'action';
  static const String worktreeActionCreate = 'create';
  static const String worktreeActionList = 'list';
  static const String worktreeActionMerge = 'merge_and_cleanup';
  static const String worktreeActionRemove = 'remove';

  // ── Sessions payload keys ───────────────────────────────────────────────
  static const String keySessions = 'sessions';
  static const String keySession = 'session';
  static const String keyMessages = 'messages';
  static const String keyToolsUsed = 'tools_used';
  static const String keyActiveProjectPathSnake = 'active_project_path';
  static const String keyUpdatedAtSnake = 'updated_at';
  static const String keyCreatedAtSnake = 'created_at';

  // ── Request / response JSON keys ──────────────────────────────────────────
  static const String keySessionId = 'sessionId';
  static const String keyMessage = 'message';
  static const String keyPath = 'path';
  static const String keyContent = 'content';
  static const String keyProjects = 'projects';
  static const String keyName = 'name';
  static const String keyFiles = 'files';
  static const String keySize = 'size';
  static const String keyOk = 'ok';
  static const String keyError = 'error';
  static const String keyStatus = 'status';
  static const String keyEngine = 'engine';
  static const String keyCapabilities = 'capabilities';
  static const String keyDefaultRoot = 'defaultRoot';
  static const String healthStatusOnline = 'online';

  // Project workspace keys
  static const String keyActiveProjectPath = 'activeProjectPath';
  static const String keyProjectPath = 'projectPath';
  static const String keyRoot = 'root';
  static const String keyCreateIfMissing = 'createIfMissing';

  // Chat request keys
  static const String keyModelId = 'modelId';
  static const String keyFastMode = 'fastMode';
  static const String keyMentions = 'mentions';
  static const String keyAttachments = 'attachments';
  static const String keyAttachmentName = 'name';
  static const String keyAttachmentMimeType = 'mimeType';
  static const String keyAttachmentBase64 = 'base64Data';
  static const String keyAttachmentText = 'textContent';

  // Model routing keys
  static const String keyId = 'id';
  static const String keyLabel = 'label';
  static const String keyQ = 'q';
  static const String keyLabelIds = 'labelIds';
  static const String keyMaxResults = 'maxResults';
  static const String keyPageToken = 'pageToken';
  static const String keyNextPageToken = 'nextPageToken';
  static const String keyAddLabelIds = 'addLabelIds';
  static const String keyRemoveLabelIds = 'removeLabelIds';
  static const String keyTimeMin = 'timeMin';
  static const String keyTimeMax = 'timeMax';
  static const String keyEvents = 'events';
  static const String keyEvent = 'event';
  static const String keyFile = 'file';
  static const String keyParentId = 'parentId';
  static const String keyMimeType = 'mimeType';
  static const String keyContentBase64 = 'contentBase64';
  static const String keyRules = 'rules';
  static const String keyClientDomains = 'clientDomains';
  static const String keyKeywords = 'keywords';
  static const String keyFullAccess = 'fullAccess';
  static const String keyHtmlLink = 'htmlLink';
  static const String keyModifiedTime = 'modifiedTime';
  static const String keyWebViewLink = 'webViewLink';
  static const String keyTrashed = 'trashed';
  static const String keyDate = 'date';
  static const String keyBodyText = 'body';
  static const String keyModelName = 'modelName';
  static const String keyTier = 'tier';
  static const String keyProviderType = 'providerType';
  static const String keyProviderId = 'providerId';
  static const String keyProviderName = 'providerName';
  static const String keyIsFavorite = 'isFavorite';
  static const String keyContextLength = 'contextLength';

  // Provider type values for discovery/registration.
  static const String providerOpenAiCompatible = 'openai-compatible';
  static const String providerGoogle = 'google';
  static const String providerOllama = 'ollama';
  static const String keySpecialistRole = 'specialistRole';
  static const String keyReasoningEffort = 'reasoningEffort';
  static const String keyInstantMode = 'instantMode';

  // Routing / progress / telemetry keys
  static const String keyCommand = 'command';
  static const String keyResolvedMentions = 'resolvedMentions';
  static const String keyAttachmentCount = 'attachmentCount';
  static const String keyRole = 'role';
  static const String keyInputTokens = 'inputTokens';
  static const String keyOutputTokens = 'outputTokens';
  static const String keyTotalTokens = 'totalTokens';
  static const String keyEstimatedCostUsd = 'estimatedCostUsd';

  // Governance keys
  static const String keyFromModel = 'fromModel';
  static const String keyToModel = 'toModel';
  static const String keyReason = 'reason';
  static const String keyRule = 'rule';
  static const String keyDetail = 'detail';
  static const String keyApprovalId = 'approvalId';
  static const String keyActionType = 'actionType';
  static const String keyTarget = 'target';
  static const String keyPlanId = 'planId';
  static const String keyGoal = 'goal';

  static const String keyWaves = 'waves';
  static const String keyEstimateCostUsd = 'estimatedCostUsd';

  // Orchestrator / approval keys/values
  static const String keyPlans = 'plans';
  static const String keyPlan = 'plan';
  static const String keyAnalysis = 'analysis';
  static const String keyArchitectureBlueprint = 'architectureBlueprint';
  static const String keyTasks = 'tasks';
  static const String keyInstructions = 'instructions';
  static const String keyDependsOn = 'dependsOn';
  static const String keyHandoffContract = 'handoffContract';
  static const String keyParallel = 'parallel';
  static const String keyWave = 'wave';
  static const String keyApproved = 'approved';
  static const String keyEditedWaves = 'editedWaves';
  static const String keyApprovals = 'approvals';
  static const String keyFromTaskId = 'fromTaskId';
  static const String keyFromRole = 'fromRole';
  static const String keyToTaskId = 'toTaskId';
  static const String keyToRole = 'toRole';
  static const String keyContextSummary = 'contextSummary';

  static const String planStatusAwaiting = 'awaiting_approval';
  static const String planStatusRunning = 'running';
  static const String planStatusCompleted = 'completed';
  static const String planStatusFailed = 'failed';
  static const String planStatusRejected = 'rejected';

  // Settings-workspace keys (rules/RAG, Flutter tools, telemetry)
  static const String keyExists = 'exists';
  static const String keyFilePath = 'filePath';
  static const String keyStack = 'stack';
  static const String keyFullReindex = 'fullReindex';
  static const String keyTopic = 'topic';
  static const String keySourceUrls = 'sourceUrls';
  static const String keyInsights = 'insights';
  static const String keyDartMcpAvailable = 'dartMcpAvailable';
  static const String keyFvmDetected = 'fvmDetected';
  static const String keySdkPath = 'sdkPath';
  static const String keyActiveDtdUri = 'activeDtdUri';
  static const String keyAvailableMcpTools = 'availableMcpTools';
  static const String keyConnected = 'connected';
  static const String keyDtdUri = 'dtdUri';
  static const String keyFullRestart = 'fullRestart';
  static const String keyReloaded = 'reloaded';
  static const String keyMode = 'mode';
  static const String keyPermissions = 'permissions';
  static const String keyPatchedFiles = 'patchedFiles';
  static const String keyFilesCreated = 'filesCreated';
  static const String keyPermissionsConfigured = 'permissionsConfigured';
  static const String keyUpdateGoldens = 'updateGoldens';
  static const String keyBumpType = 'bumpType';
  static const String keyAppName = 'appName';
  static const String keyTotals = 'totals';
  static const String keyByModel = 'byModel';
  static const String keyByProject = 'byProject';
  static const String keyRecentLogs = 'recentLogs';
  static const String keyCallCount = 'callCount';
  static const String keyCalls = 'calls';

  // ── SSE envelope keys (`data: {"type": string, "data": any}`) ─────────────
  static const String sseTypeKey = 'type';
  static const String sseDataKey = 'data';
  static const String sseToolNameKey = 'name';
  static const String sseToolArgsKey = 'args';

  // ── SSE event type names ──────────────────────────────────────────────────
  static const String sseEventToolStart = 'tool_start';
  static const String sseEventToolEnd = 'tool_end';
  static const String sseEventMessage = 'message';
  static const String sseEventError = 'error';
  static const String sseEventDone = 'done';
  static const String sseEventToken = 'token';
  static const String sseEventChunk = 'chunk';
  static const String sseEventDelta = 'delta';
  static const String sseEventModelRouted = 'model_routed';
  static const String sseEventCommandRouted = 'command_routed';
  static const String sseEventAgentProgress = 'agent_progress';
  static const String sseEventProjectChanged = 'project_changed';
  static const String sseEventTokenUsage = 'token_usage';
  static const String sseEventFallbackTriggered = 'fallback_triggered';
  static const String sseEventApprovalRequired = 'approval_required';
  static const String sseEventPlanApprovalRequired = 'plan_approval_required';
  static const String sseEventHandoffTriggered = 'handoff_triggered';
  static const String sseEventGuardrailTriggered = 'guardrail_triggered';

  // ── Known engine tool identifiers (for UI badges) ─────────────────────────
  static const String toolAutonomousPlan = 'autonomous_plan_and_orchestrate';
  static const String toolDispatchParallelTeam = 'dispatch_parallel_team';
  static const String toolRunSdlcPipeline = 'run_sdlc_pipeline';
  static const String toolLoadOrInitProject = 'load_or_init_project';
  static const String toolFetchPersonalCodingStyle =
      'fetch_personal_coding_style';
  static const String toolListWorkspaceProjects = 'list_workspace_projects';
  static const String toolListProjectFiles = 'list_project_files';
  static const String toolReadProjectFile = 'read_project_file';
  static const String toolWriteProjectFile = 'write_project_file';
  static const String toolSearchAndReplace = 'search_and_replace_in_file';
  static const String toolDeleteProjectItem = 'delete_project_item';
  static const String toolDeleteWorkspaceProject = 'delete_workspace_project';
  static const String toolRunTerminalCommand = 'run_terminal_command';
  static const String toolGrepInProject = 'grep_in_project';
  static const String toolDetectBackendStack = 'detect_project_backend_stack';
  static const String toolInspectDataSource = 'inspect_project_data_source';
  static const String toolTavilySearch = 'tavily_search';
  static const String toolTavilyExtract = 'tavily_extract';
  static const String toolReadWebpage = 'read_webpage';
  static const String toolGitCreateCheckpoint = 'git_create_checkpoint';
  static const String toolGitInspectDiff = 'git_inspect_diff';
  static const String toolGitRollbackCheckpoint = 'git_rollback_checkpoint';
  static const String toolEnqueueAgileStory = 'enqueue_agile_story';
  static const String toolFlutterMcpBridge = 'flutter_mcp_bridge';
  static const String toolFlutterDevtoolsAudit = 'flutter_devtools_audit';
  static const String toolScaffoldDomainBlueprint = 'scaffold_domain_blueprint';
  static const String toolConfigureNativePermissions =
      'configure_native_permissions';
  static const String toolMcpHubBridge = 'mcp_hub_bridge';
  static const String toolManageProjectRules = 'manage_project_rules';
  static const String toolSyncIncrementalRag = 'sync_incremental_rag';
  static const String toolRunVisualGoldenQa = 'run_visual_golden_qa';
  static const String toolPrepareStoreRelease = 'prepare_store_release';
  static const String toolLearnAndEnrichMemory = 'learn_and_enrich_memory';
  static const String toolProposeNextBestActions = 'propose_next_best_actions';
  static const String toolManageGitWorktree = 'manage_git_worktree';
}
