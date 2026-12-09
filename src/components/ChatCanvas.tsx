import React, { useEffect, useRef, useState } from 'react';
import {
  ArrowUp,
  BookOpen,
  Code2,
  FolderSearch,
  Layers,
  Paperclip,
  Square,
  WifiOff,
} from 'lucide-react';
import type {
  BlueprintData,
  ChatMessage,
  WorkspaceProject,
} from '../types/wafa';
import {
  QUICK_ACTION_PROMPTS,
  WELCOME_SUGGESTION_CARDS,
} from '../data/mockData';
import { flattenFiles } from '../utils/workspaceLogic';
import { ActivityTimeline } from './ActivityTimeline';
import { BlueprintCard } from './BlueprintCard';
import { WafaCodeBlock } from './CodeBlock';
import {
  SkeletonLine,
  WafaAvatarMark,
  WafaButton,
  WafaChip,
} from './ui/Primitives';

interface ChatCanvasProps {
  messages: ChatMessage[];
  isStreaming: boolean;
  isLoading: boolean;
  engineConnected: boolean;
  workspaces: WorkspaceProject[];
  activeWorkspaceId: string;
  onSendPrompt: (prompt: string, attachedContext: string[]) => void;
  onStopGeneration: () => void;
  onApproveBlueprint: (blueprintId: string) => void;
  onRequestRevision: (blueprintId: string, feedback: string) => void;
  onCopyPlan: (blueprint: BlueprintData) => void;
  onOpenFile: (workspaceId: string, filePath: string) => void;
  onRetryTool: (toolId: string) => void;
  onRetryEngine: () => void;
  onToast: (message: string, tone?: 'info' | 'success' | 'warning' | 'error') => void;
}

