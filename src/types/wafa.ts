export type StackTag = 'Flutter' | 'Next.js' | 'Node.js' | 'Supabase' | 'Dart';

export type DateBucket = 'Today' | 'Yesterday' | 'Previous 7 Days' | 'Earlier';

export type ToolStatus = 'queued' | 'running' | 'done' | 'failed';

export type ToolKind = 'rag' | 'web' | 'read' | 'write' | 'shell';

export interface ToolActivity {
  id: string;
  kind: ToolKind;
  label: string;
  status: ToolStatus;
  durationLabel?: string;
  filePath?: string;
  workspaceId?: string;
  errorDetails?: string;
}

export type BlueprintStatus = 'Draft' | 'Awaiting approval' | 'Building' | 'Done';

export type PhaseStatus = 'pending' | 'running' | 'done';

export interface BlueprintPhaseItem {
  id: string;
  label: string;
  done: boolean;
}

export interface BlueprintPhase {
  id: string;
  number: number;
  title: string;
  fileCount: number;
  status: PhaseStatus;
  items: BlueprintPhaseItem[];
}

export interface BlueprintData {
  id: string;
  projectName: string;
  summary: string;
  stack: StackTag[];
  status: BlueprintStatus;
  phases: BlueprintPhase[];
  revisionNote?: string;
}

export interface CodeSnippetBlock {
  language: string;
  filePath?: string;
  code: string;
}

export interface ChatMessage {
  id: string;
  role: 'user' | 'assistant';
  content: string;
  timestamp: string;
  activities?: ToolActivity[];
  activitySummary?: string;
  activitiesExpandedDefault?: boolean;
  blueprint?: BlueprintData;
  isStreaming?: boolean;
  attachedContext?: string[];
}

export interface SessionItem {
  id: string;
  title: string;
  updatedAtIso: string;
  displayTime: string;
  stack: StackTag;
  pinned?: boolean;
  workspaceId: string;
  messages: ChatMessage[];
}

export interface FileNode {
  id: string;
  name: string;
  path: string;
  type: 'folder' | 'file';
  language?: string;
  content?: string;
  statusFlag?: 'new' | 'modified';
  children?: FileNode[];
}

export interface WorkspaceProject {
  id: string;
  name: string;
  rootPath: string;
  stack: StackTag[];
  description: string;
  files: FileNode[];
}

export interface OpenFileTab {
  workspaceId: string;
  path: string;
  name: string;
  language: string;
  modified?: boolean;
}

export interface ModelContextConfig {
  model: string;
  stack: string;
  endpoint: string;
}

export type ExplorerViewMode = 'split' | 'tree' | 'code';

export type AppStatePreset =
  | 'idle'
  | 'streaming'
  | 'tool-running'
  | 'blueprint-approval'
  | 'building'
  | 'tool-error'
  | 'engine-offline'
  | 'empty-sessions'
  | 'no-workspaces'
  | 'long-code'
  | 'loading-skeletons';

/**
 * Strongly typed SSE AgentEvent stream contract
 * Mirrors Dart `sealed class AgentEvent` in lib/features/agent/domain/agent_event.dart
 */
export type AgentEvent =
  | { type: 'thinking'; message: string; timestamp: number }
  | { type: 'toolStart'; tool: ToolActivity }
  | { type: 'toolEnd'; toolId: string; status: 'done' | 'failed'; durationLabel: string; errorDetails?: string }
  | { type: 'token'; delta: string }
  | { type: 'blueprint'; blueprint: BlueprintData }
  | { type: 'fileWritten'; workspaceId: string; path: string; content: string; language: string }
  | { type: 'error'; code: string; message: string; recoverable: boolean };

export interface ToastNotice {
  id: string;
  message: string;
  tone: 'info' | 'success' | 'warning' | 'error';
}

export interface PersistedLayout {
  leftWidth: number;
  rightWidth: number;
  leftOpen: boolean;
  rightOpen: boolean;
  rightSplitRatio: number;
  rightViewMode: ExplorerViewMode;
}
