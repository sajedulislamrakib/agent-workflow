import React, { useState } from 'react';
import {
  Check,
  Code2,
  Copy,
  Download,
  ExternalLink,
  SlidersHorizontal,
  X,
} from 'lucide-react';
import type {
  AppStatePreset,
  ModelContextConfig,
  OpenFileTab,
  WorkspaceProject,
} from '../types/wafa';
import {
  FLUTTER_COMPONENT_HIERARCHY,
  FLUTTER_DELIVERABLE_FILES,
  FLUTTER_DESIGN_RATIONALE,
} from '../data/flutterDeliverables';
import { STATE_PRESET_META } from '../data/mockData';
import { HighlightedCodeLines } from './CodeBlock';
import { CodeInspectorBody } from './RightPanel';
import { WafaButton, WafaChip } from './ui/Primitives';

/* 1. 560px Slide-Over Inspector Drawer (when right panel is collapsed) */
export function SlideOverInspectorDrawer({
  open,
  onClose,
  workspaces,
  openTabs,
  activeTabPath,
  onSelectTab,
  onCloseTab,
  wrapLines,
  onToggleWrapLines,
  fontSize,
  onChangeFontSize,
  onToast,
}: {
  open: boolean;
  onClose: () => void;
  workspaces: WorkspaceProject[];
  openTabs: OpenFileTab[];
  activeTabPath: string | null;
  onSelectTab: (path: string) => void;
  onCloseTab: (path: string) => void;
  wrapLines: boolean;
  onToggleWrapLines: () => void;
  fontSize: number;
  onChangeFontSize: (delta: number) => void;
  onToast: (message: string, tone?: 'info' | 'success' | 'warning' | 'error') => void;
}) {
  if (!open) return null;

  return (
    <div
      className="fixed inset-0 top-12 z-40 flex justify-end bg-[#121418]/45"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div
        role="dialog"
        aria-label="Slide-over Code Inspector"
        style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
        className="flex h-full w-full max-w-[560px] flex-col border-l border-[#343B48] bg-[#181B20]"
      >
        <div className="flex h-10 shrink-0 items-center justify-between border-b border-[#252A34] px-3">
          <span className="text-[11px] font-semibold uppercase tracking-[0.06em] text-[#A8A59B]">
            Quick Inspector Drawer · 560px
          </span>
          <WafaButton
            variant="icon"
            onClick={onClose}
            aria-label="Close slide-over inspector"
            title="Close drawer (Esc)"
            className="h-7 w-7"
          >
            <X className="h-4 w-4" strokeWidth={1.5} />
          </WafaButton>
        </div>

        <div className="flex-1 overflow-hidden">
          <CodeInspectorBody
            workspaces={workspaces}
            openTabs={openTabs}
            activeTabPath={activeTabPath}
            onSelectTab={onSelectTab}
            onCloseTab={onCloseTab}
            wrapLines={wrapLines}
            onToggleWrapLines={onToggleWrapLines}
            fontSize={fontSize}
            onChangeFontSize={onChangeFontSize}
            onCopyCode={(code, name) => {
              navigator.clipboard?.writeText(code).catch(() => {});
              onToast(`Copied ${name} to clipboard`, 'success');
            }}
            onOpenInVsCode={(path) =>
              onToast(`Opened ${path} in Visual Studio Code`, 'info')
            }
          />
        </div>
      </div>
    </div>
  );
}

