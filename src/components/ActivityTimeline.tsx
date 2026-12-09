import React, { useEffect, useState } from 'react';
import {
  ChevronDown,
  ChevronRight,
  Loader2,
  RotateCcw,
  Wrench,
} from 'lucide-react';
import type { ToolActivity } from '../types/wafa';
import { WafaButton, WafaToolBadge } from './ui/Primitives';

interface ActivityTimelineProps {
  activities: ToolActivity[];
  summary?: string;
  defaultExpanded?: boolean;
  onOpenFile: (workspaceId: string, filePath: string) => void;
  onRetryTool?: (toolId: string) => void;
}

export function ActivityTimeline({
  activities,
  summary,
  defaultExpanded = false,
  onOpenFile,
  onRetryTool,
}: ActivityTimelineProps) {
  const hasRunning = activities.some(
    (a) => a.status === 'running' || a.status === 'queued',
  );
  const hasFailed = activities.some((a) => a.status === 'failed');

  const [expanded, setExpanded] = useState(
    defaultExpanded || hasRunning || hasFailed,
  );
  const [openErrorId, setOpenErrorId] = useState<string | null>(
    () => activities.find((a) => a.status === 'failed')?.id ?? null,
  );

  useEffect(() => {
    if (hasRunning || hasFailed) {
      setExpanded(true);
    }
    if (hasFailed) {
      const firstFailed = activities.find((a) => a.status === 'failed');
      if (firstFailed) {
        setOpenErrorId(firstFailed.id);
      }
    }
  }, [hasRunning, hasFailed]);

  if (activities.length === 0) return null;

  const computedSummary =
    summary ??
    (hasRunning
      ? 'Working...'
      : hasFailed
        ? `Tool execution interrupted (${activities.length} steps)`
        : `Used ${activities.length} tools`);

  return (
    <div className="mb-3 rounded-[10px] border border-[#252A34] bg-[#181B20]">
      <button
        type="button"
        onClick={() => setExpanded((e) => !e)}
        aria-expanded={expanded}
        className="flex w-full items-center justify-between gap-2 px-3 py-2 text-left text-[12px] text-[#A8A59B] transition-colors hover:bg-[#232833]/60 rounded-[10px]"
      >
        <div className="flex items-center gap-2 min-w-0">
          {expanded ? (
            <ChevronDown className="h-3.5 w-3.5 shrink-0 text-[#6F7480]" strokeWidth={1.5} />
          ) : (
            <ChevronRight className="h-3.5 w-3.5 shrink-0 text-[#6F7480]" strokeWidth={1.5} />
          )}
          {hasRunning ? (
            <Loader2
              className="h-3.5 w-3.5 shrink-0 text-[#7CB4E6] animate-spin"
              strokeWidth={1.5}
            />
          ) : (
            <Wrench
              className={`h-3.5 w-3.5 shrink-0 ${
                hasFailed ? 'text-[#D98B80]' : 'text-[#8DBE9B]'
              }`}
              strokeWidth={1.5}
            />
          )}
          <span
            className={`truncate font-medium ${
              hasRunning
                ? 'text-[#7CB4E6]'
                : hasFailed
                  ? 'text-[#D98B80]'
                  : 'text-[#A8A59B]'
            }`}
          >
            {computedSummary}
          </span>
        </div>
        <span className="text-[11px] text-[#6F7480] shrink-0">
          {expanded ? 'Collapse' : 'Inspect steps'}
        </span>
      </button>

      {expanded && (
        <div className="border-t border-[#252A34] px-3 py-2.5 space-y-2">
          <div className="flex flex-wrap gap-2">
            {activities.map((activity) => (
              <WafaToolBadge
                key={activity.id}
                activity={activity}
                onOpenFile={onOpenFile}
                detailsOpen={openErrorId === activity.id}
                onToggleDetails={(id) =>
                  setOpenErrorId((prev) => (prev === id ? null : id))
                }
              />
            ))}
          </div>

          {activities
            .filter((a) => a.status === 'failed' && a.errorDetails && openErrorId === a.id)
            .map((failedTool) => (
              <div
                key={`err-${failedTool.id}`}
                className="rounded-[8px] border border-[#D98B80]/30 bg-[#D98B80]/10 p-3 text-[12px]"
              >
                <div className="flex items-start justify-between gap-3">
                  <div className="space-y-1">
                    <p className="font-medium text-[#D98B80]">
                      {failedTool.label} failed
                    </p>
                    <p className="font-code text-[12px] text-[#E4E1D8]/90 leading-[1.5]">
                      {failedTool.errorDetails}
                    </p>
                  </div>
                  {onRetryTool && (
                    <WafaButton
                      variant="secondary"
                      compact
                      onClick={() => onRetryTool(failedTool.id)}
                    >
                      <RotateCcw className="h-3.5 w-3.5" strokeWidth={1.5} />
                      <span>Retry</span>
                    </WafaButton>
                  )}
                </div>
              </div>
            ))}
        </div>
      )}
    </div>
  );
}