function renderInlineMarkdown(text: string): React.ReactNode[] {
  const parts = text.split(/(`[^`]+`|\*\*[^*]+\*\*)/g);
  return parts.map((part, i) => {
    if (part.startsWith('`') && part.endsWith('`')) {
      return (
        <code
          key={i}
          className="font-code rounded-[4px] border border-[#252A34] bg-[#1E222A] px-1.5 py-0.5 text-[12.5px] text-[#7CB4E6]"
        >
          {part.slice(1, -1)}
        </code>
      );
    }
    if (part.startsWith('**') && part.endsWith('**')) {
      return (
        <strong key={i} className="font-semibold text-[#E4E1D8]">
          {part.slice(2, -2)}
        </strong>
      );
    }
    return <React.Fragment key={i}>{part}</React.Fragment>;
  });
}

function AssistantMarkdown({
  content,
  isStreaming,
  onOpenInInspector,
  onCopied,
}: {
  content: string;
  isStreaming?: boolean;
  onOpenInInspector: (filePath: string) => void;
  onCopied: (msg: string) => void;
}) {
  // Split into fenced code blocks vs prose/table sections
  const segments = content.split(/(```[\s\S]*?```)/g);

  return (
    <div className="space-y-3 text-[14px] leading-[1.6] text-[#E4E1D8]">
      {segments.map((seg, segIdx) => {
        if (seg.startsWith('```') && seg.endsWith('```')) {
          const inner = seg.slice(3, -3);
          const firstNewline = inner.indexOf('\n');
          const headerRaw = firstNewline >= 0 ? inner.slice(0, firstNewline).trim() : '';
          const codeBody = firstNewline >= 0 ? inner.slice(firstNewline + 1) : inner;
          const [lang, filePath] = headerRaw.split(':');
          return (
            <WafaCodeBlock
              key={segIdx}
              language={lang || 'dart'}
              filePath={filePath}
              code={codeBody.trimEnd()}
              onOpenInInspector={onOpenInInspector}
              onCopied={onCopied}
            />
          );
        }

        const blocks = seg.trim().split(/\n\n+/);
        return (
          <React.Fragment key={segIdx}>
            {blocks.map((block, bIdx) => {
              const trimmed = block.trim();
              if (!trimmed) return null;

              // Heading
              if (trimmed.startsWith('### ')) {
                return (
                  <h3
                    key={bIdx}
                    className="pt-1 text-[15px] font-semibold text-[#E4E1D8]"
                  >
                    {trimmed.slice(4)}
                  </h3>
                );
              }

              // Markdown Table
              const lines = trimmed.split('\n');
              if (
                lines.length >= 2 &&
                lines[0].includes('|') &&
                lines[1].includes('---')
              ) {
                const parseRow = (row: string) =>
                  row
                    .split('|')
                    .map((cell) => cell.trim())
                    .filter(Boolean);
                const headers = parseRow(lines[0]);
                const bodyRows = lines.slice(2).map(parseRow);

                return (
                  <div
                    key={bIdx}
                    className="my-2 overflow-x-auto rounded-[10px] border border-[#252A34] bg-[#181B20]"
                  >
                    <table className="w-full border-collapse text-left text-[12.5px]">
                      <thead>
                        <tr className="border-b border-[#252A34] bg-[#1E222A]/80">
                          {headers.map((h, hIdx) => (
                            <th
                              key={hIdx}
                              className="px-3 py-2 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#A8A59B]"
                            >
                              {h}
                            </th>
                          ))}
                        </tr>
                      </thead>
                      <tbody className="divide-y divide-[#252A34]">
                        {bodyRows.map((row, rIdx) => (
                          <tr key={rIdx} className="hover:bg-[#232833]/50">
                            {row.map((cell, cIdx) => (
                              <td
                                key={cIdx}
                                className="px-3 py-2 text-[#E4E1D8] align-top"
                              >
                                {renderInlineMarkdown(cell)}
                              </td>
                            ))}
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                );
              }

              // Bullet list
              if (lines.every((l) => l.trim().startsWith('- '))) {
                return (
                  <ul key={bIdx} className="space-y-1.5 pl-4 list-disc text-[#E4E1D8]">
                    {lines.map((item, iIdx) => (
                      <li key={iIdx}>{renderInlineMarkdown(item.trim().slice(2))}</li>
                    ))}
                  </ul>
                );
              }

              return (
                <p key={bIdx} className="text-[#E4E1D8]">
                  {renderInlineMarkdown(trimmed)}
                  {isStreaming &&
                    segIdx === segments.length - 1 &&
                    bIdx === blocks.length - 1 && (
                      <span
                        aria-hidden="true"
                        className="ml-0.5 inline-block h-[14px] w-[7px] translate-y-[2px] rounded-[1px] bg-[#7CB4E6] animate-wafa-caret"
                      />
                    )}
                </p>
              );
            })}
          </React.Fragment>
        );
      })}
    </div>
  );
}

export function ChatCanvas({
  messages,
  isStreaming,
  isLoading,
  engineConnected,
  workspaces,
  activeWorkspaceId,
  onSendPrompt,
  onStopGeneration,
  onApproveBlueprint,
  onRequestRevision,
  onCopyPlan,
  onOpenFile,
  onRetryTool,
  onRetryEngine,
  onToast,
}: ChatCanvasProps) {
  const [inputValue, setInputValue] = useState('');
  const [attachedContext, setAttachedContext] = useState<string[]>([]);
  const [attachPopoverOpen, setAttachPopoverOpen] = useState(false);
  const textareaRef = useRef<HTMLTextAreaElement>(null);
  const scrollEndRef = useRef<HTMLDivElement>(null);
  const attachRef = useRef<HTMLDivElement>(null);

  const activeWorkspace = workspaces.find((w) => w.id === activeWorkspaceId) ?? workspaces[0];
  const attachableFiles = activeWorkspace ? flattenFiles(activeWorkspace.files).slice(0, 8) : [];

  useEffect(() => {
    const el = textareaRef.current;
    if (!el) return;
    el.style.height = 'auto';
    const maxHeight = 8 * 22 + 8; // up to 8 lines
    el.style.height = `${Math.min(el.scrollHeight, maxHeight)}px`;
  }, [inputValue]);

  const prevMsgCountRef = useRef(messages.length);
  useEffect(() => {
    if (isStreaming || messages.length > prevMsgCountRef.current) {
      scrollEndRef.current?.scrollIntoView({ behavior: 'smooth', block: 'end' });
    }
    prevMsgCountRef.current = messages.length;
  }, [messages.length, isStreaming]);

  useEffect(() => {
    if (!attachPopoverOpen) return;
    const onOutside = (e: MouseEvent) => {
      if (attachRef.current && !attachRef.current.contains(e.target as Node)) {
        setAttachPopoverOpen(false);
      }
    };
    document.addEventListener('mousedown', onOutside);
    return () => document.removeEventListener('mousedown', onOutside);
  }, [attachPopoverOpen]);

  const handleSend = () => {
    const cleaned = inputValue.trim();
    if (!cleaned || isStreaming || !engineConnected) return;
    onSendPrompt(cleaned, attachedContext);
    setInputValue('');
    setAttachedContext([]);
  };

  const toggleAttachment = (label: string) => {
    setAttachedContext((prev) =>
      prev.includes(label) ? prev.filter((item) => item !== label) : [...prev, label],
    );
  };

  const suggestionIcons = [Layers, FolderSearch, Code2, BookOpen];

  return (
    <main
      aria-label="Conversational Workspace"
      className="flex h-full min-w-[520px] flex-1 flex-col bg-[#121418] overflow-hidden"
    >
      {/* Scrollable Message Canvas */}
      <div className="flex-1 overflow-y-auto px-6 py-6">
        <div className="mx-auto w-full max-w-[760px]">
          {isLoading ? (
            <div className="space-y-6 pt-4" aria-label="Loading conversation">
              <div className="flex justify-end">
                <div className="w-[62%] rounded-[14px] border border-[#252A34] bg-[#1E222A] p-4 space-y-2">
                  <SkeletonLine width="92%" height={13} />
                  <SkeletonLine width="65%" height={13} />
                </div>
              </div>
              <div className="space-y-3">
                <div className="flex items-center gap-2">
                  <SkeletonLine width={24} height={24} />
                  <SkeletonLine width={64} height={12} />
                </div>
                <div className="rounded-[10px] border border-[#252A34] bg-[#181B20] p-3">
                  <SkeletonLine width="42%" height={12} />
                </div>
                <div className="space-y-2.5 pt-1">
                  <SkeletonLine width="96%" height={13} />
                  <SkeletonLine width="88%" height={13} />
                  <SkeletonLine width="74%" height={13} />
                </div>
              </div>
            </div>
          ) : messages.length === 0 ? (
            /* Empty State: New Session */
            <div className="flex min-h-[420px] flex-col items-center justify-center py-10 text-center">
              <div className="mb-4 flex h-11 w-11 items-center justify-center rounded-[12px] border border-[#7CB4E6]/30 bg-[#7CB4E6]/14 text-[#7CB4E6]">
                <svg width="22" height="22" viewBox="0 0 16 16" fill="none">
                  <path
                    d="M2.2 3.5L5.1 12.5L8 5.8L10.9 12.5L13.8 3.5"
                    stroke="currentColor"
                    strokeWidth="1.6"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                </svg>
              </div>
              <h1 className="text-[18px] font-semibold text-[#E4E1D8]">
                Good evening. What are we architecting today?
              </h1>
              <p className="mt-1.5 max-w-[460px] text-[13px] text-[#A8A59B]">
                Brainstorm systems, inspect local workspaces, or generate multi-phase Flutter and backend blueprints.
              </p>

              <div className="mt-7 grid w-full max-w-[640px] grid-cols-2 gap-3 text-left">
                {WELCOME_SUGGESTION_CARDS.map((card, idx) => {
                  const Icon = suggestionIcons[idx % suggestionIcons.length];
                  return (
                    <button
                      key={card.id}
                      type="button"
                      onClick={() => onSendPrompt(card.prompt, [])}
                      className="group flex flex-col gap-1.5 rounded-[10px] border border-[#252A34] bg-[#181B20] p-4 text-left transition-colors duration-150 hover:border-[#343B48] hover:bg-[#1E222A]"
                    >
                      <div className="flex items-center gap-2 text-[#7CB4E6]">
                        <Icon className="h-4 w-4" strokeWidth={1.5} />
                        <span className="text-[13px] font-medium text-[#E4E1D8] group-hover:text-[#7CB4E6] transition-colors">
                          {card.title}
                        </span>
                      </div>
                      <span className="text-[12px] text-[#A8A59B] leading-[1.45]">
                        {card.subtitle}
                      </span>
                    </button>
                  );
                })}
              </div>
            </div>
          ) : (
            <div className="space-y-7 pb-6">
              {messages.map((msg) => {
                if (msg.role === 'user') {
                  return (
                    <div key={msg.id} className="flex flex-col items-end gap-1.5">
                      <div className="max-w-[82%] rounded-[14px] border border-[#252A34] bg-[#1E222A] px-4 py-3 text-[14px] leading-[1.6] text-[#E4E1D8]">
                        {msg.attachedContext && msg.attachedContext.length > 0 && (
                          <div className="mb-2 flex flex-wrap gap-1.5">
                            {msg.attachedContext.map((ctx) => (
                              <WafaChip key={ctx} label={ctx} tone="sky" />
                            ))}
                          </div>
                        )}
                        <p className="whitespace-pre-wrap">{msg.content}</p>
                      </div>
                      <span className="pr-1 text-[11px] text-[#6F7480] tabular-nums">
                        {msg.timestamp}
                      </span>
                    </div>
                  );
                }

                return (
                  <article key={msg.id} className="space-y-2.5">
                    <div className="flex items-center justify-between">
                      <div className="flex items-center gap-2">
                        <WafaAvatarMark />
                        <span className="text-[13px] font-semibold text-[#E4E1D8]">
                          Wafa
                        </span>
                        <span className="text-[11px] text-[#6F7480] tabular-nums">
                          {msg.timestamp}
                        </span>
                      </div>
                    </div>

                    <div className="pl-8">
                      {msg.activities && msg.activities.length > 0 && (
                        <ActivityTimeline
                          activities={msg.activities}
                          summary={msg.activitySummary}
                          defaultExpanded={msg.activitiesExpandedDefault}
                          onOpenFile={onOpenFile}
                          onRetryTool={onRetryTool}
                        />
                      )}

                      <AssistantMarkdown
                        content={msg.content}
                        isStreaming={msg.isStreaming}
                        onOpenInInspector={(filePath) =>
                          onOpenFile(activeWorkspaceId, filePath)
                        }
                        onCopied={(m) => onToast(m, 'success')}
                      />

                      {msg.blueprint && (
                        <BlueprintCard
                          blueprint={msg.blueprint}
                          onApprove={onApproveBlueprint}
                          onRequestRevision={onRequestRevision}
                          onCopyPlan={onCopyPlan}
                        />
                      )}
                    </div>
                  </article>
                );
              })}
              <div ref={scrollEndRef} />
            </div>
          )}
        </div>
      </div>

      {/* Bottom Floating Smart Composer Bar */}
      <div className="shrink-0 px-6 pb-4 pt-2">
        <div className="mx-auto w-full max-w-[760px]">
          {!engineConnected && (
            <div className="mb-2.5 flex items-center justify-between gap-3 rounded-[10px] border border-[#D98B80]/30 bg-[#D98B80]/12 px-3.5 py-2 text-[12px] text-[#D98B80]">
              <div className="flex items-center gap-2">
                <WifiOff className="h-4 w-4 shrink-0" strokeWidth={1.5} />
                <span>
                  Local LangGraph engine at <code className="font-code">localhost:3333</code> is unreachable. Reconnect to send workspace commands.
                </span>
              </div>
              <WafaButton variant="secondary" compact onClick={onRetryEngine}>
                Retry
              </WafaButton>
            </div>
          )}

          {/* Quick-Action Chips */}
          <div className="mb-2 flex flex-wrap items-center gap-1.5">
            {QUICK_ACTION_PROMPTS.map((qa) => (
              <WafaChip
                key={qa.label}
                label={qa.label}
                onClick={() => {
                  setInputValue(qa.prompt);
                  textareaRef.current?.focus();
                }}
              />
            ))}
          </div>

          {/* Floating Composer Container (radius 14, bg.elevated) */}
          <div className="rounded-[14px] border border-[#252A34] bg-[#1E222A] transition-colors focus-within:border-[#343B48]">
            {attachedContext.length > 0 && (
              <div className="flex flex-wrap items-center gap-1.5 border-b border-[#252A34] px-3.5 py-2">
                <span className="text-[11px] font-medium text-[#6F7480]">
                  Context:
                </span>
                {attachedContext.map((item) => (
                  <WafaChip
                    key={item}
                    label={item}
                    tone="sky"
                    onRemove={() => toggleAttachment(item)}
                  />
                ))}
              </div>
            )}

            <div className="px-3.5 pt-3 pb-2">
              <textarea
                ref={textareaRef}
                rows={1}
                value={inputValue}
                disabled={!engineConnected}
                onChange={(e) => setInputValue(e.target.value)}
                onKeyDown={(e) => {
                  if (e.key === 'Enter' && !e.shiftKey) {
                    e.preventDefault();
                    handleSend();
                  }
                }}
                placeholder={
                  engineConnected
                    ? 'Ask Wafa to design, inspect, or edit your workspace...'
                    : 'Reconnect to localhost:3333 to resume...'
                }
                aria-label="Message Wafa Architect AI"
                className="block w-full resize-none bg-transparent text-[14px] leading-[1.55] text-[#E4E1D8] placeholder:text-[#6F7480] focus:outline-none disabled:opacity-50"
              />
            </div>

            <div className="flex items-center justify-between gap-2 px-2.5 pb-2.5 pt-1">
              <div className="relative flex items-center gap-1" ref={attachRef}>
                <WafaButton
                  variant="ghost"
                  compact
                  onClick={() => setAttachPopoverOpen((o) => !o)}
                  aria-label="Attach workspace or file context"
                  aria-expanded={attachPopoverOpen}
                  title="Attach workspace or file context"
                >
                  <Paperclip className="h-3.5 w-3.5" strokeWidth={1.5} />
                  <span>Attach Context</span>
                </WafaButton>

                {attachPopoverOpen && (
                  <div
                    role="dialog"
                    aria-label="Attach workspace or file"
                    style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
                    className="absolute bottom-full left-0 z-30 mb-2 w-[280px] rounded-[10px] border border-[#343B48] bg-[#1E222A] p-2.5"
                  >
                    <p className="mb-1.5 px-1 text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
                      Workspace &amp; Files
                    </p>
                    <div className="max-h-[210px] overflow-y-auto space-y-0.5">
                      {activeWorkspace && (
                        <button
                          type="button"
                          onClick={() => toggleAttachment(activeWorkspace.name)}
                          className={`flex w-full items-center justify-between rounded-[6px] px-2 py-1.5 text-left text-[12px] ${
                            attachedContext.includes(activeWorkspace.name)
                              ? 'bg-[#28303D] text-[#7CB4E6]'
                              : 'text-[#E4E1D8] hover:bg-[#232833]'
                          }`}
                        >
                          <span className="truncate font-medium">
                            {activeWorkspace.name}/
                          </span>
                          <span className="text-[11px] text-[#6F7480]">Workspace</span>
                        </button>
                      )}
                      {attachableFiles.map((file) => {
                        const selected = attachedContext.includes(file.path);
                        return (
                          <button
                            key={file.id}
                            type="button"
                            onClick={() => toggleAttachment(file.path)}
                            className={`flex w-full items-center justify-between rounded-[6px] px-2 py-1.5 text-left text-[12px] ${
                              selected
                                ? 'bg-[#28303D] text-[#7CB4E6]'
                                : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
                            }`}
                          >
                            <span className="truncate font-code text-[11.5px]">
                              {file.path}
                            </span>
                          </button>
                        );
                      })}
                    </div>
                  </div>
                )}
              </div>

              <div className="flex items-center gap-3">
                <span className="hidden sm:inline text-[11px] text-[#6F7480]">
                  Enter to send • Shift+Enter for newline
                </span>

                {isStreaming ? (
                  <WafaButton
                    variant="secondary"
                    compact
                    onClick={onStopGeneration}
                    title="Stop generation"
                    shortcut="Esc"
                    className="border-[#D98B80]/40 text-[#D98B80] hover:bg-[#D98B80]/14"
                  >
                    <Square className="h-3 w-3 fill-current" strokeWidth={1.5} />
                    <span>Stop</span>
                  </WafaButton>
                ) : (
                  <WafaButton
                    variant="primary"
                    compact
                    onClick={handleSend}
                    disabled={!inputValue.trim() || !engineConnected}
                    aria-label="Send message"
                    title="Send message (Enter)"
                  >
                    <ArrowUp className="h-3.5 w-3.5" strokeWidth={2} />
                    <span>Send</span>
                  </WafaButton>
                )}
              </div>
            </div>
          </div>
        </div>
      </div>
    </main>
  );
}
