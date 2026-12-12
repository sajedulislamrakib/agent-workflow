# **Wafa Architect AI — Backend API Specification (Async Multi-Agent & Global Mode)**

Backend service communication contract and integration guide for the Flutter macOS client.

- **Base URL:** `http://localhost:3333`
- **Content-Type:** `application/json`
- **CORS:** Enabled (`*`)
- **Recommended HTTP Client:** `dio` (with `ResponseType.stream` for SSE)

# **1\. Health Check & Engine Capabilities**

Used by the top status bar to verify if the local Node/Express agent server is active and inspect enabled modules.

- **Endpoint:** `GET /api/health`
- **Response (200 OK):**

```json
  "status": "online",
  "engine": "Wafa Architect AI (Full SDLC Multi-Agent Pipeline)",
  "defaultRoot": "/Users/sajedulislamrakib/Developer",
  "capabilities": {
    "multiAgentParallel": true,
    "backgroundJobs": true,
    "globalFilesystem": true,
    "universalBackendInspector": true,
    "supabaseDatabase": true,
    "tavilyWebSearch": true,
    "gitSafety": true,
    "smartModelRouter": true,
    "sdlcPipeline": true,
    "portfolioProjects": true,
    "agileSprintQueue": true,
    "slashCommands": true,
    "multimodalAttachments": true,
    "usageTelemetry": true,
    "roleModelPinning": true,
    "flutterDevToolsMcp": true,
    "domainBlueprints": true,
    "nativePermissionsConfig": true,
    "dynamicMcpRegistry": true,
    "budgetFallbackGuard": true,
    "projectRulesEngine": true,
    "incrementalRagSync": true,
    "humanApprovalGate": true,
    "visualGoldenQa": true,
    "storeReleasePipeline": true,
    "voiceTranscription": true,
    "selfLearningBrain": true,
    "httpMcpTransport": true,
    "autonomousOrchestrator": true

    "runtimeGuardrails": true,
  },
  "port": 3333,
  "timestamp": "2026-12-09T08:00:00.000Z"
}
```

# **2\. Global Project Workspace Endpoints**

Replaces the old sandboxed workspaces endpoints so the macOS app can open, inspect, and edit any folder on the machine.

## **2.1 Open or Initialize Any Project Directory**

- **Endpoint:** `POST /api/project/open`
- **Request Body:**

```json
{
  "sessionId": "macos-session-1733724000",
  "projectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
  "createIfMissing": false
}
```

- **Response (200 OK):**

```json
{
  "activeProjectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
  "files": ["pubspec.yaml", "lib/main.dart"]
}
```

## **2.2 Get File Tree for Active Project**

- **Endpoint:** `GET /api/project/tree?root=<encoded_project_path>`
- **Response (200 OK):**

```json
{
  "activeProjectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
  "files": ["pubspec.yaml", "lib/main.dart"]
}
```

## **2.3 Read Single File Content**

- **Endpoint:** `GET /api/project/file?root=<encoded_project_path>&path=<encoded_relative_file_path>`
- **Response (200 OK):**

```json
{
  "content": "void main() => runApp(const MyApp());"
}
```

# **3\. Real-Time Streaming Chat (SSE)**

Sends a user prompt with active project context to the LangGraph Supervisor Agent and streams back live tool calls, parallel sub-agent progress, project path switches, and final Markdown responses.

- **Endpoint:** `POST /api/chat/stream`
- **Headers:** `Content-Type: application/json, Accept: text/event-stream`
- **Request Body:**
-
-

```json
{
  "sessionId": "macos-session-1733724000",
  "activeProjectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
  "message": "/architect Inspect the database schema and build the subscription analytics screen",
  "modelId": "openrouter-coder",
  "mentions": ["lib/main.dart", "prisma/schema.prisma"],
  "attachments": [
    {
      "name": "ui-bug.png",
      "mimeType": "image/png",
      "base64Data": "..."
    },
    {
      "name": "spec.pdf",
      "mimeType": "application/pdf",
      "textContent": "..."
    }
  ]
}
```

- **SSE Stream Events (**`data: {"type": "...", "data": ...}`):
  - **0a. `command_routed`**: `{"type": "command_routed", "data": {"command": "/architect", "specialistRole": "architect", "resolvedMentions": ["lib/main.dart"], "attachmentCount": 1}}`
  - **0\. `model_routed`**: `{"type": "model_routed", "data": {"id": "gemini-architect", "label": "Gemini 3.5 Pro (Deep Architect)", "modelName": "gemini-2.5-pro", "tier": "architect", "specialistRole": "architect", "reasoningEffort": "high"}}`
  - **1\. `tool_start`**: `{"type": "tool_start", "data": {"name": "dispatch_parallel_team", "args": {...}}}`
  - **2\. `agent_progress`**: Emitted concurrently by parallel sub-agents (`requirements`, `architect`, `researcher`, `backend`, `frontend`, `qa`, `debugger`, `docs`, and `devops`).

```json
{
  "type": "agent_progress",
  "data": {
    "role": "backend",
    "status": "[Senior Backend & Logic Engineer] running write_project_file..."
  }
}
```

