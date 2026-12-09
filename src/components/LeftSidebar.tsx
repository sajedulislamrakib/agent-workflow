import React, { useMemo, useState } from 'react';
import {
  Code2,
  MessageSquarePlus,
  Pencil,
  Pin,
  Search,
  Settings,
  SlidersHorizontal,
  Trash2,
  X,
} from 'lucide-react';
import type { AppStatePreset, SessionItem } from '../types/wafa';
import { groupAndFilterSessions } from '../utils/workspaceLogic';
import {
  SkeletonLine,
  WafaButton,
  WafaChip,
  WafaEmptyState,
} from './ui/Primitives';

interface LeftSidebarProps {
  width: number;
  sessions: SessionItem[];
  activeSessionId: string | null;
  searchQuery: string;
  onSearchChange: (q: string) => void;
  searchInputRef: React.RefObject<HTMLInputElement | null>;
  onSelectSession: (id: string) => void;
  onNewSession: () => void;
  onTogglePin: (id: string) => void;
  onRenameSession: (id: string, title: string) => void;
  onDeleteSession: (id: string) => void;
  onOpenSettings: () => void;
  onOpenFlutterKit: () => void;
  activePreset: AppStatePreset;
  onToggleStateSwitcher: () => void;
  isLoading: boolean;
}

