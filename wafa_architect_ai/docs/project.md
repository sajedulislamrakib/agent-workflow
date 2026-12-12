Wafa Architect AI — Master Vision, Architecture & Dream Verification Blueprint
Owner: Sajedul Islam Rakib (Wafa Tech Lab)
Platform: Flutter macOS Native Desktop Client + Node.js / TypeScript Multi-Agent Orchestration Engine (http://localhost:3333)
Benchmark & Inspiration: Combining the autonomous agentic workflows and developer ergonomics of Antigravity, Claude Code, DeepSeek, Kilo Code, and Codex Harness—built in Sajedul's own architecture, local-first approach, and peak-performance engineering standards.

1. Core Dream & Ultimate Product Vision
   Wafa Architect AI is an autonomous, local-first, zero-quota-bottleneck senior software engineering platform built natively for macOS. Rather than acting as a single-prompt chat wrapper that hits rate limits, loses context, or edits files blindly, it brings together the best capabilities of Antigravity, Claude Code, DeepSeek, Kilo Code, and Codex Harness—tailored specifically to Sajedul's workflow, tech stack, and performance requirements:

Agentic Harness Parity (Antigravity + Claude Code + Codex Harness): Autonomous multi-wave planning, explicit plan-approval gates before risky edits, structured tool execution (grep, surgical file patching, terminal verification, Git checkpoints/rollbacks), human-in-the-loop safety confirmations, and runtime loop/protected-path guardrails.
Kilo Code-Style Provider & Model Freedom: Zero-restart custom provider popup (id, name, providerType, baseUrl, apiKey) that auto-discovers all offered models from any OpenAI-compatible router (OpenRouter, TokenHarbor, InferX, Groq), Google Gemini (gemini-3.8-flash), or local Ollama (qwen2.5-coder:7b), allowing per-model tier/reasoning configuration and assignment across specialized roles and tasks.
Peak Local-First Performance (DeepSeek + Ollama Engine): Sub-second unbuffered token-by-token SSE streaming (token / chunk / delta), instant direct chat routing (fastMode / /fast / /ask) that bypasses heavy multi-tool schema overhead for rapid Q&A, keep-alive memory residency for local Ollama (qwen2.5-coder:7b), and automatic 429/budget failover (fallback_triggered) so work never stalls 24/7.
11-Role Autonomous Engineering Organization: Coordinates orchestrator, supervisor, requirements, architect, researcher, backend, frontend, qa, debugger, docs, and devops agents with per-role model & reasoning effort pinning (Auto, Low, Medium, High), structured agent-to-agent handoffs, and self-healing QA loops.
Conflict-Free Parallel & Sequential Feature Delivery:
Git Worktrees (/api/worktrees & manage_git_worktree): Spawns isolated worktree directories and feature branches (../.<repo>-worktrees/<slug>) so multiple features can be built and tested simultaneously without file or branch collisions, then merged and cleaned up cleanly.
Agile Sprint Backlog (/api/agile/backlog): Queues upcoming user stories while a feature is actively building and auto-executes them sequentially with pause/resume controls.
100% Live Data & Native macOS Craft: Every screen, / slash command, @file fuzzy mention, sidebar settings panel, portfolio project card, and approval gate runs on live backend endpoints (http://localhost:3333) with zero mock/fake data and clean SOLID/DRY/KISS architecture. 2. Dream Progress & Verification Matrix
Dream Pillar
Target Goal
Current Status
Verification Criteria

1. Local-First + Multi-Provider Freedom
   Zero-quota Ollama (qwen2.5-coder:7b) default + Kilo Code-style dynamic provider discovery & auto-failover
   Backend Built (/api/models/\*, /api/budget); UI Polish Pending
   Add a custom provider via popup, auto-fetch its offered models, configure tier/reasoning, run live connection ping, and verify 429/budget failover (fallback_triggered).
2. Sub-Second Token Streaming & Fast Mode
   Unbuffered 60 FPS token-by-token SSE + instant fastMode bypassing heavy tool binding
   Backend Built; Frontend Waves 0–1 Done
   Send a general coding prompt with fastMode: true or /fast and confirm immediate character-by-character streaming, ⚡ Instant badge, and zero duplicate terminal text.
3. 11-Role Autonomous SDLC & DAG Orchestrator
   Multi-wave execution plans (plan_approval_required), handoffs (handoff_triggered), and self-healing QA
   Backend Built (/api/orchestrator/\*, /api/sdlc/run); Frontend Wave 7 Built
   Run /plan on a real repository, review the Wave DAG Blueprint Card in chat, click Approve & Run Plan, and watch concurrent specialist lanes and handoff chips execute.
4. Parallel Git Worktrees & Agile Sprint Queue
   Isolated feature branches/directories (/api/worktrees) + sequential story queue (/api/agile/backlog)
   Backend Built; Frontend Waves 4–5 Built
   Create a feature worktree (feat/test-branch), enqueue 2 Agile stories while active, pause/resume the queue, and merge & cleanup the worktree cleanly.
5. Global Workspace, Multi-Stack & MCP Hub
   Arbitrary macOS POSIX paths (/api/project/\*), stack auto-detection, Stdio & HTTP/SSE MCP servers, WAFA.md rules, incremental RAG
   Backend Built; Frontend Waves 2 & 6 Built
   Open a Flutter/Node project via native NSOpenPanel, verify detected stack chip, test a connected MCP server, edit WAFA.md, and trigger incremental git-diff RAG sync.
6. Dynamic macOS UX & Zero-Mock Polish
   Floating / commands, @file fuzzy mentions, dedicated sidebar SettingsScreen, Portfolio Hub, and 100% live API wiring
   Final Refactor & Polish Phase
   Confirm zero mock repositories/timers remain in lib/, verify keyboard-navigable / and @ popups, and verify all 8 sidebar settings panels read/write live data.

7. Complete Functional & Non-Functional Requirements
   3.1 Functional Requirements
   FR-01 — Global Workspace & Project Portfolio: Open any local directory (POST /api/project/open), browse hierarchical file trees (GET /api/project/tree), inspect syntax-highlighted code (GET /api/project/file), detect backend stacks (GET /api/project/backend-info), and organize projects across Company, Client, Hobby, and Internal (GET/POST/DELETE /api/portfolio/projects, POST /api/portfolio/projects/:id/launch).
   FR-02 — Dynamic Model Router & Kilo-Style Provider Discovery: Auto-discover local Ollama models (GET /api/models/ollama/local), open a custom provider popup (id, name, providerType, baseUrl, apiKey), fetch all offered models dynamically from the provider, select and configure per-model tier (fast/coding/architect) and reasoning effort (auto/low/medium/high), test connections (POST /api/models/:id/test), and persist via POST /api/models/register.
   FR-03 — 11-Role Specialist Matrix: Pin models and 4-tier reasoning effort (Auto, Low, Medium, High) across orchestrator, supervisor, requirements, architect, researcher, backend, frontend, qa, debugger, docs, and devops (GET/PUT /api/agents/roles, DELETE /api/agents/roles/all).
   FR-04 — Interactive Smart Composer: Floating / slash command palette (GET /api/commands: /analysis, /architect, /implement, /qa, /debug, /docs, /devops, /sdlc, /queue, /fast, /plan) with keyboard navigation, fuzzy @file mention popup (mentions[]), drag-and-drop / Cmd+V / file-picker multimodal attachments (attachments[]), Fast Mode toggle, and voice-to-architect transcription (POST /api/voice/transcribe).
   FR-05 — Parallel Worktrees & Sequential Sprint Queue: Create, list, merge & cleanup, or discard Git worktrees (GET/POST/DELETE /api/worktrees, POST /api/worktrees/merge) and enqueue, prioritize, reorder, pause, or resume Agile backlog stories (GET/POST/PATCH/DELETE /api/agile/backlog, POST /api/agile/backlog/control).
   FR-06 — Autonomous Orchestration, Safety & Guardrails: Generate multi-wave DAG execution plans (POST /api/orchestrator/plan), require human approval for plans (POST /api/orchestrator/plans/:id/approve) and risky/destructive actions (GET /api/approvals/pending, POST /api/approvals/:id/resolve), enforce WAFA.md conventions (GET/PUT /api/project/rules), support Git checkpoints and one-click rollbacks (git_create_checkpoint, git_inspect_diff, git_rollback_checkpoint), and surface guardrail_triggered loop/path alerts.
   FR-07 — MCP Hub, Flutter DevTools, Self-Learning Brain & Telemetry: Manage Stdio and Streamable HTTP/SSE MCP servers (/api/mcp/servers), enforce 24/7 budget limits & fallback chains (/api/budget), bridge Flutter DTD hot reload, memory/size/deep-link audits, Golden QA, and Store Release prep (/api/flutter/_), run autonomous web research and proactive co-worker recommendations (/api/brain/_), and display per-turn + cumulative token/USD analytics (/api/analytics/usage).
   3.2 Non-Functional & Engineering Quality Requirements
   Clean Architecture: Strict layer separation across domain/ (entities, repository interfaces, Either<Failure, T>), data/ (Dio/SSE adapters, DTOs, mappers), application/ (Riverpod Notifier controllers), and presentation/ (focused composable widgets). Zero package:dio imports in domain/ or presentation/.
   SOLID, DRY & KISS Principles: Single-responsibility modules (<300–400 LOC per file), extensible registries for SSE event handlers and tool badges, shared error/URL/SSE helpers, and WafaTheme design tokens with zero hardcoded colors or spacing.
   Peak macOS Performance & Lifecycle Safety: 60 FPS token streaming, 5-minute Dio receive timeout for long multi-agent runs, auto-spawned local Node server supervision (Process.start with clean SIGTERM teardown), and native macOS entitlements (com.apple.security.network.client, com.apple.security.files.user-selected.read-write).
8. System Architecture & UI/UX Design Blueprint
   4.1 High-Level Two-Tier Local-First Architecture
   Tier 1 — Flutter macOS Desktop Client (Three-Pane Studio + Full-Workspace Settings):
   Left Navigation Rail (260dp): Segmented switcher between Chat Sessions (date-grouped Supabase threads) and Project Portfolio Hub (Company, Client, Hobby, Internal), plus live backend capability dots and the Settings trigger (Cmd+,).
   Center Interaction Canvas (Flex Fill): Top ProjectHeaderBar (native folder picker, truncated POSIX path pill with 1-click copy, detected backend stack chip, active Git worktree pill, Sprint Queue badge, and live token/cost pill), real-time SSE MessageTimeline (concurrent specialist lanes, tool badges, Plan Approval Cards, Safety Approval Cards, Handoff chips, and Git Diff Rollback buttons), and SmartComposer (floating / and @file popups, ⚡ Fast toggle, attachment chips, and mic button).
   Right Context Inspector (320dp Collapsible, 4 Tabs):
   Files & Code: Hierarchical directory tree, syntax-highlighted code viewer with line numbers, WAFA.md rules editor, and Incremental RAG Sync trigger.
   Git Worktrees: Active worktrees list, + New Feature Worktree dialog, and Merge & Cleanup action.
   Sprint Queue: Active & queued Agile stories with priority controls and Pause/Resume worker toggle.
   Advisor & Orchestrator: Proactive Co-Worker recommendations (/api/brain/recommend), Self-Learning Knowledge Vault (/api/brain/insights), and Multi-Wave DAG Execution Inspector (/api/orchestrator/plans).
   Dedicated Full-Workspace Settings Page (SettingsScreen, 240dp Left Sidebar + Flex-Fill Right Detail Pane): Houses 8 dedicated configuration sections: General & Engine, Models & 3rd-Party Providers (Kilo-style dynamic discovery), Specialist Agent Roles (11 Roles), MCP Server Hub, 24/7 Budget Guard & Fallback Chain, Project Rules & RAG Memory, Flutter DevTools & Release, and Token & Cost Telemetry.
   Tier 2 — Node.js / TypeScript Multi-Agent Engine (http://localhost:3333):
   Modular Express routers (/api/project, /api/chat/stream, /api/models, /api/agents/roles, /api/worktrees, /api/agile/backlog, /api/orchestrator, /api/mcp, /api/budget, /api/brain, /api/flutter, /api/analytics, /api/jobs, /api/sessions) backed by LangGraph orchestration, runtime guardrails sandbox, local Ollama + multi-provider routing, Supabase persistence/RAG, and native Git worktree isolation.
9. Dream Verification Checklist (For interview-me & End-to-End Audit)
10. Zero-Mock Audit: Verify lib/ contains zero mock repositories, static sample lists, or Timer-based fake progress simulations; all views bind directly to http://localhost:3333.
11. Kilo-Style Provider Discovery: Open + Add Custom Provider, enter credentials (id, name, type, baseUrl, apiKey), auto-fetch offered models, configure tier/reasoning, save, and verify the new models appear immediately in the top-bar selector and 11-Role Specialist Matrix.
12. Instant Streaming vs. Multi-Agent Routing: Verify fastMode: true streams sub-second tokens cleanly without duplication, while complex architectural prompts trigger specialist lanes, tool badges, and handoff chips.
13. Plan Approval & Guardrails: Run /plan on an active project, verify execution pauses on plan_approval_required until Approve & Run Plan is clicked, and verify destructive commands trigger approval_required safety cards.
14. Parallel Worktrees & Sequential Sprint Queue: Create an isolated feature worktree, queue multiple stories in the Agile Sprint Backlog, pause/resume the queue, and merge & cleanup the worktree without affecting main.
15. Dedicated Sidebar Settings & Composer Ergonomics: Verify Cmd+, opens the two-column SettingsScreen with all 8 live categories, and verify / slash commands and @file mentions navigate cleanly with keyboard arrows, Enter, and Esc.