- **3\. `tool_end`**: `{"type": "tool_end", "data": {"name": "dispatch_parallel_team"}}`
- **4\. `project_changed`**: Emitted when the agent loads or initializes a new directory (`/Users/.../new-app`).
- **5\. `message`**: Final Markdown-formatted assistant response string.
- **6\. `error`**: Error details string if execution fails.
- **7\. `done`**: `{"type": "done", "data": {"activeProjectPath": "..."}}`
- **8\. `token_usage`**: `{"type": "token_usage", "data": {"modelId": "gemini-architect", "modelName": "gemini-2.5-pro", "inputTokens": 2450, "outputTokens": 680, "totalTokens": 3130, "estimatedCostUsd": 0.0098}}`
- **8a. `fallback_triggered`**: `{"type": "fallback_triggered", "data": {"fromModel": "gemini-architect", "toModel": "openrouter-coder", "reason": "429 rate limit or quota guard"}}`
- **8b. `approval_required`**: `{"type": "approval_required", "data": {"approvalId": "apr-...", "actionType": "delete_item" | "risky_command", "target": "...", "reason": "Destructive filesystem or shell command requires explicit approval"}}`
- **8c. `plan_approval_required`**: `{"type": "plan_approval_required", "data": {"planId": "plan-...", "projectPath": "...", "goal": "...", "summary": "...", "waves": [{"wave": 1, "tasks": [{"id": "t1", "role": "architect", "title": "...", "dependsOn": []}]}], "estimatedCostUsd": 0.04}}`
- **8d. `handoff_triggered`**: `{"type": "handoff_triggered", "data": {"planId": "plan-...", "fromTaskId": "t1", "fromRole": "architect", "toTaskId": "t2", "toRole": "backend", "contextSummary": "..."}}`
- **8e. `guardrail_triggered`**: `{"type": "guardrail_triggered", "data": {"rule": "max_iterations" | "duplicate_tool_loop" | "protected_path" | "grounding_check", "detail": "..."}}`
- **Available Tools (for UI Badges):**
  - `autonomous_plan_and_orchestrate` (Analyzes the project & requirements, generates a dynamic multi-wave Execution Blueprint assigning exact specialist agents, dependencies, and handoff contracts, pauses for user Plan Approval unless auto-approved, and then autonomously executes the entire DAG with structured agent-to-agent handoffs and self-healing QA)
  - `dispatch_parallel_team` (Concurrent multi-agent execution)
  - `run_sdlc_pipeline` (Full end-to-end SDLC orchestration from requirements to deployment)
  - `load_or_init_project` (Open or initialize any folder)
  - `list_project_files`, `grep_in_project`, `read_project_file`, `write_project_file`, `search_and_replace_in_file`, `delete_project_item`
  - `run_terminal_command` (Shell / build verification)
  - `fetch_personal_coding_style` (Supabase RAG lookup)
  - `detect_project_backend_stack` (Auto-detects project .env & config files for Supabase, Firebase, Appwrite, Strapi, PostgreSQL/MongoDB, or Custom REST/OpenAPI backends like FastAPI, NestJS, Express, Hono)
  - `inspect_project_data_source` (Universal read-only data & schema inspector: queries Supabase tables via project-local .env, reads Strapi Content-Types/REST endpoints, probes FastAPI/NestJS/Express/Hono OpenAPI schemas & live health/GET endpoints, or inspects Firebase/Appwrite/Prisma schemas)
  - `tavily_search`, `tavily_extract` (Live internet search & docs extraction)
  - `git_create_checkpoint`, `git_inspect_diff`, `git_rollback_checkpoint` (Git Safety Checkpoint & Auto-Diff)
  - `enqueue_agile_story` (Queue user stories for sequential auto-execution)
  - `flutter_mcp_bridge` (Connects to official `dart mcp-server` / DTD to inspect live widget trees, trigger Hot Reload, read runtime errors, search pub.dev, and run targeted `flutter test`)
  - `flutter_devtools_audit` (Audits Flutter performance/jank patterns, memory disposal leaks, app bundle size via `--analyze-size`, and deep-link `assetlinks.json` / `apple-app-site-association` readiness)
  - `scaffold_domain_blueprint` (Scaffolds complete domain-specific app architectures across 8 archetypes: `fintech-payment`, `offline-first-pos`, `ai-multimodal-agent`, `realtime-maps-delivery`, `ble-iot-controller`, `social-realtime-chat`, `saas-subscription-portal`, `flame-2d-game` with packages, folder structure, Theme DNA, and native permissions)
  - `configure_native_permissions` (Automatically patches `AndroidManifest.xml`, `ios/Runner/Info.plist`, and `macos/Runner/*.entitlements` for hardware/OS capabilities like `camera`, `location`, `bluetooth`, `notifications`, `biometrics`, `microphone`, `filesystem`, and `background-sync`)
  - `mcp_hub_bridge` (Auto-selects and invokes configured MCP servers (Dart/Flutter MCP, Next.js DevTools MCP, React DevTools MCP, React Native MCP, or custom user-registered MCP servers) on-demand based on project stack and task intent, tearing down processes immediately after use to save tokens)
  - `manage_project_rules` (Reads or auto-generates `WAFA.md` / `.wafarules` project conventions & protected paths)
  - `sync_incremental_rag` (Indexes only changed/added files via `git diff` into Supabase vector memory to save embedding costs)
  - `run_visual_golden_qa` (Generates/runs responsive Flutter Golden Widget tests across mobile 390x844 and desktop 1280x800 viewports)
  - `prepare_store_release` (Bumps `pubspec.yaml` version/build number, configures launcher icons/splash & ProGuard rules, and generates release notes & store checklist)
  - `learn_and_enrich_memory` (Researches live internet documentation (`tavily_search` / `tavily_extract`), distills reusable architectural patterns/lessons/anti-patterns, and permanently saves them into Sajedul's Supabase vector knowledge base (`code_knowledge` \+ `wafa_learned_insights`) so the agent grows smarter every day without repeating mistakes or re-searching the web)
  - `propose_next_best_actions` (Analyzes the project's current state, tech stack, and user goal to proactively recommend next architectural steps, cost-saving optimizations, and reusable workflows like a senior human co-worker)

# **4\. Non-Blocking Background Multi-Agent Jobs**

Allows spawning heavy parallel team tasks in the background without blocking the chat interface.

- **Spawn Full SDLC Pipeline Job:** `POST /api/sdlc/run`
  - **Body:** `{"title": "Build Subscription Module", "activeProjectPath": "/Users/.../sanchay", "prompt": "Build full subscription tracking with SSLCommerz and analytics", "autoDeployReady": true}` \-\> runs phased pipeline (`requirements` \+ `researcher` \-\> `architect` \-\> `backend` \+ `frontend` \-\> `qa` \<-\> `debugger` self-healing loop \-\> `docs` \+ `devops`)
- **Spawn Job:** `POST /api/jobs/spawn`
  - **Body:** `{"title": "Build Analytics Module", "activeProjectPath": "/Users/.../sanchay", "tasks": [{"role": "backend", "taskDescription": "..."}, {"role": "frontend", "taskDescription": "..."}]}`
- **List All Jobs:** `GET /api/jobs`
- **Get Single Job Status & Logs:** `GET /api/jobs/:id` (tracks phased SDLC stages: `currentStage`, `stageResults`)

# **5\. Persistent Chat History (Supabase)**

Persists conversation sessions and messages across server restarts for the left-hand session drawer.

- **List All Sessions:** `GET /api/sessions` \-\> `{"sessions": [{"id": "...", "title": "...", "active_project_path": "...", "updated_at": "..."}]}`
- **Load Session Messages:** `GET /api/sessions/:id` \-\> `{"session": {...}, "messages": [{"role": "user"|"assistant", "content": "...", "tools_used": [...], "created_at": "..."}]}`
- **Delete Session:** `DELETE /api/sessions/:id` \-\> `{"ok": true}`
- **Reset Session Memory:** `POST /api/reset` \-\> `{"ok": true}`

# **6\. Smart Model Router & 3rd-Party API Endpoints**

Manages model registration, active selection overrides, and automated complexity-based model routing.

- **List Registered Models & Active Override:** `GET /api/models` \-\> Returns all built-in presets (Gemini, OpenRouter Claude Sonnet 4, DeepSeek R1, Qwen 2.5 Coder 32B, ChatGPT GPT-4o, Groq, Local Ollama), persisted custom routers from `~/.wafa-architect/models.json`, and `activeOverride`.
- **Register Custom Model Router (Zero-Restart Persistent Storage):** `POST /api/models/register`
  - **Body:** `{"id": "deepseek-r1", "label": "DeepSeek R1 via OpenRouter", "provider": "openai-compatible", "modelName": "deepseek/deepseek-r1", "baseURL": "https://openrouter.ai/api/v1", "apiKeyEnv": "OPENROUTER_API_KEY", "apiKey": "sk-or-...", "tier": "architect", "isLocalOllama": false}` \-\> Saves model metadata and `apiKey` permanently to `~/.wafa-architect/models.json` without requiring backend restarts or editing `.env`. Supports `isLocalOllama: true` (defaulting `baseURL` to `http://localhost:11434/v1`).
- **Auto-Discover Local Ollama Models:** `GET /api/models/ollama/local` \-\> Queries `http://localhost:11434/api/tags` on macOS to return all locally installed Ollama models (e.g. `llama3.2:latest`, `qwen2.5-coder:7b`, `nomic-embed-text:latest`) for one-click import into the router registry.
- **Test Live Model Connection:** `POST /api/models/:id/test` \-\> Sends a lightweight ping completion to verify that the API key, endpoint URL, and model name work properly before pinning.
- **Delete Custom Model:** `DELETE /api/models/:id` \-\> Removes a custom-registered model from `~/.wafa-architect/models.json`.
- **Select / Pin Model or Enable Auto-Routing:** `POST /api/models/select`
  - **Body:** `{"modelId": "openrouter-coder"}` (or `{"modelId": null}` to re-enable automatic complexity-based smart routing)
- **List All Specialist Role Assignments & Reasoning Efforts:**`GET /api/agents/roles` \-\> `{"roles": [{"role": "orchestrator" | "supervisor" | "requirements" | "architect" | "researcher" | "backend" | "frontend" | "qa" | "debugger" | "docs" | "devops", "title": "...", "pinnedModelId": "gemini-architect" | null, "reasoningEffort": "high" | "medium" | "low" | "auto", "effectiveModelId": "...", "effectiveModelName": "..."}]}`
- **Pin Model & Reasoning Effort for a Specific Agent Role:**`PUT /api/agents/roles/:role`
  - **Body:**`{"modelId": "openrouter-coder", "reasoningEffort": "high"}` (supports `reasoningEffort`: `"low" | "medium" | "high" | "auto"`, and `modelId: null` to keep auto smart routing while still setting reasoning effort)
- **Reset Single Role (or All Roles with :role \= all) to Default Auto Routing:**`DELETE /api/agents/roles/:role` \-\> `{"ok": true}`

# **8\. Project Portfolio & Category Organization Endpoints (Client, Company, Hobby, etc.)**

Enables organizing local projects into categories and launching chat or SDLC agents directly from portfolio project cards.

- **List Registered Projects & Categories:** `GET /api/portfolio/projects` \-\> `{"categories": ["Client", "Company", "Hobby", "Internal", "Open Source"], "projects": [{"id": "...", "name": "Sanchay", "category": "Company", "path": "/Users/sajedulislamrakib/Developer/Company/sanchay", "stack": "Flutter", "description": "Daily expense tracker", "lastOpenedAt": "..."}]}`
- **Add or Update Project in Portfolio:** `POST /api/portfolio/projects`
  - **Body:** `{"name": "Sanchay", "category": "Company", "path": "/Users/sajedulislamrakib/Developer/Company/sanchay", "stack": "Flutter", "description": "Daily expense tracker", "createDirectory": false}`
- **Delete Project from Portfolio (metadata only):** `DELETE /api/portfolio/projects/:id` \-\> `{"ok": true}`
- **Launch Agent Directly on a Portfolio Project:** `POST /api/portfolio/projects/:id/launch`
  - **Body:** `{"sessionId": "...", "mode": "chat" | "sdlc", "prompt": "..."}` \-\> sets `activeProjectPath` to the project's path, updates `lastOpenedAt`, and either initializes an active chat session or spawns a background SDLC job.

# **10\. Agile Sprint Backlog & Sequential Auto-Execution Queue**

Allows queueing new user stories/features (e.g., adding "Signup flow" while the agent is currently building "Login functionality" on the same project) so each project runs a strict sequential worker queue—finishing the current feature cleanly before automatically starting the next queued backlog item.

- **Enqueue Agile Story / Feature:**`POST /api/agile/backlog`
  - **Body:**`{"projectPath": "/Users/sajedulislamrakib/Developer/Client/acme", "title": "Signup & Email Verification", "requirements": "Build signup endpoint, Zod validation, and Flutter signup UI matching login style", "priority": "high" | "medium" | "low", "executionMode": "sdlc" | "parallel-team", "modelId": "openrouter-coder"}` \-\> returns `{"item": {...}, "queuePosition": 2, "workerActive": true}`
- **List Backlog Queue for a Project (or All Projects):**`GET /api/agile/backlog?projectPath=<optional_encoded_path>` \-\> returns `{"items": [{"id": "...", "projectPath": "...", "title": "...", "requirements": "...", "priority": "high", "status": "in_progress" | "queued" | "completed" | "failed", "executionMode": "sdlc", "createdAt": "...", "startedAt": "...", "completedAt": "...", "summary": "..."}]}`
- **Reorder or Update Priority:**`PATCH /api/agile/backlog/:id`
  - **Body:**`{"priority": "high", "title": "...", "requirements": "..."}`
- **Remove Queued Item (before it starts):**`DELETE /api/agile/backlog/:id` \-\> `{"ok": true}`
- **Pause / Resume Project Queue Worker:**`POST /api/agile/backlog/control`
  - **Body:**`{"projectPath": "...", "action": "pause" | "resume"}`

# **11\. Universal Multi-Backend & Stack Inspector (POST /api/project/backend-info)**

- **Endpoint:**`GET /api/project/backend-info?root=<encoded_project_path>`
- **Response (200 OK):**

```json
{
  "activeProjectPath": "/Users/sajedulislamrakib/Developer/Client/acme",
  "detectedBackends": [
    {
      "type": "supabase" | "firebase" | "appwrite" | "strapi" | "postgres" | "custom-api",
      "framework": "FastAPI" | "NestJS" | "Express" | "Hono" | "Supabase" | "Firebase" | "Appwrite" | "Strapi",
      "endpoint": "https://...",
      "envKeysFound": ["SUPABASE_URL", "SUPABASE_ANON_KEY"],
      "hasLiveReadAccess": true
    }
  ]
}
```

# **12\. Slash Commands, @file Context Mentions & Multimodal Attachments**

Enables fast specialist agent routing via slash commands (/analysis, /architect, /implement, /qa, /debug, /docs, /devops, /sdlc, /queue), precise file context injection with @file mentions, and multimodal attachment support.

- **List Slash Commands:**`GET /api/commands` \-\> `{"commands": [{"command": "/analysis", "role": "requirements", "label": "Requirements Analysis", "description": "..."}, {"command": "/architect", "role": "architect", ...}, {"command": "/implement", "role": "parallel-coding", ...}, {"command": "/qa", "role": "qa", ...}, {"command": "/debug", "role": "debugger", ...}, {"command": "/docs", "role": "docs", ...}, {"command": "/devops", "role": "devops", ...}, {"command": "/sdlc", "role": "full-sdlc", ...}, {"command": "/queue", "role": "agile-queue", ...}]}`
- **Upload Attachment (optional multipart/base64 staging):**`POST /api/attachments/upload`
  - **Body:**`{"projectPath": "...", "name": "mockup.png", "mimeType": "image/png", "base64Data": "..."}` \-\> returns `{"attachmentId": "...", "name": "mockup.png", "mimeType": "image/png", "previewSummary": "..."}`

# **13\. Token & Model Cost Telemetry Analytics (GET /api/analytics/usage)**

Tracks cumulative and per-turn input tokens, output tokens, total tokens, and estimated USD cost grouped by model, project, and session across chat turns and SDLC/multi-agent sub-tasks.

- **Endpoint:**`GET /api/analytics/usage?projectPath=<optional_encoded_path>&sessionId=<optional_session_id>`
- **Response (200 OK):**

```json
{
  "totals": {
    "inputTokens": 45200,
    "outputTokens": 12800,
    "totalTokens": 58000,
    "estimatedCostUsd": 0.1425,
    "callCount": 19
  },
  "byModel": [
    {
      "modelId": "gemini-architect",
      "modelName": "gemini-2.5-pro",
      "inputTokens": 30000,
      "outputTokens": 8000,
      "totalTokens": 38000,
      "estimatedCostUsd": 0.1175,
      "calls": 7
    }
  ],
  "byProject": [
    {
      "projectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
      "inputTokens": 28000,
      "outputTokens": 7500,
      "totalTokens": 35500,
      "estimatedCostUsd": 0.095
    }
  ],
  "recentLogs": [
    {
      "id": "...",
      "sessionId": "...",
      "projectPath": "...",
      "role": "supervisor",
      "modelId": "...",
      "modelName": "...",
      "inputTokens": 2450,
      "outputTokens": 680,
      "estimatedCostUsd": 0.0098,
      "createdAt": "..."
    }
  ]
}
```

- **Reset Usage Telemetry (optional):**`DELETE /api/analytics/usage` \-\> returns `{"ok": true}`

# **14\. Flutter DevTools, DTD Bridge & Official Dart MCP Server Integration (/api/flutter/\*)**

Bridges the macOS client with official Dart Tooling Daemon (DTD) endpoints and Dart MCP servers for live inspection, hot reloading, and diagnostic audits.

- **Get Flutter Toolchain & MCP Capabilities Status:** `GET /api/flutter/status?root=<optional_encoded_project_path>` \-\> `{"dartMcpAvailable": true, "fvmDetected": false, "sdkPath": "...", "activeDtdUri": "ws://127.0.0.1:...", "availableMcpTools": [...]}`
- **Connect Active Running App DTD URI (for Live Widget Tree, Hot Reload & Runtime Logs):** `POST /api/flutter/dtd/connect`
  - **Body:** `{"projectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay", "dtdUri": "ws://127.0.0.1:54321/..."}` \-\> returns `{"connected": true, "projectPath": "...", "dtdUri": "..."}`
- **Trigger Instant Hot Reload / Hot Restart via DTD:** `POST /api/flutter/hot-reload`
  - **Body:** `{"projectPath": "...", "fullRestart": false}` \-\> returns `{"ok": true, "reloaded": true}`
- **Run Flutter App Size & Deep-Link Audit:** `POST /api/flutter/audit`
  - **Body:** `{"projectPath": "...", "mode": "size" | "deeplink" | "memory-lint"}` \-\> returns audit findings.

# **15\. Flutter Domain Blueprints & Native Platform Permission Auto-Configurator (/api/blueprints/\*)**

- **List Available Domain Archetypes & Capabilities:**`GET /api/blueprints` \-\> `{"archetypes": [{"id": "fintech-payment", "label": "FinTech & Payment App", "packages": [...], "permissions": [...]}, ...], "supportedPermissions": [...]}`
- **Scaffold Domain Blueprint into Project:**`POST /api/blueprints/scaffold`
  - **Body:**`{"projectPath": "/Users/sajedulislamrakib/Developer/Client/acme-pos", "archetypeId": "offline-first-pos", "appName": "Acme POS", "primaryColorHex": "#0F766E", "includeThemeDna": true}` \-\> returns `{"ok": true, "archetype": "...", "filesCreated": [...], "permissionsConfigured": [...]}`
- **Auto-Configure Native Permissions (Android, iOS, macOS):**`POST /api/blueprints/permissions`
  - **Body:**`{"projectPath": "/Users/sajedulislamrakib/Developer/Client/acme-pos", "permissions": ["camera", "bluetooth", "location"]}` \-\> returns `{"ok": true, "patchedFiles": ["android/app/src/main/AndroidManifest.xml", "ios/Runner/Info.plist", "macos/Runner/DebugProfile.entitlements"]}`

# **16\. Dynamic MCP Server Registry & Low-Cost 24/7 Budget Guard (/api/mcp/\* & /api/budget/\*)**

- **List Configured MCP Servers, Presets & Auto-Detected Stack Matches:** `GET /api/mcp/servers?root=<optional_encoded_project_path>` \-\> returns `{"servers": [{"id": "dart-flutter", "label": "Official Dart & Flutter MCP", "transport": "stdio", "command": "dart", "args": ["mcp-server"], "activationMode": "auto-stack", "targetStacks": ["flutter"], "enabled": true, "matchedForProject": true}, {"id": "figma-remote", "label": "Figma Remote MCP", "transport": "http", "url": "https://mcp.figma.com/mcp", "headers": {"Authorization": "Bearer ..."}, "activationMode": "manual", "targetStacks": ["all"], "enabled": true, "matchedForProject": false}, {"id": "figma-desktop", "label": "Figma Desktop MCP", "transport": "http", "url": "http://127.0.0.1:3845/mcp", "activationMode": "manual", "targetStacks": ["all"], "enabled": false, "matchedForProject": false}], "presets": ["dart-flutter", "next-devtools", "react-devtools", "react-native-devtools", "figma-remote", "figma-desktop", "github-mcp", "context7-docs"], "detectedProjectStacks": ["flutter"]}`
- **Add or Update Custom MCP Server:** `POST /api/mcp/servers`
  - **Body:** `{"id": "github-mcp", "label": "GitHub Official MCP", "transport": "stdio" | "http" | "sse", "command": "npx", "args": ["-y", "@modelcontextprotocol/server-github"], "env": {"GITHUB_PERSONAL_ACCESS_TOKEN": "..."}, "url": "https://mcp.figma.com/mcp", "headers": {"Authorization": "Bearer ..."}, "activationMode": "auto-stack" | "always" | "manual", "targetStacks": ["all"], "enabled": true}` (supports both `transport: "stdio"` via command \+ args \+ env, and streamable `transport: "http" | "sse"` for remote/local endpoints with custom headers such as Figma MCP `https://mcp.figma.com/mcp` or local `http://127.0.0.1:3845/mcp`)
- **Toggle Enable/Disable MCP Server:** `PATCH /api/mcp/servers/:id`
  - **Body:** `{"enabled": false, "activationMode": "manual"}`
- **Test Live Connection to Configured MCP Server:** `POST /api/mcp/servers/:id/test` \-\> live-tests any MCP server connection (stdio, http, or sse) and returns `{"ok": true, "serverId": "...", "transport": "stdio" | "http" | "sse", "toolsCount": 12, "tools": [...]}`
- **Remove Custom MCP Server:** `DELETE /api/mcp/servers/:id` \-\> returns `{"ok": true}`
- **Get or Update 24/7 Low-Cost Budget Guard & Fallback Chain:** `GET /api/budget` and `PUT /api/budget`
  - **Body:** `{"dailyBudgetUsd": 1.5, "monthlyBudgetUsd": 25.0, "slidingWindowMessages": 14, "autoDowngradeOnBudget": true, "fallbackOrder": ["gemini-fast", "groq-fast", "openrouter-coder", "local-ollama"]}`

# **17\. Project Rules (WAFA.md), Incremental RAG Sync, Approval Gate, Visual QA, Store Release & Voice APIs**

Endpoints for enforcing project conventions, cost-effective incremental vector indexing, destructive action safeguards, automated visual regression, store release readiness, and voice prompt transcription.

- **Get Project Rules (WAFA.md):**`GET /api/project/rules?root=<encoded_path>` \-\> returns `{"exists": true, "filePath": ".../WAFA.md", "content": "..."}`
- **Auto-Generate WAFA.md Rules from Codebase Scan:**`POST /api/project/rules/generate`
  - **Body:**`{"projectPath": "..."}`
- **Save or Update WAFA.md Rules:**`PUT /api/project/rules`
  - **Body:**`{"projectPath": "...", "content": "..."}`
- **Trigger Incremental Git-Diff RAG Sync:**`POST /api/rag/sync`
  - **Body:**`{"projectPath": "...", "stack": "flutter" | "nextjs" | "react" | "react-native", "fullReindex": false}` (indexes only git-modified and untracked files into vector storage)
- **List Pending Human Approval Gates:**`GET /api/approvals/pending`
- **Resolve Pending Approval (Approve or Reject):**`POST /api/approvals/:id/resolve`
  - **Body:**`{"approved": true | false}`
- **Run Responsive Visual Golden QA Tests:**`POST /api/flutter/golden-qa`
  - **Body:**`{"projectPath": "...", "updateGoldens": false}`
- **Prepare One-Click App Store / Play Store Release:**`POST /api/flutter/release/prepare`
  - **Body:**`{"projectPath": "...", "bumpType": "patch" | "minor" | "major", "appName": "..."}`
- **Transcribe Voice Prompt to Architect Instructions:**`POST /api/voice/transcribe`
  - **Body:**`{"audioBase64": "...", "mimeType": "audio/m4a", "languageHint": "bn"}` \-\> returns `{"text": "..."}`
- **Runtime Guardrails & Anti-Hallucination Sandbox (`src/config/guardrails.ts`):** Enforces strict execution limits and safety constraints across supervisor and sub-agents. Caps iteration steps (`maxIterations: 15` for supervisor, `10` for specialist sub-agents), trips an infinite loop circuit breaker on consecutive duplicate tool calls (identical `toolName + args`), prevents path traversal outside the project root, and blocks destructive write attempts targeting sensitive files (`.env*`, `.git/*`, keystores, and certificate credentials).

# **18\. Autonomous Self-Learning Knowledge Engine & Proactive Co-Worker APIs**

Provides autonomous web research, permanent Supabase vector knowledge enrichment, and proactive architectural advisory for active projects.

- **Trigger Autonomous Research & Self-Enrichment:** `POST /api/brain/learn`
  - **Body:** `{"topic": "Flutter Riverpod 3.0 AsyncNotifier best practices", "stack": "flutter", "projectPath": "..."}` \-\> researches live web, synthesizes structured engineering knowledge, and embeds it into Supabase `code_knowledge` so future tasks use internal memory at zero extra search cost.
- **List Learned Knowledge & Reusable Workflows:** `GET /api/brain/insights?stack=flutter` \-\> returns `{"insights": [{"id": "...", "topic": "...", "stack": "flutter", "summary": "...", "sourceUrls": [...], "createdAt": "..."}]}`
- **Proactive Co-Worker Recommendations for Active Project:** `GET /api/brain/recommend?root=<encoded_project_path>` \-\> inspects project files, rules, and learned memory to return actionable next-step recommendations, cost optimizations, and suggested slash commands.

# **19\. Autonomous Master Orchestrator & Plan-Approval DAG Workflows (/api/orchestrator/\*)**

Enables multi-wave architectural planning, dependency graphing, agent-to-agent handoffs, and user approval checkpoints before autonomous DAG pipeline execution.

- **Generate Autonomous Execution Plan (without starting execution until approved):** `POST /api/orchestrator/plan`
  - **Body:** `{"projectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay", "goal": "Build complete subscription analytics + SSLCommerz webhook module", "autoApprove": false}` \-\> returns `{"plan": {"planId": "...", "status": "awaiting_approval" | "running", "projectPath": "...", "goal": "...", "analysis": "...", "architectureBlueprint": "...", "waves": [{"wave": 1, "parallel": true, "tasks": [{"id": "t1", "role": "architect", "title": "...", "instructions": "...", "dependsOn": [], "handoffContract": "..."}]}]}}`
- **List All Orchestration Plans (Pending, Running, Completed):** `GET /api/orchestrator/plans?projectPath=<optional_encoded_path>`
- **Get Single Plan Status, Wave Progress & Agent Handoff Logs:** `GET /api/orchestrator/plans/:id`
- **Approve, Edit, or Reject an Execution Plan:** `POST /api/orchestrator/plans/:id/approve`
  - **Body:** `{"approved": true, "editedWaves": [...]}` \-\> starts autonomous wave-by-wave execution with automatic context forwarding between agents.

# **20\. Flutter macOS Implementation Notes**

- **1\. Dio Timeouts:** Set `receiveTimeout` to at least 5 minutes for multi-agent builds.
- **2\. macOS Entitlements:** Enable `com.apple.security.network.client` and `com.apple.security.files.user-selected.read-write` in `DebugProfile.entitlements` and `Release.entitlements`. If auto-spawning the Node server via `Process.start()`, set `com.apple.security.app-sandbox` to `false`.

# **Real-Time Token Streaming, Instant Direct Mode & Local-First Ollama Updates**

Backend updates covering real-time SSE token streaming, low-latency direct chat routing, Gemini-compatible schema guards, and local-first Ollama (`qwen2.5-coder:7b`) defaults (`http://localhost:3333`).

## **1\. Incremental Token-by-Token SSE Events (POST /api/chat/stream)**

- **New SSE Frame Types (`token`, `chunk`, `delta`):** On the direct streaming path, the server now streams incremental text deltas in real time using `resolvedFast.model.stream(...)` before emitting the terminal `message` and `done` events:

```json
{ "type": "token", "data": "Here is " }
```

- **Terminal Deduplication Contract:** The final `message` event still carries the complete consolidated Markdown string for clients that do not accumulate `token` frames; streaming clients should only fall back to `message` if no `token` frames were received.
- **Unbuffered SSE Headers:** `POST /api/chat/stream` sets `Cache-Control: no-cache, no-transform` and `X-Accel-Buffering: no` with immediate `flushHeaders()` so tokens reach the macOS client with minimal latency.

## **2\. Instant Direct Mode (fastMode & Automatic Q\&A Routing)**

- **Request Payload Additions (`POST /api/chat/stream`):**

```json
{
  "sessionId": "macos-session-1733724000",
  "activeProjectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
  "message": "Explain Riverpod AsyncNotifier briefly",
  "fastMode": true
}
```

- **Automatic Direct Routing (`shouldUseDirectStreamingChat`):** Prompts sent with `"fastMode": true`, `/fast` or `/ask` prefixes, or general coding/conceptual queries without explicit workspace file, git, or orchestration action triggers bypass heavy multi-tool schema binding (`36+` tools) and run on the low-overhead direct streaming path.
- **model_routed Payload Flag:** Includes `"instantMode": true` when served via the instant direct path:

```json
{
  "type": "model_routed",
  "data": {
    "id": "local-ollama",
    "label": "Local Ollama (qwen2.5-coder:7b)",
    "modelName": "qwen2.5-coder:7b",
    "tier": "coding",
    "specialistRole": "supervisor",
    "reasoningEffort": "low",
    "instantMode": true
  }
}
```

## **3\. Local-First Ollama (qwen2.5-coder:7b), Updated Gemini Presets & Schema Guard**

- **Local-First Default Routing (`src/config/model-router.ts`):**
  - `local-ollama` (`modelName: process.env.OLLAMA_CODER_MODEL || "qwen2.5-coder:7b"`, `baseURL: "http://localhost:11434/v1"`) is enabled by default (`ENABLE_OLLAMA !== "false"`) and configured as the default `activeOverride` and default `pinnedModelId` across all 11 specialist roles (`orchestrator`, `supervisor`, `requirements`, `architect`, `researcher`, `backend`, `frontend`, `qa`, `debugger`, `docs`, `devops`).
  - Environment overrides: `ENABLE_OLLAMA=false` disables local Ollama; `OLLAMA_CODER_MODEL` selects the active local model tag.
- **Updated Google Gemini Model Presets:** Built-in presets (`gemini-fast`, `gemini-coding`, `gemini-architect`) now default to `gemini-3.8-flash` (overridable via `GEMINI_MODEL`, `GEMINI_FAST_MODEL`, `GEMINI_CODING_MODEL`, or `GEMINI_ARCHITECT_MODEL`).
- **Gemini-Compatible MCP Hub & Runtime Schema Guard:**
  - `mcp_hub_bridge` and `POST /api/mcp/servers` accept JSON string parameters (`argsJson`, `envJson`, `headersJson`, `targetStacksJson`) alongside native arrays/records to avoid OpenAPI/Protobuf `z.record` schema rejections.
  - `bindToolsSafely` dynamically strips any incompatible `function_declarations[idx]` tool schema on `400` Bad Request errors so chat execution never aborts.

# **Git Worktree Parallel Feature Isolation APIs (/api/worktrees)**

Enables simultaneous multi-feature development in isolated Git worktree directories and feature branches (`../.<repo>-worktrees/<slug>`) so parallel agents or background SDLC jobs can run concurrently without file or branch conflicts.

## **1\. Endpoints**

- **List Active Worktrees for a Repository:** `GET /api/worktrees?root=<encoded_project_path>`
  - **Response (200 OK):**

```json
{
  "worktrees": [
    {
      "worktreePath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
      "branch": "main",
      "head": "de5e80c...",
      "isMain": true
    },
    {
      "worktreePath": "/Users/sajedulislamrakib/Developer/Company/.sanchay-worktrees/sslcommerz-webhook",
      "branch": "feat/sslcommerz-webhook",
      "head": "91a4c12...",
      "isMain": false
    }
  ]
}
```

- **Create Isolated Feature Worktree:** `POST /api/worktrees`
  - **Request Body:**

```json
{
  "projectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
  "featureName": "sslcommerz-webhook",
  "baseBranch": "main"
}
```

- **Response (200 OK):**

```json
{
  "ok": true,
  "worktreePath": "/Users/sajedulislamrakib/Developer/Company/.sanchay-worktrees/sslcommerz-webhook",
  "branchName": "feat/sslcommerz-webhook",
  "baseBranch": "main"
}
```

- **Merge Feature Worktree & Cleanup:** `POST /api/worktrees/merge`
  - **Request Body:**

```json
{
  "projectPath": "/Users/sajedulislamrakib/Developer/Company/sanchay",
  "worktreePath": "/Users/sajedulislamrakib/Developer/Company/.sanchay-worktrees/sslcommerz-webhook",
  "branchName": "feat/sslcommerz-webhook",
  "targetBranch": "main",
  "deleteBranchAfterMerge": true
}
```

- **Response (200 OK):**

```json
{
  "ok": true,
  "mergedInto": "main",
  "removedWorktree": "/Users/sajedulislamrakib/Developer/Company/.sanchay-worktrees/sslcommerz-webhook"
}
```

- **Remove / Discard Worktree:** `DELETE /api/worktrees`
  - **Request Body:** `{"projectPath": "...", "worktreePath": "..."}` \-\> returns `{"ok": true, "removedWorktree": "..."}`

## **2\. Agent Tool (`manage_git_worktree`)**

- Registered in `coreStatelessAgentTools` so the Supervisor and Master Orchestrator can create isolated worktrees (`action: "create"`), list active worktrees (`"list"`), merge completed feature branches (`"merge_and_cleanup"`), or discard worktrees (`"remove"`), and launch parallel SDLC/team runs targeting each worktree's `worktreePath`.
