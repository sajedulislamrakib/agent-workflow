import React, { useEffect, useRef, useState } from 'react';
import {
  Check,
  ChevronDown,
  Command,
  PanelLeft,
  PanelRight,
  Plus,
  Sparkles,
} from 'lucide-react';
import type { ModelContextConfig } from '../types/wafa';
import { MODEL_OPTIONS, STACK_OPTIONS } from '../data/mockData';
import { WafaButton, WafaStatusPill } from './ui/Primitives';

interface TitleBarProps {
  sessionTitle: string;
  onRenameSession: (nextTitle: string) => void;
  engineConnected: boolean;
  onRetryEngine: () => void;
  modelContext: ModelContextConfig;
  onUpdateModelContext: (next: ModelContextConfig) => void;
  sidebarOpen: boolean;
  onToggleSidebar: () => void;
  explorerOpen: boolean;
  onToggleExplorer: () => void;
  onNewSession: () => void;
  onOpenCommandPalette: () => void;
}

export function TitleBar({
  sessionTitle,
  onRenameSession,
  engineConnected,
  onRetryEngine,
  modelContext,
  onUpdateModelContext,
  sidebarOpen,
  onToggleSidebar,
  explorerOpen,
  onToggleExplorer,
  onNewSession,
  onOpenCommandPalette,
}: TitleBarProps) {
  const [editingTitle, setEditingTitle] = useState(false);
  const [draftTitle, setDraftTitle] = useState(sessionTitle);
  const [contextMenuOpen, setContextMenuOpen] = useState(false);
  const titleInputRef = useRef<HTMLInputElement>(null);
  const popoverRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    setDraftTitle(sessionTitle);
  }, [sessionTitle]);

  useEffect(() => {
    if (editingTitle) {
      titleInputRef.current?.focus();
      titleInputRef.current?.select();
    }
  }, [editingTitle]);

  useEffect(() => {
    if (!contextMenuOpen) return;
    const handleOutside = (e: MouseEvent) => {
      if (popoverRef.current && !popoverRef.current.contains(e.target as Node)) {
        setContextMenuOpen(false);
      }
    };
    document.addEventListener('mousedown', handleOutside);
    return () => document.removeEventListener('mousedown', handleOutside);
  }, [contextMenuOpen]);

  const commitTitle = () => {
    const cleaned = draftTitle.trim();
    if (cleaned && cleaned !== sessionTitle) {
      onRenameSession(cleaned);
    } else {
      setDraftTitle(sessionTitle);
    }
    setEditingTitle(false);
  };

  return (
    <header className="flex h-12 shrink-0 items-center justify-between gap-3 border-b border-[#252A34] bg-[#121418] px-3.5 select-none">
      {/* Left: macOS Traffic Lights + Sidebar Toggle + Editable Session Title */}
      <div className="flex min-w-0 items-center gap-2.5">
        <div
          className="flex items-center gap-2 pr-1.5"
          aria-label="macOS window controls"
        >
          <span className="h-3 w-3 rounded-full bg-[#D98B80]/80 border border-[#D98B80]/40" />
          <span className="h-3 w-3 rounded-full bg-[#E3B766]/80 border border-[#E3B766]/40" />
          <span className="h-3 w-3 rounded-full bg-[#8DBE9B]/80 border border-[#8DBE9B]/40" />
        </div>

        <WafaButton
          variant="icon"
          onClick={onToggleSidebar}
          aria-label={sidebarOpen ? 'Hide Sidebar' : 'Show Sidebar'}
          aria-pressed={sidebarOpen}
          title="Toggle Sidebar"
          shortcut="Cmd+B"
          className={sidebarOpen ? 'text-[#E4E1D8] bg-[#1E222A]' : ''}
        >
          <PanelLeft className="h-4 w-4" strokeWidth={1.5} />
        </WafaButton>

        <div className="h-4 w-px bg-[#252A34]" aria-hidden="true" />

        {editingTitle ? (
          <input
            ref={titleInputRef}
            type="text"
            value={draftTitle}
            onChange={(e) => setDraftTitle(e.target.value)}
            onBlur={commitTitle}
            onKeyDown={(e) => {
              if (e.key === 'Enter') commitTitle();
              if (e.key === 'Escape') {
                setDraftTitle(sessionTitle);
                setEditingTitle(false);
              }
            }}
            aria-label="Session title"
            className="h-7 w-[240px] rounded-[6px] border border-[#7CB4E6] bg-[#1E222A] px-2 text-[13px] font-medium text-[#E4E1D8] outline-none"
          />
        ) : (
          <button
            type="button"
            onClick={() => setEditingTitle(true)}
            title="Click to rename session"
            className="max-w-[260px] truncate rounded-[6px] px-2 py-1 text-left text-[13px] font-medium text-[#E4E1D8] transition-colors hover:bg-[#232833]"
          >
            {sessionTitle}
          </button>
        )}
      </div>

      {/* Center / Right-center: Connection Pill & Context Pill */}
      <div className="flex items-center gap-2 shrink-0">
        <WafaStatusPill
          connected={engineConnected}
          label={
            engineConnected
              ? `Connected to Local Engine • ${modelContext.endpoint}`
              : 'Engine offline'
          }
          onRetry={onRetryEngine}
        />

        {/* Context Popover Trigger */}
        <div className="relative" ref={popoverRef}>
          <button
            type="button"
            onClick={() => setContextMenuOpen((o) => !o)}
            aria-expanded={contextMenuOpen}
            aria-haspopup="dialog"
            title="Switch model or workspace stack"
            className="inline-flex items-center gap-1.5 whitespace-nowrap rounded-[6px] border border-[#252A34] bg-[#181B20] px-2.5 py-1 text-[11px] font-medium text-[#A8A59B] transition-colors hover:border-[#343B48] hover:bg-[#232833] hover:text-[#E4E1D8]"
          >
            <Sparkles className="h-3.5 w-3.5 text-[#7CB4E6]" strokeWidth={1.5} />
            <span>
              {modelContext.model.split(' ')[0]} • {modelContext.stack}
            </span>
            <ChevronDown className="h-3 w-3 text-[#6F7480]" strokeWidth={1.5} />
          </button>

          {contextMenuOpen && (
            <div
              role="dialog"
              aria-label="Model and stack configuration"
              style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
              className="absolute right-0 top-full z-40 mt-2 w-[280px] rounded-[10px] border border-[#343B48] bg-[#1E222A] p-3"
            >
              <p className="mb-1.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
                Reasoning Model
              </p>
              <div className="mb-3 flex flex-col gap-0.5">
                {MODEL_OPTIONS.map((model) => {
                  const selected = modelContext.model === model;
                  return (
                    <button
                      key={model}
                      type="button"
                      onClick={() =>
                        onUpdateModelContext({ ...modelContext, model })
                      }
                      className={`flex items-center justify-between rounded-[6px] px-2 py-1.5 text-left text-[12px] transition-colors ${
                        selected
                          ? 'bg-[#28303D] text-[#E4E1D8]'
                          : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
                      }`}
                    >
                      <span>{model}</span>
                      {selected && (
                        <Check className="h-3.5 w-3.5 text-[#7CB4E6]" strokeWidth={1.5} />
                      )}
                    </button>
                  );
                })}
              </div>

              <div className="my-2 h-px bg-[#252A34]" />

              <p className="mb-1.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
                Target Stack Context
              </p>
              <div className="flex flex-col gap-0.5">
                {STACK_OPTIONS.map((stack) => {
                  const selected = modelContext.stack === stack;
                  return (
                    <button
                      key={stack}
                      type="button"
                      onClick={() => {
                        onUpdateModelContext({ ...modelContext, stack });
                        setContextMenuOpen(false);
                      }}
                      className={`flex items-center justify-between rounded-[6px] px-2 py-1.5 text-left text-[12px] transition-colors ${
                        selected
                          ? 'bg-[#28303D] text-[#E4E1D8]'
                          : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
                      }`}
                    >
                      <span>{stack}</span>
                      {selected && (
                        <Check className="h-3.5 w-3.5 text-[#7CB4E6]" strokeWidth={1.5} />
                      )}
                    </button>
                  );
                })}
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Right: Command Palette Icon, New Session Primary, Explorer Toggle */}
      <div className="flex items-center gap-1.5 shrink-0">
        <WafaButton
          variant="icon"
          onClick={onOpenCommandPalette}
          aria-label="Open Command Palette"
          title="Command Palette"
          shortcut="Cmd+K"
        >
          <Command className="h-4 w-4" strokeWidth={1.5} />
        </WafaButton>

        <WafaButton
          variant="primary"
          compact
          onClick={onNewSession}
          title="New Session"
          shortcut="Cmd+N"
        >
          <Plus className="h-3.5 w-3.5" strokeWidth={1.75} />
          <span>New Session</span>
        </WafaButton>

        <WafaButton
          variant="icon"
          onClick={onToggleExplorer}
          aria-label={explorerOpen ? 'Hide Workspace Explorer' : 'Show Workspace Explorer'}
          aria-pressed={explorerOpen}
          title="Toggle Explorer"
          shortcut="Cmd+\\"
          className={explorerOpen ? 'text-[#E4E1D8] bg-[#1E222A]' : ''}
        >
          <PanelRight className="h-4 w-4" strokeWidth={1.5} />
        </WafaButton>
      </div>
    </header>
  );
}
