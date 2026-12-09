import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import type {
  AppStatePreset,
  BlueprintData,
  ChatMessage,
  ModelContextConfig,
  OpenFileTab,
  PersistedLayout,
  SessionItem,
  ToastNotice,
  WorkspaceProject,
} from './types/wafa';
import {
  INITIAL_BLUEPRINT,
  INITIAL_SESSIONS,
  INITIAL_WORKSPACES,
  buildPresetMessages,
} from './data/mockData';
import {
  LAYOUT_LIMITS,
  clampLayout,
  findFileByPath,
  upsertFileInTree,
  type CommandPaletteResult,
  type PaletteActionItem,
} from './utils/workspaceLogic';
import { TitleBar } from './components/TitleBar';
import { LeftSidebar } from './components/LeftSidebar';
import { ChatCanvas } from './components/ChatCanvas';
import { RightPanel } from './components/RightPanel';
import { CommandPalette } from './components/CommandPalette';
import {
  FlutterDeliverablesModal,
  SettingsModal,
  SlideOverInspectorDrawer,
  StateSwitcherPopover,
} from './components/ModalsAndDrawers';
import { WafaToastStack } from './components/ui/Primitives';

const LAYOUT_STORAGE_KEY = 'wafa_architect_layout_v1';

function loadPersistedLayout(): PersistedLayout {
  const defaults: PersistedLayout = {
    leftWidth: LAYOUT_LIMITS.leftDefault,
    rightWidth: LAYOUT_LIMITS.rightDefault,
    leftOpen: true,
    rightOpen: true,
    rightSplitRatio: LAYOUT_LIMITS.splitDefault,
    rightViewMode: 'split',
  };
  try {
    const raw = window.localStorage.getItem(LAYOUT_STORAGE_KEY);
    if (!raw) return defaults;
    const parsed = JSON.parse(raw) as Partial<PersistedLayout>;
    return clampLayout(
      { ...defaults, ...parsed },
      typeof window !== 'undefined' ? window.innerWidth : 1440,
    );
  } catch {
    return defaults;
  }
}