export function LeftSidebar({
  width,
  sessions,
  activeSessionId,
  searchQuery,
  onSearchChange,
  searchInputRef,
  onSelectSession,
  onNewSession,
  onTogglePin,
  onRenameSession,
  onDeleteSession,
  onOpenSettings,
  onOpenFlutterKit,
  activePreset,
  onToggleStateSwitcher,
  isLoading,
}: LeftSidebarProps) {
  const [renamingId, setRenamingId] = useState<string | null>(null);
  const [renameDraft, setRenameDraft] = useState('');

  // Anchor reference date to Dec 8, 2026 UTC so all 4 buckets stay deterministic
  const groups = useMemo(
    () =>
      groupAndFilterSessions(
        sessions,
        searchQuery,
        new Date('2026-12-08T14:00:00Z').getTime(),
      ),
    [sessions, searchQuery],
  );

  const commitInlineRename = (id: string) => {
    const cleaned = renameDraft.trim();
    if (cleaned) {
      onRenameSession(id, cleaned);
    }
    setRenamingId(null);
  };

  return (
    <aside
      aria-label="Session History"
      style={{ width }}
      className="flex h-full shrink-0 flex-col border-r border-[#252A34] bg-[#181B20]"
    >
      {/* Search Field */}
      <div className="p-3 pb-2">
        <div className="relative flex items-center">
          <Search
            className="pointer-events-none absolute left-2.5 h-3.5 w-3.5 text-[#6F7480]"
            strokeWidth={1.5}
          />
          <input
            ref={searchInputRef}
            type="search"
            value={searchQuery}
            onChange={(e) => onSearchChange(e.target.value)}
            placeholder="Search discussions"
            aria-label="Search discussions"
            title="Search discussions (Cmd+F)"
            className="h-8 w-full rounded-[8px] border border-[#252A34] bg-[#1E222A] pl-8 pr-7 text-[12px] text-[#E4E1D8] placeholder:text-[#6F7480] transition-colors focus:border-[#7CB4E6] focus:outline-none"
          />
          {searchQuery && (
            <button
              type="button"
              onClick={() => onSearchChange('')}
              aria-label="Clear search"
              className="absolute right-2 rounded p-0.5 text-[#6F7480] hover:text-[#E4E1D8]"
            >
              <X className="h-3 w-3" strokeWidth={1.5} />
            </button>
          )}
        </div>
      </div>

      {/* Session List */}
      <div className="flex-1 overflow-y-auto px-2 py-1">
        {isLoading ? (
          <div className="space-y-4 px-2 py-2" aria-label="Loading sessions">
            <div className="space-y-2">
              <SkeletonLine width={64} height={10} />
              <div className="space-y-2 pt-1">
                <div className="rounded-[6px] bg-[#1E222A]/60 p-2.5 space-y-2">
                  <SkeletonLine width="82%" height={12} />
                  <SkeletonLine width="45%" height={10} />
                </div>
                <div className="rounded-[6px] bg-[#1E222A]/60 p-2.5 space-y-2">
                  <SkeletonLine width="74%" height={12} />
                  <SkeletonLine width="38%" height={10} />
                </div>
              </div>
            </div>
            <div className="space-y-2">
              <SkeletonLine width={78} height={10} />
              <div className="rounded-[6px] bg-[#1E222A]/60 p-2.5 space-y-2">
                <SkeletonLine width="88%" height={12} />
                <SkeletonLine width="40%" height={10} />
              </div>
            </div>
          </div>
        ) : sessions.length === 0 ? (
          <WafaEmptyState
            compact
            icon={<MessageSquarePlus className="h-4 w-4" strokeWidth={1.5} />}
            title="No discussions yet"
            description="Start an architecture review, scaffold a workspace, or inspect a repository."
            action={
              <WafaButton variant="secondary" compact onClick={onNewSession}>
                Start Session
              </WafaButton>
            }
          />
        ) : groups.length === 0 ? (
          <WafaEmptyState
            compact
            icon={<Search className="h-4 w-4" strokeWidth={1.5} />}
            title="No matching discussions"
            description={`No session matches "${searchQuery}".`}
            action={
              <WafaButton
                variant="ghost"
                compact
                onClick={() => onSearchChange('')}
              >
                Clear filter
              </WafaButton>
            }
          />
        ) : (
          <nav aria-label="Sessions by timeframe" className="space-y-4 pb-4">
            {groups.map((group) => (
              <div key={group.bucket}>
                <h2 className="px-2 pb-1.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
                  {group.bucket}
                </h2>
                <ul className="space-y-0.5">
                  {group.sessions.map((session) => {
                    const isSelected = session.id === activeSessionId;
                    const isRenaming = renamingId === session.id;

                    return (
                      <li key={session.id} className="group relative">
                        {isRenaming ? (
                          <div className="rounded-[6px] bg-[#28303D] p-1.5">
                            <input
                              type="text"
                              autoFocus
                              value={renameDraft}
                              onChange={(e) => setRenameDraft(e.target.value)}
                              onBlur={() => commitInlineRename(session.id)}
                              onKeyDown={(e) => {
                                if (e.key === 'Enter') commitInlineRename(session.id);
                                if (e.key === 'Escape') setRenamingId(null);
                              }}
                              aria-label={`Rename ${session.title}`}
                              className="w-full rounded-[4px] border border-[#7CB4E6] bg-[#1E222A] px-2 py-1 text-[12px] text-[#E4E1D8] outline-none"
                            />
                          </div>
                        ) : (
                          <div
                            className={`relative flex flex-col gap-1 rounded-[6px] px-2.5 py-2 transition-colors duration-150 ${
                              isSelected
                                ? 'bg-[#28303D] text-[#E4E1D8]'
                                : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
                            }`}
                          >
                            {/* 2px sky left accent bar on selected session */}
                            {isSelected && (
                              <span
                                aria-hidden="true"
                                className="absolute bottom-1.5 left-0 top-1.5 w-[2px] rounded-r bg-[#7CB4E6]"
                              />
                            )}

                            <button
                              type="button"
                              onClick={() => onSelectSession(session.id)}
                              className="w-full text-left pr-14 focus:outline-none"
                            >
                              <div className="flex items-center gap-1.5">
                                {session.pinned && (
                                  <Pin
                                    className="h-3 w-3 shrink-0 text-[#7CB4E6]"
                                    strokeWidth={1.5}
                                    aria-label="Pinned"
                                  />
                                )}
                                <span className="truncate text-[13px] font-medium leading-[1.35]">
                                  {session.title}
                                </span>
                              </div>
                              <div className="mt-1 flex items-center gap-2">
                                <WafaChip
                                  label={session.stack}
                                  tone={isSelected ? 'sky' : 'neutral'}
                                />
                                <span className="text-[11px] text-[#6F7480] tabular-nums">
                                  {session.displayTime}
                                </span>
                              </div>
                            </button>

                            {/* Hover Actions: Pin, Rename, Delete */}
                            <div className="absolute right-1.5 top-1.5 flex items-center gap-0.5 rounded-[6px] bg-[#232833]/95 p-0.5 opacity-0 transition-opacity duration-150 group-hover:opacity-100 group-focus-within:opacity-100">
                              <button
                                type="button"
                                onClick={(e) => {
                                  e.stopPropagation();
                                  onTogglePin(session.id);
                                }}
                                aria-label={`${session.pinned ? 'Unpin' : 'Pin'} ${session.title}`}
                                title={session.pinned ? 'Unpin' : 'Pin'}
                                className={`rounded p-1 transition-colors hover:bg-[#28303D] ${
                                  session.pinned
                                    ? 'text-[#7CB4E6]'
                                    : 'text-[#6F7480] hover:text-[#E4E1D8]'
                                }`}
                              >
                                <Pin className="h-3 w-3" strokeWidth={1.5} />
                              </button>
                              <button
                                type="button"
                                onClick={(e) => {
                                  e.stopPropagation();
                                  setRenamingId(session.id);
                                  setRenameDraft(session.title);
                                }}
                                aria-label={`Rename ${session.title}`}
                                title="Rename"
                                className="rounded p-1 text-[#6F7480] transition-colors hover:bg-[#28303D] hover:text-[#E4E1D8]"
                              >
                                <Pencil className="h-3 w-3" strokeWidth={1.5} />
                              </button>
                              <button
                                type="button"
                                onClick={(e) => {
                                  e.stopPropagation();
                                  onDeleteSession(session.id);
                                }}
                                aria-label={`Delete ${session.title}`}
                                title="Delete"
                                className="rounded p-1 text-[#6F7480] transition-colors hover:bg-[#28303D] hover:text-[#D98B80]"
                              >
                                <Trash2 className="h-3 w-3" strokeWidth={1.5} />
                              </button>
                            </div>
                          </div>
                        )}
                      </li>
                    );
                  })}
                </ul>
              </div>
            ))}
          </nav>
        )}
      </div>

      {/* Footer: Settings, State Switcher (Deliverable #6), Flutter Kit, Version */}
      <div className="flex items-center justify-between gap-1 border-t border-[#252A34] px-2.5 py-2">
        <div className="flex items-center gap-1">
          <WafaButton
            variant="icon"
            onClick={onOpenSettings}
            aria-label="Open Settings"
            title="Settings"
          >
            <Settings className="h-4 w-4" strokeWidth={1.5} />
          </WafaButton>

          <button
            type="button"
            onClick={onToggleStateSwitcher}
            aria-label="Switch UI preview state"
            title="Switch all 11 UI states"
            className={`inline-flex h-7 items-center gap-1.5 rounded-[6px] border px-2 text-[11px] font-medium transition-colors ${
              activePreset !== 'idle'
                ? 'border-[#E3B766]/30 bg-[#E3B766]/14 text-[#E3B766]'
                : 'border-[#252A34] bg-[#1E222A] text-[#A8A59B] hover:border-[#343B48] hover:text-[#E4E1D8]'
            }`}
          >
            <SlidersHorizontal className="h-3.5 w-3.5" strokeWidth={1.5} />
            <span>States</span>
          </button>

          <button
            type="button"
            onClick={onOpenFlutterKit}
            aria-label="Open Flutter Material 3 Deliverables"
            title="View Complete Flutter Material 3 Dart Code & Spec"
            className="inline-flex h-7 items-center gap-1.5 rounded-[6px] border border-[#252A34] bg-[#1E222A] px-2 text-[11px] font-medium text-[#A8A59B] transition-colors hover:border-[#343B48] hover:text-[#7CB4E6]"
          >
            <Code2 className="h-3.5 w-3.5" strokeWidth={1.5} />
            <span>Dart Kit</span>
          </button>
        </div>

        <span className="text-[11px] font-medium text-[#6F7480] tabular-nums">
          v1.4.2
        </span>
      </div>
    </aside>
  );
}
