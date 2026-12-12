# **Wafa Architect AI — Complete English Dream & Product Vision Specification**

**Founder & Developer:** Sajedul Islam Rakib (Wafa Tech Lab)  
**Platform:** Flutter macOS Native Desktop Client \+ Node.js / TypeScript Multi-Agent Orchestration Engine (`http://localhost:3333`)  
**Core Benchmark & Inspiration:** Building my own custom autonomous engineering harness inspired by **Antigravity**, **Claude Code**, **DeepSeek**, **Kilo Code**, and **OpenAI Codex Harness**—tailored to my exact daily development workflow, multi-portal productivity needs, and peak-performance engineering standards.

# **1\. My Dream & Core Product Vision (Translated from Handwritten Notes)**

## **1.1 My Dream ("আমার স্বপ্ন")**

I want to build my own personal Agentic Workflow that simplifies and accelerates my daily work. I am a Frontend Enthusiast building client projects and personal applications (including apps published to the **Google Play Store**) using **Flutter**, **React Native**, **React**, and **Next.js**. I also build backends using **Express.js**, **Deno.js**, **Hono.js**, **Supabase**, **Firebase**, and **Appwrite**.

## **1.2 Core Idea ("মূলকথা")**

Inside my workflow, I can connect my **Google Workspace** so my autonomous agent reads and tracks my **Gmail, Google Docs, Google Sheets / Excel, Notes, Google Drive, and Google Calendar** to keep me continuously up to date.

## **1.3 In One Sentence**

I want to build an autonomous engineering harness like **Antigravity**, **Claude**, **Kilo Code**, and **Codex**—designed my way, with my architecture, and optimized for peak performance.

# **2\. Entry Flow & Multi-Portal UI/UX Architecture**

## **2.1 Authentication-First Startup Flow**

* When launching the frontend macOS desktop app, **user login is required first**.  
* Once authenticated, the app presents a multi-portal workspace switcher with dedicated portals:  
  * **Personal Productivity Portal**  
  * **Client Portal**  
  * **Production App / Production Portal**  
  * **Freelance Portal**  
  * **Extensible Custom Portals / Workflows**

## **2.2 Detailed Portal Specifications**

### **Portal 1: Personal Productivity**

* Houses my connected **Google Workspace** (Gmail, Docs, Sheets/Excel, Notes, Drive, Calendar) and all personal task/knowledge data.  
* Includes a dedicated **AI Chat Interface** connected to **MCP servers** and personal productivity tools so I can manage daily tasks, schedules, notes, and updates directly from chat.

### **Portal 2: Client Portal**

* Dedicated workspace for all **client projects**.  
* Allows adding new clients, initializing new client repositories (`project init`), and executing full-lifecycle development work (`Flutter`, `React Native`, `React`, `Next.js`, `Express.js`, `Deno.js`, `Hono.js`, `Supabase`, `Firebase`, `Appwrite`) inside an organized client context.

### **Portal 3: Production Portal**

* Mirrors the structured workflow of the Client Portal, dedicated specifically to **my own production applications** (such as Google Play Store apps and SaaS products).  
* Allows initializing new production projects (`project init`) as well as opening, upgrading, auditing, and shipping existing production repositories.

### **Portal 4: Freelance Portal**

* Connects my **Upwork access** to a dedicated freelance agent.  
* The agent continuously searches for relevant freelance jobs matching my tech stack and drafts tailored, high-converting **cover letters** ready for proposal submission.

## **2.3 Plug-and-Play Ecosystem & Extensibility**

* Whenever needed, I can dynamically connect additional **MCP servers**, custom **Skills**, **OpenClaw**, **n8n automation workflows**, and **3rd-party AI model providers**.

# **3\. Technical Architecture & Engineering Standards**

## **3.1 Two-Tier Local-First Architecture**

* **Frontend (Flutter macOS Desktop Client):**  
  * Built strictly with **Clean Architecture** (`domain`, `data`, `application`, `presentation`), **SOLID**, **DRY**, and **KISS** principles.  
  * **Zero Mock Data Policy:** No fake repositories, static sample lists, or simulated timers in production code—every UI surface connects directly to live backend APIs (`http://localhost:3333`) with honest empty or offline retry states.  
* **Backend (Node.js / TypeScript Orchestration Engine @ `http://localhost:3333`):**  
  * Modular Express routers, LangGraph supervisor orchestration, unbuffered real-time SSE streaming (`token` / `chunk` / `delta`), local **Ollama (`qwen2.5-coder:7b`)** default routing for zero-quota execution, and **Supabase** persistence \+ vector RAG memory.

## **3.2 11 Specialist Agent Roles & Autonomous Orchestration**

* Coordinates 11 specialist roles: `orchestrator`, `supervisor`, `requirements`, `architect`, `researcher`, `backend`, `frontend`, `qa`, `debugger`, `docs`, and `devops`.  
* Supports per-role **Model Pinning** and **Reasoning Effort** (`Auto`, `Low`, `Medium`, `High`).  
* Enforces safe autonomous execution with **Plan-Approval DAG Blueprints** before major edits, **Human-in-the-Loop Approval Gates** for risky/destructive commands, **Runtime Guardrails** (loop breaker and protected-path security), and **Git Checkpoints & One-Click Rollbacks**.

# **4\. Parallel Development, Model UX & Performance Goals**

| Capability Area | Target Experience & Engineering Specification |
| :---- | :---- |
| **Parallel Git Worktrees** (`/api/worktrees`) | Develop and test multiple features concurrently on isolated branches and worktree directories (`../.<repo>-worktrees/<slug>`), then merge and clean up without file collisions. |
| **Agile Sprint Backlog Queue** (`/api/agile/backlog`) | Queue upcoming features and user stories while another feature is actively building, executing them sequentially with Pause/Resume controls. |
| **Kilo Code-Style Dynamic Provider Discovery** | Custom provider popup (`id`, `name`, `API type`, `Base URL`, `API Key`) that auto-fetches all offered models from the provider, lets me select and configure tier/reasoning per model, and adds them without restart. |
| **Provider-Grouped & Starred Model Selector** | Dedicated **Provider Tile Cards** in Settings (clicking opens a searchable multi-provider model explorer) \+ a Chat Model Selector Modal with a **Search Bar**, pinned **Favorites / Starred** group at the top, provider-grouped sections, and **Vision / Image-Capable (`👁️`)** badges/filters for UI screenshot references. |
| **Dedicated Two-Column Sidebar Settings** (`SettingsScreen`) | 240dp Left Category Sidebar (*General & Engine*, *Models & 3rd-Party APIs*, *Specialist Agent Roles*, *MCP Server Hub*, *24/7 Budget & Fallback*, *Project Rules & RAG*, *Flutter DevTools & Release*, *Token & Cost Telemetry*) \+ Flex-Fill Right Detail Canvas. |
| **Smart Composer & Profiling** | Keyboard-navigable `/` slash commands, `@file` fuzzy mentions, drag-and-drop / `Cmd+V` screenshot attachments, voice input, sub-second `Fast Mode` streaming, zero `RenderFlex` overflows, and regular validation via Flutter DevTools (*Inspector*, *Performance*, *CPU*, *Network*, *Memory*, and *App Size*). |