export default function App() {
  const [layout, setLayout] = useState<PersistedLayout>(loadPersistedLayout);
  const [sessions, setSessions] = useState<SessionItem[]>(INITIAL_SESSIONS);
  const [activeSessionId, setActiveSessionId] = useState<string | null>(
    INITIAL_SESSIONS[0].id,
  );
  const [sessionSearch, setSessionSearch] = useState('');

  const [workspaces, setWorkspaces] = useState<WorkspaceProject[]>(INITIAL_WORKSPACES);
  const [activeWorkspaceId, setActiveWorkspaceId] = useState<string>(
    INITIAL_WORKSPACES[0].id,
  );

  const [openTabs, setOpenTabs] = useState<OpenFileTab[]>([
    {
      workspaceId: 'ws-wafa-architect',
      path: 'lib/core/theme/wafa_theme.dart',
      name: 'wafa_theme.dart',
      language: 'dart',
      modified: true,
    },
    {
      workspaceId: 'ws-wafa-architect',
      path: 'lib/features/agent/domain/agent_event.dart',
      name: 'agent_event.dart',
      language: 'dart',
      modified: true,
    },
  ]);
  const [activeTabPath, setActiveTabPath] = useState<string | null>(
    'lib/core/theme/wafa_theme.dart',
  );
  const [wrapLines, setWrapLines] = useState(false);
  const [codeFontSize, setCodeFontSize] = useState(13);

  const [modelContext, setModelContext] = useState<ModelContextConfig>({
    model: 'Gemini 2.5 Pro',
    stack: 'Flutter + Supabase',
    endpoint: 'localhost:3333',
  });
  const [engineConnected, setEngineConnected] = useState(true);
  const [isStreaming, setIsStreaming] = useState(false);

  const [activePreset, setActivePreset] = useState<AppStatePreset>('idle');
  const [commandPaletteOpen, setCommandPaletteOpen] = useState(false);
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [stateSwitcherOpen, setStateSwitcherOpen] = useState(false);
  const [flutterKitOpen, setFlutterKitOpen] = useState(false);
  const [slideOverOpen, setSlideOverOpen] = useState(false);
  const [toasts, setToasts] = useState<ToastNotice[]>([]);

  const searchInputRef = useRef<HTMLInputElement | null>(null);
  const timersRef = useRef<number[]>([]);

  const clearScheduledTimers = useCallback(() => {
    for (const id of timersRef.current) {
      window.clearTimeout(id);
    }
    timersRef.current = [];
  }, []);

  useEffect(() => {
    return () => clearScheduledTimers();
  }, [clearScheduledTimers]);

  // Persist layout changes
  useEffect(() => {
    try {
      window.localStorage.setItem(LAYOUT_STORAGE_KEY, JSON.stringify(layout));
    } catch {
      // Ignore storage quota errors
    }
  }, [layout]);

  // Re-clamp layout on window resize
  useEffect(() => {
    const onResize = () => {
      setLayout((prev) => clampLayout(prev, window.innerWidth));
    };
    window.addEventListener('resize', onResize);
    return () => window.removeEventListener('resize', onResize);
  }, []);

  const pushToast = useCallback(
    (message: string, tone: ToastNotice['tone'] = 'info') => {
      const id = `toast-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`;
      setToasts((prev) => [...prev.slice(-2), { id, message, tone }]);
      window.setTimeout(() => {
        setToasts((prev) => prev.filter((t) => t.id !== id));
      }, 3200);
    },
    [],
  );

  // Derived states honoring activePreset overrides cleanly
  const isLoadingPreset = activePreset === 'loading-skeletons';
  const visibleSessions =
    activePreset === 'empty-sessions' ? [] : sessions;
  const visibleWorkspaces =
    activePreset === 'no-workspaces' ? [] : workspaces;
  const visibleTabs =
    activePreset === 'no-workspaces' ? [] : openTabs;

  const activeSession = useMemo(() => {
    if (activePreset === 'empty-sessions') return null;
    return sessions.find((s) => s.id === activeSessionId) ?? sessions[0] ?? null;
  }, [sessions, activeSessionId, activePreset]);

  const activeMessages: ChatMessage[] = useMemo(() => {
    if (activePreset === 'empty-sessions') return [];
    const presetOverride = buildPresetMessages(activePreset);
    if (presetOverride) return presetOverride;
    return activeSession?.messages ?? [];
  }, [activePreset, activeSession]);

  const handleOpenFile = useCallback(
    (workspaceId: string, filePath: string) => {
      const targetWs =
        workspaces.find((w) => w.id === workspaceId) ?? workspaces[0];
      if (!targetWs) return;

      const fileNode = findFileByPath(targetWs.files, filePath);
      const fileName = fileNode?.name ?? filePath.split('/').pop() ?? filePath;
      const language = fileNode?.language ?? 'dart';

      setActiveWorkspaceId(targetWs.id);
      setOpenTabs((prev) => {
        const exists = prev.some(
          (t) => t.workspaceId === targetWs.id && t.path === filePath,
        );
        if (exists) return prev;
        return [
          ...prev,
          {
            workspaceId: targetWs.id,
            path: filePath,
            name: fileName,
            language,
            modified: Boolean(fileNode?.statusFlag),
          },
        ];
      });
      setActiveTabPath(filePath);

      if (!layout.rightOpen) {
        setSlideOverOpen(true);
      } else if (layout.rightViewMode === 'tree') {
        setLayout((prev) => ({ ...prev, rightViewMode: 'split' }));
      }
    },
    [workspaces, layout.rightOpen, layout.rightViewMode],
  );

  const handleCloseTab = useCallback(
    (path: string) => {
      setOpenTabs((prev) => {
        const next = prev.filter((t) => t.path !== path);
        if (activeTabPath === path) {
          setActiveTabPath(next[next.length - 1]?.path ?? null);
        }
        return next;
      });
    },
    [activeTabPath],
  );

  const handleNewSession = useCallback(() => {
    clearScheduledTimers();
    setIsStreaming(false);
    setActivePreset('idle');
    const newId = `sess-${Date.now()}`;
    const nextSession: SessionItem = {
      id: newId,
      title: 'Untitled Architecture Session',
      updatedAtIso: '2026-12-08T12:38:00-08:00',
      displayTime: 'Just now',
      stack: 'Flutter',
      workspaceId: activeWorkspaceId,
      messages: [],
    };
    setSessions((prev) => [nextSession, ...prev]);
    setActiveSessionId(newId);
    pushToast('Started a new session', 'info');
  }, [activeWorkspaceId, clearScheduledTimers, pushToast]);

  const handleRenameSession = useCallback((id: string, nextTitle: string) => {
    setSessions((prev) =>
      prev.map((s) => (s.id === id ? { ...s, title: nextTitle } : s)),
    );
  }, []);

  const handleTogglePin = useCallback((id: string) => {
    setSessions((prev) =>
      prev.map((s) => (s.id === id ? { ...s, pinned: !s.pinned } : s)),
    );
  }, []);

  const handleDeleteSession = useCallback(
    (id: string) => {
      setSessions((prev) => {
        const next = prev.filter((s) => s.id !== id);
        if (activeSessionId === id) {
          setActiveSessionId(next[0]?.id ?? null);
        }
        return next;
      });
      pushToast('Session deleted', 'info');
    },
    [activeSessionId, pushToast],
  );

  const handleStopGeneration = useCallback(() => {
    clearScheduledTimers();
    setIsStreaming(false);
    if (activePreset === 'streaming' || activePreset === 'tool-running') {
      setActivePreset('idle');
    }
    setSessions((prev) =>
      prev.map((s) =>
        s.id === activeSessionId
          ? {
              ...s,
              messages: s.messages.map((m) =>
                m.isStreaming
                  ? {
                      ...m,
                      isStreaming: false,
                      content: m.content
                        ? `${m.content}\n\n*(Generation stopped by user)*`
                        : '*(Generation stopped by user)*',
                      activities: m.activities?.map((a) =>
                        a.status === 'running' || a.status === 'queued'
                          ? { ...a, status: 'done', durationLabel: 'stopped' }
                          : a,
                      ),
                    }
                  : m,
              ),
            }
          : s,
      ),
    );
    pushToast('Stopped generation', 'warning');
  }, [activePreset, activeSessionId, clearScheduledTimers, pushToast]);

  // Simulate SSE AgentEvent stream (toolStart -> toolEnd -> token -> fileWritten)
  const handleSendPrompt = useCallback(
    (prompt: string, attachedContext: string[]) => {
      clearScheduledTimers();
      setActivePreset('idle');
      setEngineConnected(true);

      let targetSessionId = activeSessionId;
      if (!targetSessionId || !sessions.some((s) => s.id === targetSessionId)) {
        const createdId = `sess-${Date.now()}`;
        const derivedTitle =
          prompt.length > 42 ? `${prompt.slice(0, 42).trim()}...` : prompt;
        const created: SessionItem = {
          id: createdId,
          title: derivedTitle,
          updatedAtIso: '2026-12-08T12:38:00-08:00',
          displayTime: 'Just now',
          stack: 'Flutter',
          workspaceId: activeWorkspaceId,
          messages: [],
        };
        setSessions((prev) => [created, ...prev]);
        setActiveSessionId(createdId);
        targetSessionId = createdId;
      }

      const userMsgId = `u-${Date.now()}`;
      const assistantMsgId = `a-${Date.now() + 1}`;
      const wantsBlueprint = /blueprint|scaffold|phase|app/i.test(prompt);

      const userMessage: ChatMessage = {
        id: userMsgId,
        role: 'user',
        content: prompt,
        timestamp: 'Just now',
        attachedContext: attachedContext.length > 0 ? attachedContext : undefined,
      };

      const initialAssistant: ChatMessage = {
        id: assistantMsgId,
        role: 'assistant',
        content: '',
        timestamp: 'Just now',
        isStreaming: true,
        activitiesExpandedDefault: true,
        activities: [
          {
            id: `${assistantMsgId}-t1`,
            kind: 'rag',
            label: 'Searching Personal Codebase (Flutter)',
            status: 'running',
          },
          {
            id: `${assistantMsgId}-t2`,
            kind: 'read',
            label: 'Reading lib/core/theme/wafa_theme.dart',
            status: 'queued',
            filePath: 'lib/core/theme/wafa_theme.dart',
            workspaceId: 'ws-wafa-architect',
          },
          {
            id: `${assistantMsgId}-t3`,
            kind: 'write',
            label: 'Writing lib/features/shell/presentation/workspace_note.dart',
            status: 'queued',
            filePath: 'lib/features/shell/presentation/workspace_note.dart',
            workspaceId: 'ws-wafa-architect',
          },
        ],
      };

      setIsStreaming(true);
      setSessions((prev) =>
        prev.map((s) => {
          if (s.id !== targetSessionId) return s;
          const nextTitle =
            s.title === 'Untitled Architecture Session'
              ? prompt.slice(0, 44)
              : s.title;
          return {
            ...s,
            title: nextTitle,
            displayTime: 'Just now',
            messages: [...s.messages, userMessage, initialAssistant],
          };
        }),
      );

      const updateAssistant = (updater: (m: ChatMessage) => ChatMessage) => {
        setSessions((prev) =>
          prev.map((s) =>
            s.id === targetSessionId
              ? {
                  ...s,
                  messages: s.messages.map((m) =>
                    m.id === assistantMsgId ? updater(m) : m,
                  ),
                }
              : s,
          ),
        );
      };

      // Tool 1 completes, Tool 2 runs
      timersRef.current.push(
        window.setTimeout(() => {
          updateAssistant((m) => ({
            ...m,
            activities: m.activities?.map((a, i) =>
              i === 0
                ? { ...a, status: 'done', durationLabel: '0.8s' }
                : i === 1
                  ? { ...a, status: 'running' }
                  : a,
            ),
          }));
        }, 480),
      );

      // Tool 2 completes, Tool 3 writes file into workspace tree
      timersRef.current.push(
        window.setTimeout(() => {
          updateAssistant((m) => ({
            ...m,
            activities: m.activities?.map((a, i) =>
              i === 1
                ? { ...a, status: 'done', durationLabel: '0.4s' }
                : i === 2
                  ? { ...a, status: 'running' }
                  : a,
            ),
          }));
        }, 950),
      );

      const generatedFileContent = `import 'package:flutter/foundation.dart';

/// Generated by Wafa Architect AI in response to:
/// "${prompt.replace(/\n/g, ' ').slice(0, 90)}"
@immutable
class WorkspaceArchitectureNote {
  const WorkspaceArchitectureNote({
    required this.title,
    required this.verifiedAt,
    required this.checklist,
  });

  final String title;
  final DateTime verifiedAt;
  final List<String> checklist;
}
`;

      const fullReply = wantsBlueprint
        ? `I inspected \`wafa_architect_ai\` and prepared a 4-phase implementation plan aligned with your \`WafaColors\` and \`WafaMetrics\` tokens.

- **Zero hardcoded values**: every component resolves colors and typography from \`BuildContext\`.
- **Keyboard-first**: all navigation and blueprint actions map cleanly to macOS \`SingleActivator\` shortcuts.

Review the blueprint below and press **Cmd+Enter** when you are ready for me to scaffold the files.`
        : `I reviewed your workspace context and verified \`lib/core/theme/wafa_theme.dart\` against your Material 3 macOS guidelines.

### Findings & Generated Artifact

- **Theme isolation**: \`WafaColors\`, \`WafaMetrics\`, and \`WafaTypography\` cleanly separate visual tokens from widget build logic.
- **SSE readiness**: \`AgentEvent\` sealed subclasses cover \`thinking\`, \`toolStart\`, \`toolEnd\`, \`token\`, \`blueprint\`, \`fileWritten\`, and \`error\`.

I also wrote a structured note to \`lib/features/shell/presentation/workspace_note.dart\` — click the file badge above or **Open in Inspector** below to review it.

\`\`\`dart:lib/features/shell/presentation/workspace_note.dart
@immutable
class WorkspaceArchitectureNote {
  const WorkspaceArchitectureNote({
    required this.title,
    required this.verifiedAt,
    required this.checklist,
  });
}
\`\`\``;

      timersRef.current.push(
        window.setTimeout(() => {
          setWorkspaces((prev) =>
            prev.map((ws) =>
              ws.id === 'ws-wafa-architect'
                ? {
                    ...ws,
                    files: upsertFileInTree(
                      ws.files,
                      'lib/features/shell/presentation/workspace_note.dart',
                      generatedFileContent,
                      'dart',
                      'new',
                    ),
                  }
                : ws,
            ),
          );

          updateAssistant((m) => ({
            ...m,
            activitySummary: 'Used 3 tools in 1.9s',
            activities: m.activities?.map((a, i) =>
              i === 2 ? { ...a, status: 'done', durationLabel: '0.7s' } : a,
            ),
          }));

          // Stream tokens smoothly
          const chunks = fullReply.match(/.{1,18}/gs) ?? [fullReply];
          let acc = '';
          chunks.forEach((chunk, idx) => {
            const tId = window.setTimeout(() => {
              acc += chunk;
              const isLast = idx === chunks.length - 1;
              updateAssistant((m) => ({
                ...m,
                content: acc,
                isStreaming: !isLast,
                blueprint:
                  isLast && wantsBlueprint
                    ? {
                        ...INITIAL_BLUEPRINT,
                        id: `bp-${Date.now()}`,
                        status: 'Awaiting approval',
                      }
                    : m.blueprint,
              }));
              if (isLast) {
                setIsStreaming(false);
              }
            }, idx * 28);
            timersRef.current.push(tId);
          });
        }, 1450),
      );
    },
    [activeSessionId, activeWorkspaceId, clearScheduledTimers, sessions],
  );

  // Blueprint approval -> live phase execution
  const handleApproveBlueprint = useCallback(
    (blueprintId: string) => {
      if (activePreset === 'blueprint-approval') {
        setActivePreset('idle');
      }
      const mutateBp = (updater: (bp: BlueprintData) => BlueprintData) => {
        setSessions((prev) =>
          prev.map((s) => ({
            ...s,
            messages: s.messages.map((m) =>
              m.blueprint?.id === blueprintId
                ? { ...m, blueprint: updater(m.blueprint) }
                : m,
            ),
          })),
        );
      };

      mutateBp((bp) => ({
        ...bp,
        status: 'Building',
        phases: bp.phases.map((p) =>
          p.number === 3 ? { ...p, status: 'running' } : p,
        ),
      }));
      pushToast('Blueprint approved — building Phase 3 & Phase 4...', 'info');

      timersRef.current.push(
        window.setTimeout(() => {
          mutateBp((bp) => ({
            ...bp,
            phases: bp.phases.map((p) =>
              p.number === 3
                ? {
                    ...p,
                    status: 'done',
                    items: p.items.map((it) => ({ ...it, done: true })),
                  }
                : p.number === 4
                  ? { ...p, status: 'running' }
                  : p,
            ),
          }));
        }, 1100),
      );

      timersRef.current.push(
        window.setTimeout(() => {
          mutateBp((bp) => ({
            ...bp,
            status: 'Done',
            phases: bp.phases.map((p) => ({
              ...p,
              status: 'done',
              items: p.items.map((it) => ({ ...it, done: true })),
            })),
          }));
          pushToast('All 4 Blueprint phases built cleanly', 'success');
        }, 2300),
      );
    },
    [activePreset, pushToast],
  );

  const handleRequestRevision = useCallback(
    (blueprintId: string, feedback: string) => {
      setSessions((prev) =>
        prev.map((s) => ({
          ...s,
          messages: s.messages.map((m) =>
            m.blueprint?.id === blueprintId
              ? {
                  ...m,
                  blueprint: {
                    ...m.blueprint,
                    status: 'Draft',
                    revisionNote: feedback,
                  },
                }
              : m,
          ),
        })),
      );
      pushToast('Revision note attached to Blueprint', 'warning');
    },
    [pushToast],
  );

  const handleCopyPlan = useCallback(
    (blueprint: BlueprintData) => {
      const md = [
        `# ${blueprint.projectName}`,
        blueprint.summary,
        '',
        ...blueprint.phases.flatMap((p) => [
          `## Phase ${p.number}: ${p.title} (${p.fileCount} files)`,
          ...p.items.map((it) => `- [${it.done ? 'x' : ' '}] ${it.label}`),
          '',
        ]),
      ].join('\n');
      navigator.clipboard?.writeText(md).catch(() => {});
      pushToast('Blueprint markdown copied to clipboard', 'success');
    },
    [pushToast],
  );

  const handleSelectStatePreset = useCallback(
    (preset: AppStatePreset) => {
      clearScheduledTimers();
      setActivePreset(preset);
      setIsStreaming(preset === 'streaming' || preset === 'tool-running');
      setEngineConnected(preset !== 'engine-offline');

      if (preset === 'streaming') {
        handleSendPrompt(
          'Walk through the dark-mode contrast ratios and reduced-motion rules for Wafa Architect AI.',
          ['wafa_architect_ai'],
        );
        return;
      }

      if (preset === 'long-code') {
        setLayout((prev) => ({
          ...prev,
          rightOpen: true,
          rightWidth: Math.max(prev.rightWidth, 480),
          rightViewMode: 'code',
        }));
        handleOpenFile('ws-wafa-architect', 'lib/core/theme/wafa_theme.dart');
      } else if (preset === 'no-workspaces') {
        setLayout((prev) => ({
          ...prev,
          rightOpen: true,
          rightViewMode: 'split',
        }));
      } else if (preset === 'blueprint-approval') {
        setActiveSessionId(INITIAL_SESSIONS[0].id);
        setSessions((prev) =>
          prev.map((s) =>
            s.id === INITIAL_SESSIONS[0].id
              ? {
                  ...s,
                  messages: s.messages.map((m) =>
                    m.blueprint
                      ? { ...m, blueprint: INITIAL_BLUEPRINT }
                      : m,
                  ),
                }
              : s,
          ),
        );
      }

      pushToast(`Switched preview state: ${preset}`, 'info');
    },
    [clearScheduledTimers, handleOpenFile, handleSendPrompt, pushToast],
  );

  const handleRetryTool = useCallback(
    (_toolId: string) => {
      setActivePreset('idle');
      pushToast('Retried Tavily lookup — recovered cleanly', 'success');
    },
    [pushToast],
  );

  const handleRetryEngine = useCallback(() => {
    setEngineConnected(true);
    if (activePreset === 'engine-offline') {
      setActivePreset('idle');
    }
    pushToast(`Reconnected to Local Engine • ${modelContext.endpoint}`, 'success');
  }, [activePreset, modelContext.endpoint, pushToast]);

  // Global macOS Keyboard Shortcuts
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      const mod = e.metaKey || e.ctrlKey;

      if (mod && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setCommandPaletteOpen((o) => !o);
        return;
      }
      if (mod && e.key.toLowerCase() === 'n') {
        e.preventDefault();
        handleNewSession();
        return;
      }
      if (mod && e.key.toLowerCase() === 'b') {
        e.preventDefault();
        setLayout((prev) => ({ ...prev, leftOpen: !prev.leftOpen }));
        return;
      }
      if (mod && e.key === '\\') {
        e.preventDefault();
        setLayout((prev) => {
          const nextOpen = !prev.rightOpen;
          if (nextOpen) setSlideOverOpen(false);
          return { ...prev, rightOpen: nextOpen };
        });
        return;
      }
      if (mod && e.key.toLowerCase() === 'f') {
        e.preventDefault();
        if (!layout.leftOpen) {
          setLayout((prev) => ({ ...prev, leftOpen: true }));
        }
        window.setTimeout(() => searchInputRef.current?.focus(), 30);
        return;
      }
      if (mod && e.shiftKey && e.key.toLowerCase() === 'c') {
        const activeTab = openTabs.find((t) => t.path === activeTabPath);
        if (activeTab) {
          e.preventDefault();
          const ws = workspaces.find((w) => w.id === activeTab.workspaceId);
          const node = ws ? findFileByPath(ws.files, activeTab.path) : null;
          if (node?.content) {
            navigator.clipboard?.writeText(node.content).catch(() => {});
            pushToast(`Copied ${node.name} contents (Cmd+Shift+C)`, 'success');
          }
        }
        return;
      }
      if (mod && e.key === 'Enter') {
        const pendingBp = activeMessages.find(
          (m) => m.blueprint?.status === 'Awaiting approval',
        )?.blueprint;
        if (pendingBp) {
          e.preventDefault();
          handleApproveBlueprint(pendingBp.id);
        }
        return;
      }
      if (e.key === 'Escape') {
        if (commandPaletteOpen) {
          setCommandPaletteOpen(false);
        } else if (flutterKitOpen) {
          setFlutterKitOpen(false);
        } else if (settingsOpen) {
          setSettingsOpen(false);
        } else if (stateSwitcherOpen) {
          setStateSwitcherOpen(false);
        } else if (slideOverOpen) {
          setSlideOverOpen(false);
        } else if (isStreaming) {
          handleStopGeneration();
        }
      }
    };

    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [
    activeMessages,
    activeTabPath,
    commandPaletteOpen,
    flutterKitOpen,
    handleApproveBlueprint,
    handleNewSession,
    handleStopGeneration,
    isStreaming,
    layout.leftOpen,
    openTabs,
    pushToast,
    settingsOpen,
    slideOverOpen,
    stateSwitcherOpen,
    workspaces,
  ]);

  // Resizable Horizontal Dividers
  const startHorizontalResize = (side: 'left' | 'right') => (e: React.MouseEvent) => {
    e.preventDefault();
    const startX = e.clientX;
    const startWidth = side === 'left' ? layout.leftWidth : layout.rightWidth;

    const onMove = (ev: MouseEvent) => {
      const dx = ev.clientX - startX;
      setLayout((prev) =>
        clampLayout(
          {
            ...prev,
            leftWidth: side === 'left' ? startWidth + dx : prev.leftWidth,
            rightWidth: side === 'right' ? startWidth - dx : prev.rightWidth,
          },
          window.innerWidth,
        ),
      );
    };

    const onUp = () => {
      window.removeEventListener('mousemove', onMove);
      window.removeEventListener('mouseup', onUp);
    };

    window.addEventListener('mousemove', onMove);
    window.addEventListener('mouseup', onUp);
  };

  const paletteActions: PaletteActionItem[] = useMemo(
    () => [
      { id: 'new-session', label: 'New Session', shortcut: 'Cmd+N', description: 'Start a fresh architecture thread' },
      { id: 'toggle-sidebar', label: 'Toggle Session Sidebar', shortcut: 'Cmd+B' },
      { id: 'toggle-explorer', label: 'Toggle Workspace Explorer', shortcut: 'Cmd+\\' },
      { id: 'open-flutter-kit', label: 'Open Flutter Material 3 Dart Kit', description: 'View ThemeExtension, widgets, shell & pubspec.yaml' },
      { id: 'open-states', label: 'Switch Preview State (11 States)', description: 'Test streaming, error, offline, empty & skeleton views' },
      { id: 'open-settings', label: 'Open Settings & Shortcuts' },
    ],
    [],
  );

  const handleExecutePalette = useCallback(
    (result: CommandPaletteResult) => {
      if (result.category === 'Sessions') {
        setActivePreset('idle');
        setActiveSessionId(result.payload.sessionId);
        return;
      }
      if (result.category === 'Workspaces') {
        setActivePreset('idle');
        setActiveWorkspaceId(result.payload.workspaceId);
        setLayout((prev) => ({ ...prev, rightOpen: true }));
        return;
      }
      if (result.category === 'Files') {
        setActivePreset('idle');
        handleOpenFile(result.payload.workspaceId, result.payload.filePath);
        return;
      }
      switch (result.payload.actionId) {
        case 'new-session':
          handleNewSession();
          break;
        case 'toggle-sidebar':
          setLayout((prev) => ({ ...prev, leftOpen: !prev.leftOpen }));
          break;
        case 'toggle-explorer':
          setLayout((prev) => ({ ...prev, rightOpen: !prev.rightOpen }));
          break;
        case 'open-flutter-kit':
          setFlutterKitOpen(true);
          break;
        case 'open-states':
          setStateSwitcherOpen(true);
          break;
        case 'open-settings':
          setSettingsOpen(true);
          break;
      }
    },
    [handleNewSession, handleOpenFile],
  );

  return (
    <div className="flex h-screen w-screen flex-col overflow-hidden bg-[#121418] text-[#E4E1D8]">
      <TitleBar
        sessionTitle={activeSession?.title ?? 'New Session'}
        onRenameSession={(nextTitle) => {
          if (activeSession) handleRenameSession(activeSession.id, nextTitle);
        }}
        engineConnected={engineConnected}
        onRetryEngine={handleRetryEngine}
        modelContext={modelContext}
        onUpdateModelContext={(next) => {
          setModelContext(next);
          pushToast(`Context set to ${next.model} • ${next.stack}`, 'info');
        }}
        sidebarOpen={layout.leftOpen}
        onToggleSidebar={() =>
          setLayout((prev) => ({ ...prev, leftOpen: !prev.leftOpen }))
        }
        explorerOpen={layout.rightOpen}
        onToggleExplorer={() =>
          setLayout((prev) => {
            const nextOpen = !prev.rightOpen;
            if (nextOpen) setSlideOverOpen(false);
            return { ...prev, rightOpen: nextOpen };
          })
        }
        onNewSession={handleNewSession}
        onOpenCommandPalette={() => setCommandPaletteOpen(true)}
      />

      {/* Three Resizable Panes */}
      <div className="flex min-h-0 flex-1 overflow-hidden">
        {layout.leftOpen && (
          <>
            <LeftSidebar
              width={layout.leftWidth}
              sessions={visibleSessions}
              activeSessionId={activeSession?.id ?? null}
              searchQuery={sessionSearch}
              onSearchChange={setSessionSearch}
              searchInputRef={searchInputRef}
              onSelectSession={(id) => {
                setActivePreset('idle');
                setActiveSessionId(id);
              }}
              onNewSession={handleNewSession}
              onTogglePin={handleTogglePin}
              onRenameSession={handleRenameSession}
              onDeleteSession={handleDeleteSession}
              onOpenSettings={() => setSettingsOpen(true)}
              onOpenFlutterKit={() => setFlutterKitOpen(true)}
              activePreset={activePreset}
              onToggleStateSwitcher={() => setStateSwitcherOpen((o) => !o)}
              isLoading={isLoadingPreset}
            />
            <div
              role="separator"
              aria-orientation="vertical"
              aria-label="Resize left sidebar"
              onMouseDown={startHorizontalResize('left')}
              className="w-[3px] shrink-0 cursor-col-resize bg-transparent transition-colors hover:bg-[#7CB4E6]/50"
            />
          </>
        )}

        <ChatCanvas
          messages={activeMessages}
          isStreaming={isStreaming}
          isLoading={isLoadingPreset}
          engineConnected={engineConnected}
          workspaces={visibleWorkspaces}
          activeWorkspaceId={activeWorkspaceId}
          onSendPrompt={handleSendPrompt}
          onStopGeneration={handleStopGeneration}
          onApproveBlueprint={handleApproveBlueprint}
          onRequestRevision={handleRequestRevision}
          onCopyPlan={handleCopyPlan}
          onOpenFile={handleOpenFile}
          onRetryTool={handleRetryTool}
          onRetryEngine={handleRetryEngine}
          onToast={pushToast}
        />

        {layout.rightOpen && (
          <>
            <div
              role="separator"
              aria-orientation="vertical"
              aria-label="Resize workspace explorer"
              onMouseDown={startHorizontalResize('right')}
              className="w-[3px] shrink-0 cursor-col-resize bg-transparent transition-colors hover:bg-[#7CB4E6]/50"
            />
            <RightPanel
              width={layout.rightWidth}
              viewMode={layout.rightViewMode}
              onChangeViewMode={(mode) =>
                setLayout((prev) => ({ ...prev, rightViewMode: mode }))
              }
              splitRatio={layout.rightSplitRatio}
              onChangeSplitRatio={(ratio) =>
                setLayout((prev) => ({ ...prev, rightSplitRatio: ratio }))
              }
              workspaces={visibleWorkspaces}
              activeWorkspaceId={activeWorkspaceId}
              onSelectWorkspace={(id) => setActiveWorkspaceId(id)}
              openTabs={visibleTabs}
              activeTabPath={activeTabPath}
              onOpenFile={handleOpenFile}
              onSelectTab={(path) => setActiveTabPath(path)}
              onCloseTab={handleCloseTab}
              wrapLines={wrapLines}
              onToggleWrapLines={() => setWrapLines((w) => !w)}
              fontSize={codeFontSize}
              onChangeFontSize={(delta) =>
                setCodeFontSize((s) => Math.min(18, Math.max(11, s + delta)))
              }
              onRefreshWorkspace={() =>
                pushToast('Refreshed workspace file index', 'info')
              }
              onScaffoldFirstWorkspace={() => {
                setActivePreset('idle');
                pushToast('Loaded wafa_architect_ai workspace', 'success');
              }}
              onToast={pushToast}
              isLoading={isLoadingPreset}
            />
          </>
        )}
      </div>

      {/* Overlays, Modals & Drawers */}
      <SlideOverInspectorDrawer
        open={slideOverOpen && !layout.rightOpen}
        onClose={() => setSlideOverOpen(false)}
        workspaces={visibleWorkspaces}
        openTabs={visibleTabs}
        activeTabPath={activeTabPath}
        onSelectTab={(path) => setActiveTabPath(path)}
        onCloseTab={handleCloseTab}
        wrapLines={wrapLines}
        onToggleWrapLines={() => setWrapLines((w) => !w)}
        fontSize={codeFontSize}
        onChangeFontSize={(delta) =>
          setCodeFontSize((s) => Math.min(18, Math.max(11, s + delta)))
        }
        onToast={pushToast}
      />

      <CommandPalette
        open={commandPaletteOpen}
        onClose={() => setCommandPaletteOpen(false)}
        sessions={visibleSessions}
        workspaces={visibleWorkspaces}
        actions={paletteActions}
        onExecute={handleExecutePalette}
      />

      <StateSwitcherPopover
        open={stateSwitcherOpen}
        activePreset={activePreset}
        onSelectPreset={handleSelectStatePreset}
        onClose={() => setStateSwitcherOpen(false)}
      />

      <SettingsModal
        open={settingsOpen}
        onClose={() => setSettingsOpen(false)}
        modelContext={modelContext}
        onUpdateModelContext={(next) => {
          setModelContext(next);
          pushToast(`Saved endpoint: ${next.endpoint}`, 'success');
        }}
      />

      <FlutterDeliverablesModal
        open={flutterKitOpen}
        onClose={() => setFlutterKitOpen(false)}
        onOpenInInspector={(filePath) => {
          setActivePreset('idle');
          handleOpenFile('ws-wafa-architect', filePath);
        }}
        onToast={pushToast}
      />

      <WafaToastStack
        toasts={toasts}
        onDismiss={(id) =>
          setToasts((prev) => prev.filter((t) => t.id !== id))
        }
      />
    </div>
  );
}
