import React, { useState } from 'react';
import {
  CheckCircle2,
  ChevronDown,
  ChevronRight,
  Circle,
  Copy,
  Layers,
  Loader2,
  MessageSquareDiff,
  Play,
} from 'lucide-react';
import type { BlueprintData } from '../types/wafa';
import { WafaButton, WafaChip } from './ui/Primitives';

interface BlueprintCardProps {
  blueprint: BlueprintData;
  onApprove: (blueprintId: string) => void;
  onRequestRevision: (blueprintId: string, feedback: string) => void;
  onCopyPlan: (blueprint: BlueprintData) => void;
}

export function BlueprintCard({
  blueprint,
  onApprove,
  onRequestRevision,
  onCopyPlan,
}: BlueprintCardProps) {
  const [expandedIds, setExpandedIds] = useState<Record<string, boolean>>({
    p1: true,
    p2: true,
    p3: true,
    p4: false,
  });
  const [revisionOpen, setRevisionOpen] = useState(false);
  const [revisionText, setRevisionText] = useState('');

  const statusTone = {
    Draft: 'neutral' as const,
    'Awaiting approval': 'amber' as const,
    Building: 'sky' as const,
    Done: 'success' as const,
  }[blueprint.status];

  const togglePhase = (id: string) => {
    setExpandedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const handleSubmitRevision = (e: React.FormEvent) => {
    e.preventDefault();
    const cleaned = revisionText.trim();
    if (!cleaned) return;
    onRequestRevision(blueprint.id, cleaned);
    setRevisionText('');
    setRevisionOpen(false);
  };

  return (
    <section
      aria-label={`Blueprint: ${blueprint.projectName}`}
      className="mt-4 overflow-hidden rounded-[14px] border border-[#252A34] bg-[#1E222A]"
    >
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-2 border-b border-[#252A34] px-4 py-3.5">
        <div className="flex min-w-0 items-center gap-2.5">
          <div className="flex h-7 w-7 shrink-0 items-center justify-center rounded-[6px] bg-[#7CB4E6]/14 border border-[#7CB4E6]/30 text-[#7CB4E6]">
            <Layers className="h-4 w-4" strokeWidth={1.5} />
          </div>
          <div className="min-w-0">
            <h3 className="truncate text-[14px] font-semibold text-[#E4E1D8]">
              {blueprint.projectName}
            </h3>
            <p className="text-[12px] text-[#A8A59B] leading-[1.4]">
              {blueprint.summary}
            </p>
          </div>
        </div>
        <div className="flex items-center gap-1.5 shrink-0">
          {blueprint.stack.map((tag) => (
            <WafaChip key={tag} label={tag} tone="neutral" />
          ))}
          <WafaChip label={blueprint.status} tone={statusTone} />
        </div>
      </div>

      {/* Revision Note Banner if requested */}
      {blueprint.revisionNote && (
        <div className="border-b border-[#252A34] bg-[#E3B766]/10 px-4 py-2 text-[12px] text-[#E3B766]">
          <span className="font-medium">Revision requested:</span>{' '}
          <span className="text-[#E4E1D8]">{blueprint.revisionNote}</span>
        </div>
      )}

      {/* 4 Collapsible Phases */}
      <div className="divide-y divide-[#252A34]">
        {blueprint.phases.map((phase) => {
          const isOpen = Boolean(expandedIds[phase.id]);
          const completedCount = phase.items.filter((i) => i.done).length;

          const phaseIcon =
            phase.status === 'done' ? (
              <CheckCircle2
                className="h-4 w-4 shrink-0 text-[#8DBE9B]"
                strokeWidth={1.5}
              />
            ) : phase.status === 'running' ? (
              <Loader2
                className="h-4 w-4 shrink-0 text-[#7CB4E6] animate-spin"
                strokeWidth={1.5}
              />
            ) : (
              <Circle
                className="h-4 w-4 shrink-0 text-[#6F7480]"
                strokeWidth={1.5}
              />
            );

          return (
            <div key={phase.id}>
              <button
                type="button"
                onClick={() => togglePhase(phase.id)}
                aria-expanded={isOpen}
                className="flex w-full items-center justify-between gap-3 px-4 py-2.5 text-left transition-colors hover:bg-[#232833]"
              >
                <div className="flex min-w-0 items-center gap-2">
                  {isOpen ? (
                    <ChevronDown
                      className="h-3.5 w-3.5 shrink-0 text-[#6F7480]"
                      strokeWidth={1.5}
                    />
                  ) : (
                    <ChevronRight
                      className="h-3.5 w-3.5 shrink-0 text-[#6F7480]"
                      strokeWidth={1.5}
                    />
                  )}
                  {phaseIcon}
                  <span className="truncate text-[13px] font-medium text-[#E4E1D8]">
                    Phase {phase.number} · {phase.title}
                  </span>
                </div>
                <div className="flex items-center gap-3 shrink-0 text-[11px] text-[#6F7480] tabular-nums">
                  <span>
                    {completedCount}/{phase.items.length} tasks
                  </span>
                  <span>{phase.fileCount} files</span>
                </div>
              </button>

              {isOpen && (
                <ul className="space-y-1.5 bg-[#181B20]/60 px-4 py-2.5 pl-11">
                  {phase.items.map((item) => (
                    <li
                      key={item.id}
                      className="flex items-start gap-2 text-[12px] leading-[1.5]"
                    >
                      {item.done ? (
                        <CheckCircle2
                          className="mt-0.5 h-3.5 w-3.5 shrink-0 text-[#8DBE9B]"
                          strokeWidth={1.5}
                        />
                      ) : (
                        <Circle
                          className="mt-0.5 h-3.5 w-3.5 shrink-0 text-[#6F7480]"
                          strokeWidth={1.5}
                        />
                      )}
                      <span
                        className={
                          item.done ? 'text-[#A8A59B]' : 'text-[#E4E1D8]'
                        }
                      >
                        {item.label}
                      </span>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          );
        })}
      </div>

      {/* Inline Revision Feedback Input */}
      {revisionOpen && (
        <form
          onSubmit={handleSubmitRevision}
          className="border-t border-[#252A34] bg-[#181B20] px-4 py-3"
        >
          <label
            htmlFor={`revision-${blueprint.id}`}
            className="mb-1.5 block text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]"
          >
            Revision instructions
          </label>
          <div className="flex items-center gap-2">
            <input
              id={`revision-${blueprint.id}`}
              type="text"
              autoFocus
              value={revisionText}
              onChange={(e) => setRevisionText(e.target.value)}
              placeholder="e.g., Split Phase 3 into separate auth and SSE stream providers..."
              className="h-8 flex-1 rounded-[8px] border border-[#343B48] bg-[#1E222A] px-3 text-[12px] text-[#E4E1D8] placeholder:text-[#6F7480] focus:border-[#7CB4E6] focus:outline-none"
            />
            <WafaButton type="submit" variant="primary" compact>
              Submit Revision
            </WafaButton>
            <WafaButton
              variant="ghost"
              compact
              onClick={() => setRevisionOpen(false)}
            >
              Cancel
            </WafaButton>
          </div>
        </form>
      )}

      {/* Footer Actions */}
      <div className="flex flex-wrap items-center justify-between gap-2 border-t border-[#252A34] bg-[#181B20]/40 px-4 py-2.5">
        <div className="flex items-center gap-2">
          <WafaButton
            variant="primary"
            compact
            disabled={
              blueprint.status === 'Building' || blueprint.status === 'Done'
            }
            onClick={() => onApprove(blueprint.id)}
            title="Approve & Build Blueprint"
            shortcut="Cmd+Enter"
          >
            {blueprint.status === 'Building' ? (
              <>
                <Loader2 className="h-3.5 w-3.5 animate-spin" strokeWidth={1.5} />
                <span>Building Phases...</span>
              </>
            ) : blueprint.status === 'Done' ? (
              <>
                <CheckCircle2 className="h-3.5 w-3.5" strokeWidth={1.5} />
                <span>Build Complete</span>
              </>
            ) : (
              <>
                <Play className="h-3.5 w-3.5" strokeWidth={1.5} />
                <span>Approve &amp; Build</span>
              </>
            )}
          </WafaButton>

          <WafaButton
            variant="secondary"
            compact
            onClick={() => setRevisionOpen((o) => !o)}
          >
            <MessageSquareDiff className="h-3.5 w-3.5" strokeWidth={1.5} />
            <span>Request Revision</span>
          </WafaButton>
        </div>

        <WafaButton
          variant="ghost"
          compact
          onClick={() => onCopyPlan(blueprint)}
        >
          <Copy className="h-3.5 w-3.5" strokeWidth={1.5} />
          <span>Copy Plan</span>
        </WafaButton>
      </div>
    </section>
  );
}
