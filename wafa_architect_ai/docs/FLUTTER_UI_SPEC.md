Wafa Architect AI — Flutter macOS Client Specification
Implementation roadmap and interface design guidelines for bringing the Flutter desktop client up to parity with the Node/TypeScript orchestration engine (http://localhost:3333).
System Architecture & Client Layout Overview
The desktop interface operates as a persistent three-pane workspace optimized for high-throughput development workflows:

Left Navigation Pane (Width: 260dp): Session management, historical threads, active background worker indicators, and backend engine status.
Central Interaction Canvas (Flex Fill): Top application bar with directory controls, dynamic agent execution timeline, responsive message feed, and multi-line streaming code composer.
Right Context Inspector (Width: 320dp collapsible): Hierarchical file browser with real-time directory updates, inline syntax-highlighted code preview, and live token usage metrics.

Workspace Zone
Primary Component
Associated Endpoints & Events
Target Responsiveness
Top App Bar
ProjectHeaderBar
POST /api/project/open, GET /api/health
Instant path pill update, sub-50ms copy feedback
Left Sidebar
SessionDrawer
GET /api/sessions, DELETE /api/sessions/:id
Virtualized list rendering, swipe/hover actions
Center Stream
MessageTimeline
POST /api/chat/stream, SSE agent_progress
60 FPS scrolling during active streaming tokens
Bottom Drawer
BackgroundJobSheet
GET /api/jobs, GET /api/jobs/:id
Poll every 3000ms when jobs > 0; collapsible modal
Right Sidebar
ProjectFileTree
GET /api/project/tree, GET /api/project/file
Lazy-loaded directory traversal, cache invalidation

1. Global Project Workspace & Native macOS Integration
   The application requires direct access to arbitrary directories across the local filesystem, decoupling from isolated static sandbox locations.
   Entitlements & Security Configuration
   Add the user-selected read/write entitlement to both macos/Runner/DebugProfile.entitlements and macos/Runner/Release.entitlements:l
   com.apple.security.files.user-selected.read-write

When local CLI auto-spawning is enabled, disable sandboxing to allow subprocess orchestration:

```xml
<key>com.apple.security.app-sandbox</key>
<false/>
Top App Bar UI Components
Open Project Trigger: Provide a native directory picker using file_selector.getDirectoryPath(). On selection, emit POST /api/project/open with payload {"path": selectedPath}.
Breadcrumb Path Pill: Render an interactive chip displaying truncated paths (e.g., ~/Developer/.../sanchay).
Backend Stack Chip: Render a detected backend stack chip adjacent to the breadcrumb path pill, querying GET /api/project/backend-info?root=<url_encoded_path> upon project load to display detected backends (e.g., Supabase, Firebase, Appwrite, Strapi, PostgreSQL/Prisma, FastAPI, NestJS, Express, Hono).
Quick Copy Button: Hovering displays a clipboard icon; clicking copies the raw absolute POSIX path to the system pasteboard with a micro-toast confirmation.
API Migration Specification
Tree Discovery: Deprecate GET /api/workspaces. Implement GET /api/project/tree?root=<url_encoded_path> to feed the hierarchical file explorer.
File Reading: Deprecate GET /api/workspaces/:project/file. Implement GET /api/project/file?root=<url_encoded_root>&path=<url_encoded_relative_path>.
Chat Request Context: Append "activeProjectPath": activeProjectPath to the root JSON payload sent to POST /api/chat/stream.
Dynamic Re-anchoring: Register a global SSE listener for the project_changed event payload. If an agent executes load_or_init_project, update local application state activeProjectPath and trigger a tree re-fetch.
2. Async Multi-Agent Execution & Visual Tool Badging
Parallel agent execution requires real-time UI representation of simultaneous sub-tasks, replacing synchronous single-spinner paradigms.
Multi-Agent Lane Architecture
The backend streams concurrent agent progress via the agent_progress SSE event payload:

{
  "role": "backend",
  "status": "Generating schema migration for auth.users..."
}

Represent this in the client message bubble using a dedicated concurrent execution container containing dynamic sub-lanes:

Lane Identifier & Phase Grouping: Label each lane across all 9 specialist roles (requirements, architect, researcher, backend, frontend, qa, debugger, docs, and devops) grouped under 5 execution phases: Discovery, Design, Implementation, Verification & Self-Healing, and Delivery.
Progress Indicators: Display an active pulsating pulse dot alongside the current active step text.
Terminal State: Switch to a solid green checkmark upon agent step completion, collapsing the lane to its summary state.
Model Routing Badging: Listen for the model_routed SSE event payload to display a compact pill badge in the top bar or message header indicating the auto-routed model and tier (e.g., Gemini 3.5 Pro • Architect or OpenRouter • Claude Sonnet 4).
Tool Execution Badging Reference
Map incoming tool_start and tool_end SSE events directly to discrete, contextual visual badges:


run_sdlc_pipeline
Full SDLC Pipeline
Icons.account_tree_outlined
5-stage progress indicator with phase stepper


Tool Identifier
UI Label Display
Visual Icon
Status Feedback
dispatch_parallel_team
Multi-Agent Team
Icons.group_work_outlined
Expanding concurrent role container
load_or_init_project
Project Loader
Icons.folder_special_outlined
Breadcrumb highlight & path update
grep_in_project
Global Code Search
Icons.manage_search_outlined
Target string and hit counter
search_and_replace_in_file
Surgical Patch
Icons.find_replace_outlined
File target badge with diff line count
run_terminal_command
Terminal Shell
Icons.terminal_outlined
Monospace command chip + exit code
detect_project_backend_stack
Backend Stack Detector
Icons.dns_outlined
Detected stack chips: Supabase / Firebase / Appwrite / Strapi / FastAPI / NestJS / Express
inspect_project_data_source
Data & Schema Inspector
Icons.storage_outlined
Live schema/table/endpoint query badge
tavily_search
Internet Research
Icons.travel_explore_outlined
Search query text with source counter
tavily_extract
Deep Web Extract
Icons.auto_stories_outlined
Destination URL chip
fetch_personal_coding_style
Style Guide RAG
Icons.psychology_outlined
Pattern rule alignment badge

git_create_checkpoint
Git Checkpoint
Icons.bookmark_added_outlined
Commit hash pill + branch indicator
git_inspect_diff
Git Diff
Icons.difference_outlined
File patch summary + "Rollback Changes" action
git_rollback_checkpoint
Git Rollback
Icons.restore_outlined
Reverted commit tag + safety warning


enqueue_agile_story
Agile Story Queue
Icons.playlist_add_check_outlined
Queued story chip + sequential execution status


flutter_mcp_bridge
Dart MCP / DTD Bridge
Icons.flutter_dash
Live Widget Tree / Hot Reload / Runtime Errors badge
flutter_devtools_audit
Flutter DevTools Audit
Icons.speed_outlined
Performance / Memory Leak / App Size / Deep-Link audit summary


scaffold_domain_blueprint
Domain Blueprint Scaffolder
Icons.auto_awesome_mosaic_outlined
Archetype folder tree, Theme DNA & packages badge
configure_native_permissions
Native Permissions Configurator
Icons.verified_user_outlined
AndroidManifest / Info.plist / macOS entitlements patch summary


mcp_hub_bridge
Dynamic MCP Hub
Icons.hub_outlined
Auto-selected stack MCP server & tool result badge


manage_project_rules
Project Rules Engine
Icons.rule_folder_outlined
WAFA.md loaded/generated badge
sync_incremental_rag
Incremental RAG Sync
Icons.sync_outlined
Changed files indexed badge
run_visual_golden_qa
Visual Golden QA
Icons.screenshot_monitor_outlined
Mobile 390x844 & Desktop 1280x800 golden test status
prepare_store_release
Store Release Pipeline
Icons.rocket_launch_outlined
Version bump & store bundle checklist badge


autonomous_plan_and_orchestrate
Autonomous Master Orchestrator
Icons.hub_rounded
Dynamic Wave DAG Blueprint + Plan Approval + Agent Handoff progress




When git_inspect_diff is rendered in an assistant response bubble, display an inline "Rollback Changes" button enabling one-click invocation of git_rollback_checkpoint with modal confirmation.
Listen for the fallback_triggered SSE event payload to display a subtle alert toast or status pill in the message feed or header when the orchestration engine automatically fails over between model tiers due to a 429 rate limit or daily budget threshold breach.
Handle the approval_required SSE event payload by rendering an interactive Approve / Reject safety confirmation card directly in the message stream whenever the agent attempts a destructive delete or risky shell command execution.
Handle the plan_approval_required SSE event by rendering an interactive Execution Plan Blueprint Card in the chat stream showing project analysis, proposed Waves (Wave 1, Wave 2...), assigned specialist agents, dependencies, and Approve & Run Plan / Reject Plan buttons (POST /api/orchestrator/plans/:id/approve).
Listen for the handoff_triggered SSE event to render a live agent-to-agent handoff connector chip (e.g., Architect -> Backend Engineer • Handoff Contract Passed) inside the execution timeline.
Listen for the guardrail_triggered SSE event (rule: max_iterations | duplicate_tool_loop | protected_path | grounding_check) to render a subtle safety warning chip/banner in the message timeline explaining why the agent halted a loop or blocked a protected path modification.
3. Persistent Supabase Chat History Management
The client must maintain persistent synchronization with backend-stored chat sessions, facilitating context retrieval across client restarts.
Session Navigation Drawer
Lifecycle Fetch: Issue GET /api/sessions within the primary layout's initState().
Temporal Grouping: Structure sessions under relative temporal headers: Today, Yesterday, Previous 7 Days, and Older.
Session List Tile UI:
Title: Bold single-line truncated string (session.title).
Directory Tag: Monospace micro-badge showing the base directory name (basename(session.active_project_path)).
Timestamp: Subdued relative timestamp (updated_at).
Destructive Action: Secondary hover-revealed trash icon initiating DELETE /api/sessions/:id.
State Hydration Workflow
User clicks a session card in the navigation drawer.
Dispatch GET /api/sessions/:id to retrieve complete thread payloads.
Replace the active state message collection with the returned array of user and assistant nodes.
Parse and re-hydrate nested tools_used arrays into their respective static tool execution badges.
Extract session.active_project_path, update global state, and trigger GET /api/project/tree.
4. Non-Blocking Background Job Subsystem
Long-running execution tasks (e.g., recursive builds, integration suites) run detached from the primary chat completion loop.
Job Monitoring Workflow
Polling Cycle: Maintain a dynamic polling timer querying GET /api/jobs. When active job count exceeds zero, poll every 3000ms; drop to idle state when zero.
Status Pill: If running jobs exist, show a top-bar indicator: ● 2 Jobs Running.
Inspection Sheet (Modal / Popover):
Displays all active and historical jobs with state indicators: queued, running, completed, failed.
Clicking a job card issues GET /api/jobs/:id, opening an interactive log drawer.
Log console renders raw streaming terminal output using monospace styling with auto-scroll lock.
Full SDLC Pipeline Integration: Provide a "Launch Full SDLC Pipeline" action button in the composer/header that triggers POST /api/sdlc/run and embeds a 5-stage interactive stepper (Requirements → Architecture → Coding → QA/Debug Loop → Docs & Deploy) inside the job inspection sheet.
5. Local Runtime Auto-Spawn & Health Probing
Eliminate developer dependency on running secondary terminal tabs by letting the Flutter shell supervise the Node.js server lifecycle.
Subprocess Lifecycle Controller
Launch Probe: During early application bootstrap (initState), perform a heartbeat request: GET /api/health with a 1500ms connection timeout.
Process Spawning: If the probe fails, invoke Process.start():
Executable: /bin/zsh
Arguments: ["-l", "-c", "npx tsx src/server.ts"]
Working Directory: ~/Developer/Company/wafa-architect-ai
Environment Injection: Pass through active environment variables, ensuring /opt/homebrew/bin, /usr/local/bin, and $NVM_DIR paths are resolved.
Process Teardown: Register window lifecycle observers. In dispose() and on OS termination signals, send SIGTERM (and escalate to SIGKILL if unresponsive after 2000ms) to ensure no orphaned processes linger.
Capability Matrix Display
Parse the capabilities object returned from GET /api/health and display real-time status dots within the header:

{
  "status": "ok",
  "capabilities": {
    "multiAgentParallel": true,
    "globalFilesystem": true,
    "supabaseDatabase": true,
    "tavilyWebSearch": true
  }
}

Render each capability with an active green status indicator and descriptive hover card:

multiAgentParallel: Parallel Team Coordination Engine
globalFilesystem: Native POSIX Directory System Access
supabaseDatabase: Remote Database Schema & Vector Client
tavilyWebSearch: Autonomous Research Engine
6. Code Inspector & Network Ergonomics
Code Presentation Engine: Integrate flutter_highlight (or equivalent tree-sitter based renderer) inside the file inspection canvas and streaming code blocks. Use a subdued dark theme with distinct token coloring.
Line Indexing: Include a non-selectable vertical line counter aligned to the editor gutter.
Quick Copy Action: Position a floating action button in the upper-right corner of code blocks to copy code directly to the clipboard.
HTTP Client Timeout Strategy: Because multi-agent loops and terminal compilation steps take substantial time, update the underlying Dio network configuration:
connectTimeout: Duration(seconds: 15)
receiveTimeout: Duration(minutes: 5)
sendTimeout: Duration(seconds: 30)
7. Smart Model Router & 3rd-Party API Settings Modal
Empower developers to switch dynamically between autonomous intelligent model routing and explicit model pinning across proprietary or self-hosted model providers.
Top-Bar Model Selector Dropdown
Catalog Fetch: Query GET /api/models during client startup to populate the active model selection list.
Auto vs. Pinned Mode: Provide an option for "Auto Smart Routing" sending POST /api/models/select with {"modelId": null}, or permit pinning a specific model by sending {"modelId": "<selected_id>"}.
3rd-Party Provider Registration Modal
Include a dedicated + Add Router / API button opening a modal sheet to register custom endpoints via POST /api/models/register with the following schema fields:

id & label: Unique identifier slug and user-facing display label.
provider: Provider type selector (openai-compatible or google).
modelName: Target model identifier passed to the completion API.
baseURL: Target base endpoint URL (e.g., https://openrouter.ai/api/v1 or https://api.groq.com/openai/v1).
apiKeyEnv / apiKey: Environment variable key name or direct authorization bearer token.
tier: Routing tier classification (fast, coding, or architect).
Per-Agent Role Model & Reasoning Effort Settings Matrix
Settings Tab / Modal: Add an "Agent Roles & Reasoning" tab inside the Model & API Settings modal populated by GET /api/agents/roles.
Role Assignment Matrix Rows: Render a row for each of the 10 agent roles (supervisor, requirements, architect, researcher, backend, frontend, qa, debugger, docs, devops) containing:
Model Dropdown: Lists Auto (Smart Routing) plus all registered models from GET /api/models (e.g., gemini-architect, openrouter-coder, groq-fast, local-ollama).
Reasoning Effort Segmented Selector: 4-option pill selector (Auto, Low, Medium, High) controlling thinking budget / reasoning effort per specialist role.
Auto-Save Action: Changing either dropdown or reasoning pill immediately calls PUT /api/agents/roles/:role with {"modelId": selectedModelId, "reasoningEffort": selectedEffort} and displays a subtle saved confirmation.
Reset All Button: Header button calling DELETE /api/agents/roles/all to restore default auto-routing across all agents.
8. Project Portfolio & Category Hub (Client, Company, Hobby, etc.)
Provide a dedicated visual project hub and multi-workspace organizer enabling rapid switching, categorical indexing, and automated launch of agents across diverse client, company, and hobby repositories.
Navigation & Hub View
Navigation Rail Integration: Add a "Projects / Portfolio" tab or view switcher in the primary left navigation rail alongside "Chat Sessions".
Category Filter Chips: Render category filter chips or tabs horizontally across the top: All, Company, Client, Hobby, Internal, along with a + Add Category trigger for custom tags.
Project Cards Grid
Catalog Fetch: Retrieve registered projects via GET /api/portfolio/projects.
Card Display Elements: Display Project Name, Category badge (e.g., Company, Client, Hobby), Tech Stack chip (e.g., Flutter, Next.js, Node.js), truncated POSIX path with quick-copy, and last opened timestamp.
Card Primary Actions:
Open & Run Agent: Invoke POST /api/portfolio/projects/:id/launch (or POST /api/project/open), update global state activeProjectPath, refresh the right-hand file tree, and open the chat composer focused on that project.
Run Full SDLC: Open a quick prompt dialog to trigger POST /api/sdlc/run directly targeting that project directory.
Remove from Hub: Call DELETE /api/portfolio/projects/:id to deregister the project from the organizer without deleting files on disk.
"+ Add Project" Modal Dialog
Provide an add-project modal sheet submitting to POST /api/portfolio/projects with the following fields:
Project Name & Description: Text inputs for project title and short descriptive summary.
Category: Dropdown offering Company, Client, Hobby, Internal, or custom entry.
Folder Path Picker: Directory picker using file_selector.getDirectoryPath().
Create Directory Toggle: Optional toggle sending {"createDirectory": true} if the folder does not exist yet.
Tech Stack: Tag or chip selector (e.g., Flutter, Next.js, Node.js).
9. Agile Sprint Backlog & Sequential Feature Queue Panel
While the agent is actively coding Feature A (e.g., Login functionality) in a project, the user can analyze and queue Feature B (e.g., Signup flow) without interrupting or causing file conflicts. The backend worker automatically picks up Feature B immediately after Feature A finishes.
Sprint Queue UI Components
"Queue Next Feature" Drawer / Tab: Accessible from the top bar (Sprint Queue badge showing active + queued count, e.g., 1 Active • 2 Queued) or right inspector tab.
Quick Enqueue Form: Title, analyzed requirements/acceptance criteria, priority selector (High, Medium, Low), and execution mode (Full SDLC vs Fast Team) submitting to POST /api/agile/backlog.
Live Kanban / Sequential Queue List: Displays In Progress item at top with live stage indicator, followed by Queued items (with priority badge, reorder/delete actions via PATCH/DELETE /api/agile/backlog/:id), and Completed items with expandable output summaries.
Pause / Resume Queue Toggle: Button calling POST /api/agile/backlog/control (pause / resume) so the user can hold the next queued feature for review before it auto-starts.
10. Composer Slash Commands (/), @file Mentions & Multimodal Attachments
Streamline developer intent input and contextual asset ingestion directly within the central multi-line composer through interactive auto-complete overlays, inline mention chips, and multi-format drag-and-drop attachments.
Slash Command Autocomplete Popup (/)
Palette Trigger & Catalog Fetch: Typing / at the beginning of the composer opens a floating autocomplete command palette querying available commands from GET /api/commands (e.g., /analysis, /architect, /implement, /qa, /debug, /docs, /devops, /sdlc, /queue).
Pill Insertion & Mode Routing: Selecting an option inserts a styled command pill at the head of the composer and flags the submission to route directly into the selected specialist workflow.
Command Routed Badge: Listen for the command_routed SSE event to display an active mode badge (e.g., /architect • Principal Software Architect) in the assistant response message header.
@file Mention Autocomplete (@)
Fuzzy File Filtering: Typing @ anywhere in the input query performs fuzzy real-time search across the active project's cached directory tree retrieved via GET /api/project/tree.
Inline Mention Chip & Payload Context: Selecting a file converts the mention into an interactive inline @filename chip and passes the resolved relative file path within the mentions[] array to POST /api/chat/stream.
Multimodal Attachments (Images, Screenshots, PDFs, Logs)
Input Ingestion Channels: Support drag-and-drop file drops over the composer pane, clipboard screenshot pasting (Cmd+V), and native system file browsing via a paperclip button powered by file_selector.
Attachment Chips & Payload Structure: Render removable thumbnail/file chips above the text input bar and serialize them into the attachments[] array (containing name, mimeType, base64Data, and textContent) transmitted to POST /api/chat/stream.
11. Token & Model Cost Telemetry Drawer / Pill (GET /api/analytics/usage)
Live Turn Token Pill (Chat Stream & Top Bar): Listen for the token_usage SSE event during POST /api/chat/stream to display a subtle micro-pill under each assistant message (e.g., 3.1k tokens • $0.0098 • gemini-2.5-pro) and update the cumulative session/project counter in the top bar or right inspector footer.
Analytics Breakdown Modal / Inspector Tab: Clicking the token counter pill opens a clean breakdown dialog fed by GET /api/analytics/usage?projectPath=<active_path> displaying:
Total Input Tokens, Output Tokens, and Estimated USD Cost.
Per-Model usage table (gemini-2.5-pro, gemini-2.5-flash, openrouter, groq, ollama).
Per-Project cost comparison across Company, Client, and Hobby projects.
12. Flutter DevTools, DTD Bridge & Live Inspector Toolbar (/api/flutter/*)
Live DTD Connection Pill (Top Bar / Right Inspector): When a Flutter project is active (pubspec.yaml present), display a compact Flutter DevTools pill (DTD Disconnected / DTD Connected • Hot Reload ⚡) calling GET /api/flutter/status?root=<active_path>. Clicking opens a popover to paste the running app's ws://127.0.0.1:... DTD URI (POST /api/flutter/dtd/connect).
One-Click Hot Reload & Deep Audit Triggers:
Lightning bolt button triggering POST /api/flutter/hot-reload ({"projectPath": ..., "fullRestart": false}).
Audit menu running POST /api/flutter/audit (mode: "memory-lint" | "deeplink" | "size") so developers can inspect memory disposal leaks, app bundle size (--analyze-size), and go_router deep-link readiness directly in the UI.
13. Domain Blueprint Wizard & Native Permissions Inspector (/api/blueprints/*)
New App Archetype Selector (in "+ Add Project" Modal & Top Bar): Query GET /api/blueprints to display selectable domain cards (FinTech & Payment, Offline-First POS, AI Multimodal Agent, Realtime Maps & Delivery, BLE / IoT Controller, Social & Realtime Chat, SaaS Subscription Portal, Flame 2D Game) with a primary brand color picker and one-click scaffold action calling POST /api/blueprints/scaffold.
Native Permissions Quick-Toggle Drawer: Allow toggling hardware capabilities (Camera, Location, Bluetooth, Push Notifications, Biometrics, Microphone, File Access, Background Sync) and clicking "Apply to Android, iOS & macOS" (POST /api/blueprints/permissions).
14. Dynamic MCP Server Hub & 24/7 Low-Cost Budget Guard Settings (/api/mcp/* & /api/budget/*)
MCP Servers Settings Tab (inside Model & API Settings Modal):
Fetches GET /api/mcp/servers?root=<active_path> displaying built-in presets (Official Dart & Flutter MCP, Next.js DevTools MCP, React DevTools MCP, React Native DevTools MCP) plus user-added custom MCP servers.
Each server card shows: Label, Transport Type badge (stdio (Local CLI) vs. Streamable HTTP / SSE (Remote/Figma)), Command/Args or Remote URL preview (e.g., https://mcp.figma.com/mcp or http://127.0.0.1:3845/mcp), Target Stacks chips (flutter, nextjs, react, react-native, all), Activation Mode selector (Auto-Stack, Always, Manual), Enable/Disable switch (PATCH /api/mcp/servers/:id), "Test Connection" button (POST /api/mcp/servers/:id/test with latency/status indicator), and Delete button (DELETE /api/mcp/servers/:id).
+ Add MCP Server Form: Provides inputs for id, label, transport selector (Stdio (Local CLI) with command, args, and env, or Streamable HTTP / SSE (Remote/Figma) with remote endpoint url like https://mcp.figma.com/mcp or http://127.0.0.1:3845/mcp and custom HTTP authorization headers), activationMode, targetStacks, and an inline "Test Connection" button calling POST /api/mcp/servers/:id/test before submitting to POST /api/mcp/servers.
24/7 Low-Cost Budget Guard & Fallback Chain Card (GET / PUT /api/budget):
Configures inputs for Daily Budget Limit (USD), Monthly Budget Limit (USD), and Context Sliding Window (Messages) (default 14 messages to prevent token bloat).
Toggle for Auto-Downgrade to Fast/Local Models on Budget Threshold.
Draggable and ordered Fallback Model Chain interface (gemini-fast → groq-fast → openrouter-coder → local-ollama) with real-time auto-saving via PUT /api/budget.
15. Project Rules (WAFA.md), Approval Gate, Visual QA, Store Release & Voice UI
WAFA.md Rules Editor Drawer / Button: Add a top-bar or right-inspector trigger querying GET /api/project/rules?root=<active_path> to view and edit project rules (PUT /api/project/rules) or trigger one-click auto-generation via POST /api/project/rules/generate.
Incremental RAG Sync Button: Position a sync button in the right inspector header calling POST /api/rag/sync to index only git-changed files into Supabase memory.
Human-in-the-Loop Approval Banner / Modal: Poll GET /api/approvals/pending (or react to approval_required SSE events) with one-click Approve and Reject buttons submitting to POST /api/approvals/:id/resolve.
Visual Golden QA & One-Click Store Release Popover: Provide triggers in the Flutter DevTools toolbar invoking POST /api/flutter/golden-qa and POST /api/flutter/release/prepare with a patch / minor / major version bump selector.
Voice-to-Architect Mic Button (Composer): Provide a hold-to-record or toggle microphone button in the chat composer recording native macOS audio and sending base64-encoded audio to POST /api/voice/transcribe to populate prompt inputs hands-free.
16. Self-Learning Brain & Proactive Co-Worker Advisory Panel (/api/brain/*)
Proactive Co-Worker Suggestion Banner / Inspector Card: When opening any project (POST /api/project/open) or clicking "Advisor Suggestions", call GET /api/brain/recommend?root=<active_path> to display human-like architectural recommendations, cost-saving tips, and one-click slash command actions.
Self-Learning Knowledge Vault Modal (GET /api/brain/insights & POST /api/brain/learn): Shows topics the agent has researched from the web and permanently distilled into Supabase memory, plus a "Teach / Research Topic" input so the agent enriches itself and reduces future web/API costs.
17. Autonomous Master Orchestrator & Plan-Approval DAG Board (/api/orchestrator/*)
"Auto-Plan Project" Trigger (Top Bar / Composer): Button or /plan command calling POST /api/orchestrator/plan (autoApprove: false) to generate an architectural execution blueprint without modifying any files until Sajedul reviews and approves it.
Visual Wave & Handoff Inspector Drawer: Fetches GET /api/orchestrator/plans and GET /api/orchestrator/plans/:id to display wave-by-wave DAG execution, per-task model/reasoning tags, structured agent handoff payloads, and a toggle for "Auto-Approve Low-Risk Plans".
Implementation Checklist
Configure macOS file access entitlements in both Debug and Release profiles.
Set app-sandbox to false for direct CLI subprocess orchestration.
Implement DirectoryPicker and breadcrumb display in ProjectHeaderBar.
Display detected backend stack badge in ProjectHeaderBar via GET /api/project/backend-info.
Refactor filesystem API calls to use /api/project/* query parameters.
Add listener for SSE project_changed event in the global stream consumer.
Build concurrent execution UI lanes driven by agent_progress events.
Create UI badge components for all 9 core backend tools.
Build collapsible left drawer with date-grouped session cards.
Wire GET /api/sessions/:id hydration logic to restore chat state and active project path.
Implement background job polling monitor and log drawer.
Implement Process.start() engine supervisor with automatic process termination on exit.
Integrate backend capability health pill and tooltip into the top bar.
Integrate flutter_highlight with line numbers and one-click copy in code inspector.
Extend Dio receive timeout to 5 minutes.
Implement model_routed SSE listener and display compact routed model badge in header/messages.
Add UI tool badges for Git operations (git_create_checkpoint, git_inspect_diff, git_rollback_checkpoint).
Add inline "Rollback Changes" button to git_inspect_diff cards in message streams.
Implement top-bar Model Selector dropdown supporting Auto Smart Routing and explicit model pinning.
Build 3rd-Party Provider modal dialog to register custom endpoints via POST /api/models/register.
Build concurrent execution UI lanes supporting all 9 specialist roles with 5-phase grouping.
Implement "Launch Full SDLC Pipeline" trigger (POST /api/sdlc/run) and 5-stage stepper inside the job inspection sheet.
Implement Projects / Portfolio tab in the left navigation rail with category filter chips (All, Company, Client, Hobby, Internal, + Add Category).
Build project card grid fed by GET /api/portfolio/projects with path quick-copy, category badges, and tech stack chips.
Implement project card actions: "Open & Run Agent", "Run Full SDLC", and "Remove from Hub" (DELETE /api/portfolio/projects/:id).
Build "+ Add Project" modal dialog with native folder picker, create folder toggle, and submit to POST /api/portfolio/projects.
Implement top-bar Sprint Queue badge (e.g., 1 Active • 2 Queued) and "Queue Next Feature" drawer/tab.
Build Quick Enqueue Form for agile backlog stories submitting to POST /api/agile/backlog with priority and execution mode selectors.
Implement Live Kanban / Sequential Queue List with In Progress, Queued (reorder/delete via PATCH/DELETE /api/agile/backlog/:id), and expandable Completed items.
Add Pause / Resume queue control toggle triggering POST /api/agile/backlog/control.
Add tool execution badge component for enqueue_agile_story (Icons.playlist_add_check_outlined).
Add tool execution badges for universal backend stack inspection (detect_project_backend_stack and inspect_project_data_source).
Implement floating Slash Command autocomplete palette (/) populated via GET /api/commands with command pill insertion.
Implement command_routed SSE listener to display active specialist mode badge in assistant message header.
Build @file mention fuzzy filter popup searching cached project tree and pass relative paths in mentions[] payload.
Implement multimodal attachment support (drag-and-drop, clipboard Cmd+V, paperclip picker) with removable preview chips and attachments[] payload serialization.
Implement token_usage SSE listener and live message turn token micro-pill (e.g., 3.1k tokens • $0.0098 • gemini-2.5-pro) with cumulative top-bar/inspector counter.
Build Analytics Breakdown modal/inspector tab querying GET /api/analytics/usage displaying token/cost totals, per-model usage breakdown, and cross-project cost comparisons.
Build "Agent Roles & Reasoning" settings tab in the Model & API Settings modal populated via GET /api/agents/roles.
Implement role assignment matrix rows across 10 agent roles with model dropdown and 4-tier reasoning effort selector (Auto, Low, Medium, High).
Add instant auto-save to PUT /api/agents/roles/:role on role model/reasoning changes and "Reset All" action triggering DELETE /api/agents/roles/all.
Add UI tool badge components for Flutter tooling (flutter_mcp_bridge and flutter_devtools_audit).
Implement live DTD connection pill in top bar/inspector monitoring GET /api/flutter/status with popover connect action via POST /api/flutter/dtd/connect.
Implement one-click Hot Reload action trigger calling POST /api/flutter/hot-reload.
Build Flutter DevTools deep audit menu invoking POST /api/flutter/audit for memory leaks, app bundle size, and deep-link readiness inspection.
Add UI tool badge components for Domain Blueprint scaffolding (scaffold_domain_blueprint) and Native Permissions configuration (configure_native_permissions).
Implement App Archetype Selector in "+ Add Project" modal and top bar querying GET /api/blueprints with primary brand color picker and scaffold action via POST /api/blueprints/scaffold.
Build Native Permissions Quick-Toggle Drawer for multi-platform permission synchronization targeting POST /api/blueprints/permissions.
Add UI tool badge component for Dynamic MCP Hub (mcp_hub_bridge).
Implement listener for fallback_triggered SSE events to render subtle auto-failover notification toasts.
Build MCP Servers Settings Tab inside Model & API Settings modal querying GET /api/mcp/servers with preset cards, activation mode selectors, and enable/delete actions.
Implement "+ Add MCP Server" dialog form submitting to POST /api/mcp/servers.
Build 24/7 Low-Cost Budget Guard configuration panel (GET / PUT /api/budget) with daily/monthly limits, context sliding window, auto-downgrade switch, and reorderable fallback model chain.
Add UI tool badge components for project rules (manage_project_rules), incremental RAG (sync_incremental_rag), visual golden QA (run_visual_golden_qa), and store release pipeline (prepare_store_release).
Implement interactive Approve / Reject safety card in message feed triggered by approval_required SSE events for destructive or risky actions.
Build WAFA.md Rules Editor Drawer with view/edit (GET / PUT /api/project/rules) and auto-generate (POST /api/project/rules/generate) actions.
Add Incremental RAG Sync trigger in the right inspector header calling POST /api/rag/sync for git-changed files.
Build Human-in-the-Loop pending approval banner/modal polling GET /api/approvals/pending with one-click resolution via POST /api/approvals/:id/resolve.
Add Visual Golden QA and Store Release triggers to Flutter DevTools toolbar and implement Voice-to-Architect microphone recording in the chat composer posting to POST /api/voice/transcribe.
Support Stdio (Local CLI) and Streamable HTTP / SSE (Remote/Figma at https://mcp.figma.com/mcp) transports with "Test Connection" (POST /api/mcp/servers/:id/test) in MCP Server Hub settings.
Implement Proactive Co-Worker Suggestion Banner/Inspector Card calling GET /api/brain/recommend on project open and advisor action clicks.
Build Self-Learning Knowledge Vault Modal displaying distilled insights (GET /api/brain/insights) and "Teach / Research Topic" submission (POST /api/brain/learn).
Add tool execution badge component for Autonomous Master Orchestrator (autonomous_plan_and_orchestrate with Icons.hub_rounded).
Implement interactive Execution Plan Blueprint Card triggered by plan_approval_required SSE events with wave dependencies and POST /api/orchestrator/plans/:id/approve actions.
Listen for handoff_triggered SSE events to render live agent-to-agent handoff connector chips in the execution timeline.
Implement "Auto-Plan Project" top bar/composer trigger and /plan command calling POST /api/orchestrator/plan.
Build Visual Wave & Handoff Inspector Drawer querying /api/orchestrator/plans with DAG execution view and "Auto-Approve Low-Risk Plans" toggle.
Listen for guardrail_triggered SSE events to display loop-breaker and protected-path safety badges in the message timeline.

18. Real-Time Token Streaming, Instant Fast Mode & Local-First Ollama Configuration
Updates to align the Flutter macOS client with the low-latency streaming and local-first model routing architecture on the backend (http://localhost:3333).
18.1 Token-by-Token SSE Stream Handling (POST /api/chat/stream)
Incremental Token Events: The backend now streams incremental text deltas in real time via token (alongside chunk and delta) SSE frames (data: {"type": "token", "data": "<delta_text>"}) before emitting the final consolidated message and done events.
Client Stream Accumulator: Append token event deltas directly into the active assistant message buffer (currentAssistantText += data.toString()) for immediate character-by-character rendering at 60 FPS. When the terminal message event arrives, only assign data.toString() if currentAssistantText is empty so streamed text is never duplicated.
Unbuffered Stream Parsing: Parse incoming \n\n SSE frames incrementally as bytes arrive from Dio (ResponseType.stream) without waiting for stream completion.
18.2 Instant Direct Mode & Composer Fast Toggle
Fast Mode Payload Flag: Add an optional "fastMode": true boolean toggle (or /fast / /ask slash prefix) in the composer payload sent to POST /api/chat/stream to bypass heavy multi-tool schema binding and workspace pre-checks for sub-second response start.
Automatic Direct Routing: General Q&A and code-snippet prompts without explicit workspace file/git/action triggers automatically execute on the direct streaming path.
Instant Mode Pill Badge: Inspect "instantMode": true inside the model_routed SSE event payload and render a compact ⚡ Instant indicator badge on the assistant message header.
18.3 Local-First Ollama (qwen2.5-coder:7b) & Updated Gemini Model Defaults
Local-First Default Routing: local-ollama (qwen2.5-coder:7b via http://localhost:11434/v1) is enabled by default (ENABLE_OLLAMA !== "false") and set as the default active model override and default pinned model across all 11 specialist roles (orchestrator, supervisor, requirements, architect, researcher, backend, frontend, qa, debugger, docs, devops) for zero-quota local execution.
Cloud Gemini Model Presets: Built-in Google Gemini presets (gemini-fast, gemini-coding, gemini-architect) now target gemini-3.8-flash (replacing deprecated gemini-2.5-pro / gemini-2.5-flash endpoints).
Optional Cold-Start Warm-Up: During macOS app bootstrap, if GET /api/models/ollama/local reports ollamaRunning: true, optionally dispatch a non-blocking warm-up request (POST http://localhost:11434/api/generate with {"model": "qwen2.5-coder:7b", "keep_alive": "30m"}) so the model stays resident in unified memory and responds immediately on the first prompt.
Appended Implementation Checklist (Streaming & Local-First Updates)
Update Flutter SSE stream consumer to append incremental token events in real time and avoid duplicating text when the final message event arrives.
Add a Fast Mode toggle ("fastMode": true / /fast command) in the composer and display an ⚡ Instant badge when model_routed includes "instantMode": true.
Sync Model Selector and Agent Role Pinning defaults with local-ollama (qwen2.5-coder:7b) and updated gemini-3.8-flash presets.
Trigger an optional non-blocking Ollama keep_alive: "30m" warm-up ping on app startup when local Ollama is running.
19. Git Worktree Parallel Workspace Switcher & Multi-Feature Board (/api/worktrees)
Enables the Flutter macOS desktop client to create, inspect, switch into, and merge isolated Git worktrees (../.<repo>-worktrees/<slug>) so multiple features can be developed and tested concurrently without file or branch collisions.
19.1 Worktree Pill & Parallel Feature Drawer
Active Worktrees Pill (Top App Bar / Right Inspector): Query GET /api/worktrees?root=<active_path> whenever a Git project is opened to display a branch/worktree pill (e.g., main or 2 Worktrees Active).
"+ New Feature Worktree" Dialog (POST /api/worktrees): Prompts for a feature slug (e.g., sslcommerz-webhook) and optional base branch, creates an isolated directory and branch (feat/<slug>), and offers a one-click "Open in New Tab / Launch Parallel SDLC" action targeting the returned worktreePath.
Merge & Cleanup Action (POST /api/worktrees/merge): Displays a "Merge & Cleanup" button on each non-main worktree card with a confirmation modal that commits pending worktree changes, merges --no-ff into targetBranch, and deletes the temporary worktree folder.
Tool Badge (manage_git_worktree): Map tool_start / tool_end for manage_git_worktree to Icons.fork_right_outlined with branch name and worktree path feedback.
Appended Implementation Checklist (Git Worktrees)
Add manage_git_worktree tool execution badge (Icons.fork_right_outlined) in the message timeline.
Display active worktrees count/branch switcher pill in the top bar via GET /api/worktrees?root=<active_path>.
Build "+ New Feature Worktree" modal (POST /api/worktrees) and "Merge & Cleanup" confirmation action (POST /api/worktrees/merge) for parallel feature isolation.
20. UI/UX Cross-Check & Interactive Polish Specification
20.1 Interactive Composer Popups & Controls
Slash Command & @file Popups: Typing / opens a floating command palette (GET /api/commands including /analysis, /architect, /implement, /qa, /debug, /docs, /devops, /sdlc, /queue, /fast, /plan) with keyboard navigation (Up/Down/Enter/Esc) and removable command pills; typing @ opens a fuzzy file filter over the project tree (GET /api/project/tree) inserting @filename chips into mentions[].
Fast Mode & Voice Controls: Include a direct Fast Mode toggle (fastMode: true) and voice input trigger (POST /api/voice/transcribe) alongside Cmd+V / drag-and-drop / file-picker attachment chips (attachments[]).
20.2 Unified 4-Tab Settings Studio & Live Mode Default
Live Backend Default: Default the shell to live backend repositories (http://localhost:3333) rather than mock/preview states unless explicitly toggled in preview presets.
4-Tab Settings Modal: Organize settings cleanly across (1) Models & Routers (GET /api/models, GET /api/models/ollama/local, POST /api/models/register, POST /api/models/:id/test, POST /api/models/select, DELETE /api/models/:id), (2) Agent Roles & Reasoning (GET /api/agents/roles, PUT /api/agents/roles/:role, DELETE /api/agents/roles/all with Auto/Low/Medium/High pills), (3) MCP Server Hub (GET/POST/PATCH/DELETE /api/mcp/servers, POST /api/mcp/servers/:id/test), and (4) 24/7 Budget Guard (GET/PUT /api/budget).
20.3 Left Rail Switcher & Right Inspector Tabs
Left Rail Switcher: Switch seamlessly between Chat Sessions (GET /api/sessions) and Project Portfolio (GET /api/portfolio/projects, POST /api/portfolio/projects, DELETE /api/portfolio/projects/:id) with category filters (All, Company, Client, Hobby, Internal).
Right Inspector Tabs & Header Pills: Surface top-bar pills and inspector tabs for Files & Code (WAFA.md + RAG sync), Git Worktrees (GET/POST/DELETE /api/worktrees, POST /api/worktrees/merge), Sprint Queue (GET/POST/PATCH/DELETE /api/agile/backlog, POST /api/agile/backlog/control), and Advisor & Orchestrator (GET /api/brain/recommend, GET /api/brain/insights, GET/POST /api/orchestrator/plans).
Appended Implementation Checklist (UI/UX Cross-Check & Polish)
Mount floating / command popup and @ file mention popup with keyboard navigation and removable pill chips in the chat composer.
Wire the 4-tab Settings Studio (Models & Routers with connection test, 11-Role Reasoning Matrix, MCP Hub, and 24/7 Budget Guard) defaulting to live engine state.
Add Left Rail Chat/Portfolio switcher and Right Inspector tabs for Worktrees, Sprint Queue, and Advisor/Orchestrator.
21. Dedicated Full-Workspace Settings Page (Sidebar Navigation + Right Detail Pane)
Replaces cramped modal tabs with a dedicated, spacious Full-Workspace Settings Page (SettingsScreen / route or full-canvas view accessible via Cmd+, and the sidebar gear button) structured in a classic macOS two-column split layout: a Left Settings Sidebar (240dp) listing categorized configuration sections and a Right Settings Detail Canvas (Flex Fill) displaying the selected category's interactive controls.
21.1 Left Settings Sidebar Categories
Clicking any item in the left sidebar highlights the active row and immediately renders its dedicated detail view on the right without page reload:
General & Engine Connection: Server Base URL (http://localhost:3333), Live Engine vs. Preview Preset mode switch, Auto-Spawn Node server toggle, Appearance (Dark / Light / System), and Editor font size / line-wrap defaults.
Models & 3rd-Party Providers: Active default model selector (POST /api/models/select), Local Ollama auto-discovery (GET /api/models/ollama/local + one-click import & warm-up), registered providers list (GET /api/models), live "Test Connection" button (POST /api/models/:id/test), delete button (DELETE /api/models/:id), and inline "+ Add Custom Provider" form (POST /api/models/register supporting OpenRouter, TokenHarbor, InferX, Groq, and OpenAI-Compatible endpoints).
Specialist Agent Roles (11 Roles): Full-width assignment table for orchestrator, supervisor, requirements, architect, researcher, backend, frontend, qa, debugger, docs, and devops (GET /api/agents/roles) with per-role Model dropdown, 4-tier Reasoning Effort segmented pill (Auto, Low, Medium, High), instant auto-save (PUT /api/agents/roles/:role), and "Reset All" (DELETE /api/agents/roles/all).
MCP Server Hub: Configured Stdio and Streamable HTTP/SSE servers (GET /api/mcp/servers), stack auto-match badges, enable/disable toggle (PATCH /api/mcp/servers/:id), live "Test Connection" (POST /api/mcp/servers/:id/test), and inline "+ Add MCP Server" form (POST /api/mcp/servers for Figma Remote/Desktop, GitHub, Dart/Flutter, Next.js, Context7).
24/7 Budget Guard & Fallback Chain: Daily/Monthly USD budget caps, Context Sliding Window message slider, Auto-Downgrade on threshold switch, and reorderable Fallback Model Chain (GET/PUT /api/budget).
Project Rules (WAFA.md) & RAG Memory: Active project WAFA.md editor (GET/PUT /api/project/rules), one-click "Auto-Generate Rules" (POST /api/project/rules/generate), Incremental Git-Diff RAG Sync (POST /api/rag/sync), and Self-Learning Knowledge Vault (GET /api/brain/insights, POST /api/brain/learn).
Flutter DevTools & Store Release: Live DTD URI connector (GET /api/flutter/status, POST /api/flutter/dtd/connect), Hot Reload (POST /api/flutter/hot-reload), Deep Audits (POST /api/flutter/audit), Native Permissions Quick-Toggles (POST /api/blueprints/permissions), Visual Golden QA (POST /api/flutter/golden-qa), and Store Release preparation (POST /api/flutter/release/prepare).
Token & Cost Telemetry: Cumulative and per-model / per-project token and USD cost analytics (GET /api/analytics/usage) with reset action (DELETE /api/analytics/usage).
Appended Implementation Checklist (Dedicated Sidebar Settings Page)
Replace modal-only settings with a dedicated full-workspace SettingsScreen (Cmd+, and sidebar gear trigger) featuring a 240dp Left Category Sidebar and Flex-Fill Right Detail Pane.
Implement all 8 sidebar categories (General & Engine, Models & 3rd-Party Providers, Specialist Agent Roles, MCP Server Hub, 24/7 Budget Guard, Project Rules & RAG Memory, Flutter DevTools & Release, and Token & Cost Telemetry) wired directly to live backend endpoints.
```