/* 2. State Switcher Popover (all 11 requested visual states) */
export function StateSwitcherPopover({
  open,
  activePreset,
  onSelectPreset,
  onClose,
}: {
  open: boolean;
  activePreset: AppStatePreset;
  onSelectPreset: (preset: AppStatePreset) => void;
  onClose: () => void;
}) {
  if (!open) return null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-end justify-start p-4 sm:items-end"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div
        role="dialog"
        aria-label="UI State Preview Switcher"
        style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
        className="mb-10 ml-2 w-[340px] overflow-hidden rounded-[12px] border border-[#343B48] bg-[#1E222A]"
      >
        <div className="flex items-center justify-between border-b border-[#252A34] px-3.5 py-2.5">
          <div className="flex items-center gap-2">
            <SlidersHorizontal className="h-3.5 w-3.5 text-[#7CB4E6]" strokeWidth={1.5} />
            <span className="text-[12px] font-semibold text-[#E4E1D8]">
              State Preview Switcher (11 States)
            </span>
          </div>
          <WafaButton
            variant="icon"
            onClick={onClose}
            aria-label="Close state switcher"
            className="h-6 w-6"
          >
            <X className="h-3.5 w-3.5" strokeWidth={1.5} />
          </WafaButton>
        </div>

        <div className="max-h-[420px] overflow-y-auto p-1.5 space-y-0.5">
          {STATE_PRESET_META.map((item) => {
            const selected = item.id === activePreset;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => {
                  onSelectPreset(item.id);
                  onClose();
                }}
                className={`flex w-full items-start justify-between gap-2 rounded-[6px] px-2.5 py-2 text-left transition-colors ${
                  selected
                    ? 'bg-[#28303D] text-[#E4E1D8]'
                    : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
                }`}
              >
                <div className="min-w-0">
                  <p className="text-[12px] font-medium text-[#E4E1D8]">
                    {item.label}
                  </p>
                  <p className="text-[11px] text-[#6F7480] leading-[1.4]">
                    {item.description}
                  </p>
                </div>
                {selected && (
                  <Check className="mt-0.5 h-3.5 w-3.5 shrink-0 text-[#7CB4E6]" strokeWidth={1.75} />
                )}
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
}

/* 3. Settings Modal */
export function SettingsModal({
  open,
  onClose,
  modelContext,
  onUpdateModelContext,
}: {
  open: boolean;
  onClose: () => void;
  modelContext: ModelContextConfig;
  onUpdateModelContext: (next: ModelContextConfig) => void;
}) {
  const [endpointDraft, setEndpointDraft] = useState(modelContext.endpoint);

  if (!open) return null;

  const shortcuts = [
    { key: 'Cmd+N', desc: 'New session' },
    { key: 'Cmd+K', desc: 'Open Command Palette' },
    { key: 'Cmd+B', desc: 'Toggle left session sidebar' },
    { key: 'Cmd+\\', desc: 'Toggle right workspace explorer' },
    { key: 'Cmd+F', desc: 'Focus session history search' },
    { key: 'Cmd+Enter', desc: 'Approve active Blueprint' },
    { key: 'Esc', desc: 'Stop generation or close modal' },
    { key: 'Cmd+Shift+C', desc: 'Copy active file contents' },
  ];

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-[#121418]/70 p-4 backdrop-blur-[2px]"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-label="Wafa Architect AI Settings"
        style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
        className="w-full max-w-[500px] overflow-hidden rounded-[14px] border border-[#343B48] bg-[#1E222A]"
      >
        <div className="flex items-center justify-between border-b border-[#252A34] px-4 py-3">
          <h2 className="text-[14px] font-semibold text-[#E4E1D8]">
            Settings &amp; Keyboard Reference
          </h2>
          <WafaButton variant="icon" onClick={onClose} aria-label="Close settings">
            <X className="h-4 w-4" strokeWidth={1.5} />
          </WafaButton>
        </div>

        <div className="space-y-5 p-4">
          <div>
            <label
              htmlFor="engine-endpoint"
              className="mb-1.5 block text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]"
            >
              Local Node.js + LangGraph SSE Endpoint
            </label>
            <div className="flex gap-2">
              <input
                id="engine-endpoint"
                type="text"
                value={endpointDraft}
                onChange={(e) => setEndpointDraft(e.target.value)}
                className="h-8 flex-1 rounded-[8px] border border-[#343B48] bg-[#181B20] px-3 font-code text-[12px] text-[#E4E1D8] focus:border-[#7CB4E6] focus:outline-none"
              />
              <WafaButton
                variant="primary"
                compact
                onClick={() => {
                  onUpdateModelContext({
                    ...modelContext,
                    endpoint: endpointDraft.trim() || 'localhost:3333',
                  });
                  onClose();
                }}
              >
                Save
              </WafaButton>
            </div>
          </div>

          <div>
            <p className="mb-2 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
              Keyboard-First Shortcuts
            </p>
            <div className="grid grid-cols-2 gap-1.5">
              {shortcuts.map((s) => (
                <div
                  key={s.key}
                  className="flex items-center justify-between rounded-[6px] border border-[#252A34] bg-[#181B20] px-2.5 py-1.5 text-[12px]"
                >
                  <span className="text-[#A8A59B]">{s.desc}</span>
                  <kbd className="rounded-[4px] border border-[#343B48] bg-[#1E222A] px-1.5 py-0.5 font-code text-[11px] text-[#E4E1D8]">
                    {s.key}
                  </kbd>
                </div>
              ))}
            </div>
          </div>

          <div className="flex items-center justify-between border-t border-[#252A34] pt-3 text-[11px] text-[#6F7480]">
            <span>Wafa Architect AI · Wafa Tech Lab</span>
            <span className="tabular-nums">macOS Desktop Build v1.4.2</span>
          </div>
        </div>
      </div>
    </div>
  );
}

/* 4. Complete Flutter Material 3 Deliverables Modal */
export function FlutterDeliverablesModal({
  open,
  onClose,
  onOpenInInspector,
  onToast,
}: {
  open: boolean;
  onClose: () => void;
  onOpenInInspector: (filePath: string) => void;
  onToast: (message: string, tone?: 'info' | 'success' | 'warning' | 'error') => void;
}) {
  const [activeTab, setActiveTab] = useState<'overview' | string>('overview');

  if (!open) return null;

  const selectedFile = FLUTTER_DELIVERABLE_FILES.find((f) => f.id === activeTab);

  const handleDownloadBundle = () => {
    const bundle = [
      '# WAFA ARCHITECT AI — FLUTTER MATERIAL 3 DELIVERABLES',
      '',
      '## 1. DESIGN RATIONALE',
      FLUTTER_DESIGN_RATIONALE,
      '',
      '## 3. COMPONENT HIERARCHY TREE',
      FLUTTER_COMPONENT_HIERARCHY,
      '',
      ...FLUTTER_DELIVERABLE_FILES.flatMap((f) => [
        `// ============================================================================`,
        `// ${f.section} — ${f.path}`,
        `// ============================================================================`,
        f.content,
        '',
      ]),
    ].join('\n');

    const blob = new Blob([bundle], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'wafa_architect_ai_flutter_kit.txt';
    a.click();
    URL.revokeObjectURL(url);
    onToast('Downloaded complete Flutter Material 3 Dart kit', 'success');
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-[#121418]/75 p-6 backdrop-blur-[2px]"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-label="Flutter Material 3 Complete Deliverables"
        style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
        className="flex h-[82vh] w-full max-w-[1040px] flex-col overflow-hidden rounded-[14px] border border-[#343B48] bg-[#181B20]"
      >
        <div className="flex shrink-0 items-center justify-between border-b border-[#252A34] bg-[#1E222A] px-4 py-3">
          <div className="flex items-center gap-2.5">
            <Code2 className="h-4 w-4 text-[#7CB4E6]" strokeWidth={1.5} />
            <h2 className="text-[14px] font-semibold text-[#E4E1D8]">
              Flutter (Material 3) Deliverables · Wafa Architect AI
            </h2>
            <WafaChip label="Dart 3.5+ Null-Safe" tone="sky" />
          </div>
          <div className="flex items-center gap-2">
            <WafaButton variant="secondary" compact onClick={handleDownloadBundle}>
              <Download className="h-3.5 w-3.5" strokeWidth={1.5} />
              <span>Export All</span>
            </WafaButton>
            <WafaButton variant="icon" onClick={onClose} aria-label="Close Flutter deliverables">
              <X className="h-4 w-4" strokeWidth={1.5} />
            </WafaButton>
          </div>
        </div>

        <div className="flex flex-1 overflow-hidden">
          {/* Left File Navigation */}
          <nav className="w-[260px] shrink-0 overflow-y-auto border-r border-[#252A34] bg-[#181B20] p-2 space-y-1">
            <button
              type="button"
              onClick={() => setActiveTab('overview')}
              className={`w-full rounded-[6px] px-2.5 py-2 text-left text-[12px] transition-colors ${
                activeTab === 'overview'
                  ? 'bg-[#28303D] text-[#E4E1D8] font-medium'
                  : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
              }`}
            >
              <div>1 &amp; 3. Rationale &amp; Widget Tree</div>
              <div className="text-[11px] text-[#6F7480]">Architecture overview</div>
            </button>

            <div className="pt-2 pb-1 px-2 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
              Dart Source Files
            </div>
            {FLUTTER_DELIVERABLE_FILES.map((file) => {
              const selected = activeTab === file.id;
              return (
                <button
                  key={file.id}
                  type="button"
                  onClick={() => setActiveTab(file.id)}
                  className={`w-full rounded-[6px] px-2.5 py-2 text-left text-[12px] transition-colors ${
                    selected
                      ? 'bg-[#28303D] text-[#E4E1D8]'
                      : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
                  }`}
                >
                  <div className="truncate font-medium">{file.title}</div>
                  <div className="truncate font-code text-[11px] text-[#6F7480]">
                    {file.path}
                  </div>
                </button>
              );
            })}
          </nav>

          {/* Right Content Pane */}
          <div className="flex-1 overflow-y-auto bg-[#121418] p-5">
            {activeTab === 'overview' ? (
              <div className="max-w-[720px] space-y-6">
                <section>
                  <h3 className="mb-2 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#7CB4E6]">
                    1. Design Rationale
                  </h3>
                  <div className="rounded-[10px] border border-[#252A34] bg-[#181B20] p-4 text-[13.5px] leading-[1.65] text-[#E4E1D8] whitespace-pre-line">
                    {FLUTTER_DESIGN_RATIONALE}
                  </div>
                </section>

                <section>
                  <h3 className="mb-2 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#7CB4E6]">
                    3. Component Hierarchy Tree
                  </h3>
                  <div className="overflow-x-auto rounded-[10px] border border-[#252A34] bg-[#181B20] p-4">
                    <pre className="font-code text-[12.5px] leading-[1.6] text-[#E4E1D8]">
                      {FLUTTER_COMPONENT_HIERARCHY}
                    </pre>
                  </div>
                </section>
              </div>
            ) : selectedFile ? (
              <div className="space-y-3">
                <div className="flex flex-wrap items-center justify-between gap-2 border-b border-[#252A34] pb-3">
                  <div>
                    <p className="text-[11px] font-semibold uppercase tracking-[0.06em] text-[#7CB4E6]">
                      {selectedFile.section}
                    </p>
                    <h3 className="font-code text-[14px] font-medium text-[#E4E1D8]">
                      {selectedFile.path}
                    </h3>
                    <p className="mt-0.5 text-[12px] text-[#A8A59B]">
                      {selectedFile.summary}
                    </p>
                  </div>
                  <div className="flex items-center gap-1.5">
                    <WafaButton
                      variant="secondary"
                      compact
                      onClick={() => {
                        navigator.clipboard?.writeText(selectedFile.content).catch(() => {});
                        onToast(`Copied ${selectedFile.path}`, 'success');
                      }}
                    >
                      <Copy className="h-3.5 w-3.5" strokeWidth={1.5} />
                      <span>Copy Dart</span>
                    </WafaButton>
                    <WafaButton
                      variant="primary"
                      compact
                      onClick={() => {
                        onOpenInInspector(selectedFile.path);
                        onClose();
                      }}
                    >
                      <ExternalLink className="h-3.5 w-3.5" strokeWidth={1.5} />
                      <span>Inspect in Workspace</span>
                    </WafaButton>
                  </div>
                </div>

                <div className="overflow-x-auto rounded-[10px] border border-[#252A34] bg-[#181B20] p-3">
                  <HighlightedCodeLines
                    code={selectedFile.content}
                    language={selectedFile.language}
                    showLineNumbers
                  />
                </div>
              </div>
            ) : null}
          </div>
        </div>
      </div>
    </div>
  );
}
