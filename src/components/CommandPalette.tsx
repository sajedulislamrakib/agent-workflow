import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  FileCode2,
  Folder,
  MessageSquare,
  Search,
  Zap,
} from 'lucide-react';
import type { SessionItem, WorkspaceProject } from '../types/wafa';
import {
  searchCommandPalette,
  type CommandPaletteResult,
  type PaletteActionItem,
} from '../utils/workspaceLogic';

interface CommandPaletteProps {
  open: boolean;
  onClose: () => void;
  sessions: SessionItem[];
  workspaces: WorkspaceProject[];
  actions: PaletteActionItem[];
  onExecute: (result: CommandPaletteResult) => void;
}

const CATEGORIES: Array<'Sessions' | 'Workspaces' | 'Files' | 'Actions'> = [
  'Actions',
  'Sessions',
  'Workspaces',
  'Files',
];

export function CommandPalette({
  open,
  onClose,
  sessions,
  workspaces,
  actions,
  onExecute,
}: CommandPaletteProps) {
  const [query, setQuery] = useState('');
  const [activeIndex, setActiveIndex] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);

  const grouped = useMemo(
    () => searchCommandPalette(query, sessions, workspaces, actions),
    [query, sessions, workspaces, actions],
  );

  const flatItems = useMemo(() => {
    const list: CommandPaletteResult[] = [];
    for (const cat of CATEGORIES) {
      list.push(...grouped[cat]);
    }
    return list;
  }, [grouped]);

  useEffect(() => {
    if (open) {
      setQuery('');
      setActiveIndex(0);
      window.setTimeout(() => inputRef.current?.focus(), 20);
    }
  }, [open]);

  useEffect(() => {
    setActiveIndex(0);
  }, [query]);

  if (!open) return null;

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'Escape') {
      e.preventDefault();
      onClose();
      return;
    }
    if (e.key === 'ArrowDown') {
      e.preventDefault();
      setActiveIndex((prev) =>
        flatItems.length === 0 ? 0 : (prev + 1) % flatItems.length,
      );
      return;
    }
    if (e.key === 'ArrowUp') {
      e.preventDefault();
      setActiveIndex((prev) =>
        flatItems.length === 0
          ? 0
          : (prev - 1 + flatItems.length) % flatItems.length,
      );
      return;
    }
    if (e.key === 'Enter' && flatItems[activeIndex]) {
      e.preventDefault();
      onExecute(flatItems[activeIndex]);
      onClose();
    }
  };

  const getCategoryIcon = (cat: CommandPaletteResult['category']) => {
    switch (cat) {
      case 'Sessions':
        return <MessageSquare className="h-3.5 w-3.5 text-[#7CB4E6]" strokeWidth={1.5} />;
      case 'Workspaces':
        return <Folder className="h-3.5 w-3.5 text-[#E3B766]" strokeWidth={1.5} />;
      case 'Files':
        return <FileCode2 className="h-3.5 w-3.5 text-[#8DBE9B]" strokeWidth={1.5} />;
      case 'Actions':
        return <Zap className="h-3.5 w-3.5 text-[#7CB4E6]" strokeWidth={1.5} />;
    }
  };

  let runningIndex = 0;

  return (
    <div
      className="fixed inset-0 z-50 flex items-start justify-center bg-[#121418]/70 pt-[12vh] backdrop-blur-[2px]"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-label="Command Palette"
        onKeyDown={handleKeyDown}
        style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
        className="w-full max-w-[560px] overflow-hidden rounded-[14px] border border-[#343B48] bg-[#1E222A]"
      >
        <div className="flex items-center gap-2.5 border-b border-[#252A34] px-4 py-3">
          <Search className="h-4 w-4 text-[#6F7480]" strokeWidth={1.5} />
          <input
            ref={inputRef}
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search sessions, workspaces, files, or actions..."
            aria-label="Command palette search"
            className="flex-1 bg-transparent text-[14px] text-[#E4E1D8] placeholder:text-[#6F7480] focus:outline-none"
          />
          <kbd className="rounded-[4px] border border-[#343B48] bg-[#181B20] px-1.5 py-0.5 font-code text-[11px] text-[#6F7480]">
            Esc
          </kbd>
        </div>

        <div className="max-h-[380px] overflow-y-auto p-2">
          {flatItems.length === 0 ? (
            <div className="py-10 text-center text-[13px] text-[#6F7480]">
              No matching sessions, files, or actions for &ldquo;{query}&rdquo;.
            </div>
          ) : (
            CATEGORIES.map((category) => {
              const items = grouped[category];
              if (items.length === 0) return null;

              return (
                <div key={category} className="mb-2 last:mb-0">
                  <div className="px-2.5 py-1.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
                    {category}
                  </div>
                  <div className="space-y-0.5">
                    {items.map((item) => {
                      const idx = runningIndex++;
                      const isSelected = idx === activeIndex;
                      return (
                        <button
                          key={item.id}
                          type="button"
                          onMouseEnter={() => setActiveIndex(idx)}
                          onClick={() => {
                            onExecute(item);
                            onClose();
                          }}
                          className={`flex w-full items-center justify-between gap-3 rounded-[6px] px-2.5 py-2 text-left transition-colors ${
                            isSelected
                              ? 'bg-[#28303D] text-[#E4E1D8]'
                              : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
                          }`}
                        >
                          <div className="flex min-w-0 items-center gap-2.5">
                            {getCategoryIcon(item.category)}
                            <div className="min-w-0">
                              <p className="truncate text-[13px] font-medium text-[#E4E1D8]">
                                {item.title}
                              </p>
                              {item.subtitle && (
                                <p className="truncate text-[11px] text-[#6F7480]">
                                  {item.subtitle}
                                </p>
                              )}
                            </div>
                          </div>

                          {item.shortcut && (
                            <kbd className="shrink-0 rounded-[4px] border border-[#343B48] bg-[#181B20] px-1.5 py-0.5 font-code text-[11px] text-[#A8A59B]">
                              {item.shortcut}
                            </kbd>
                          )}
                        </button>
                      );
                    })}
                  </div>
                </div>
              );
            })
          )}
        </div>

        <div className="flex items-center justify-between border-t border-[#252A34] bg-[#181B20] px-4 py-2 text-[11px] text-[#6F7480]">
          <span>↑↓ Navigate · Enter to open</span>
          <span>Cmd+K</span>
        </div>
      </div>
    </div>
  );
}
