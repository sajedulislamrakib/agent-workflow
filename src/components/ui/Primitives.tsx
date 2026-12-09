import React from 'react';
import {
  AlertCircle,
  CheckCircle2,
  Clock,
  FileCode2,
  Globe,
  Loader2,
  Search,
  Terminal,
  X,
} from 'lucide-react';
import type { ToastNotice, ToolActivity } from '../../types/wafa';

export type ButtonVariant = 'primary' | 'secondary' | 'ghost' | 'icon';

interface WafaButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant;
  compact?: boolean;
  shortcut?: string;
}

export function WafaButton({
  variant = 'primary',
  compact = false,
  shortcut,
  className = '',
  title,
  children,
  ...rest
}: WafaButtonProps) {
  const base =
    'inline-flex items-center justify-center gap-1.5 whitespace-nowrap shrink-0 rounded-[6px] font-medium transition-colors duration-150 ease-out disabled:opacity-45 disabled:pointer-events-none select-none';

  const sizeClass =
    variant === 'icon'
      ? 'h-8 w-8 p-0'
      : compact
        ? 'h-7 px-2.5 text-[12px]'
        : 'h-8 px-3 text-[12px]';

  const variantClass: Record<ButtonVariant, string> = {
    primary:
      'bg-[#7CB4E6] text-[#121418] hover:bg-[#93C3EC] active:bg-[#69A4DB] border border-[#7CB4E6]',
    secondary:
      'bg-[#1E222A] text-[#E4E1D8] border border-[#343B48] hover:bg-[#232833] hover:border-[#434C5C]',
    ghost:
      'bg-transparent text-[#A8A59B] border border-transparent hover:bg-[#232833] hover:text-[#E4E1D8]',
    icon:
      'bg-transparent text-[#A8A59B] border border-transparent hover:bg-[#232833] hover:text-[#E4E1D8]',
  };

  const resolvedTitle = shortcut
    ? title
      ? `${title} (${shortcut})`
      : shortcut
    : title;

  return (
    <button
      type="button"
      title={resolvedTitle}
      className={`${base} ${sizeClass} ${variantClass[variant]} ${className}`}
      {...rest}
    >
      {children}
    </button>
  );
}

interface WafaChipProps {
  label: string;
  tone?: 'neutral' | 'sky' | 'amber' | 'success' | 'error';
  onClick?: () => void;
  onRemove?: () => void;
  className?: string;
}

export function WafaChip({
  label,
  tone = 'neutral',
  onClick,
  onRemove,
  className = '',
}: WafaChipProps) {
  const tones = {
    neutral: 'bg-[#1E222A] text-[#A8A59B] border-[#252A34]',
    sky: 'bg-[#7CB4E6]/14 text-[#7CB4E6] border-[#7CB4E6]/30',
    amber: 'bg-[#E3B766]/14 text-[#E3B766] border-[#E3B766]/30',
    success: 'bg-[#8DBE9B]/14 text-[#8DBE9B] border-[#8DBE9B]/30',
    error: 'bg-[#D98B80]/14 text-[#D98B80] border-[#D98B80]/30',
  };

  if (onClick) {
    return (
      <button
        type="button"
        onClick={onClick}
        className={`inline-flex items-center gap-1.5 whitespace-nowrap shrink-0 rounded-[6px] border px-2 py-0.5 text-[11px] font-medium transition-colors duration-150 hover:bg-[#232833] hover:text-[#E4E1D8] hover:border-[#343B48] ${tones[tone]} ${className}`}
      >
        <span>{label}</span>
      </button>
    );
  }

  return (
    <span
      className={`inline-flex items-center gap-1 whitespace-nowrap shrink-0 rounded-[6px] border px-1.5 py-0.5 text-[11px] font-medium leading-[1.3] ${tones[tone]} ${className}`}
    >
      <span>{label}</span>
      {onRemove && (
        <button
          type="button"
          onClick={onRemove}
          aria-label={`Remove ${label}`}
          className="ml-0.5 rounded p-0.5 hover:bg-[#28303D] text-[#A8A59B] hover:text-[#E4E1D8]"
        >
          <X className="h-3 w-3" strokeWidth={1.5} />
        </button>
      )}
    </span>
  );
}

interface WafaStatusPillProps {
  connected: boolean;
  label: string;
  onRetry?: () => void;
}

export function WafaStatusPill({ connected, label, onRetry }: WafaStatusPillProps) {
  return (
    <div className="inline-flex items-center gap-1.5 shrink-0">
      <div
        role="status"
        className={`inline-flex items-center gap-2 whitespace-nowrap rounded-[6px] border px-2.5 py-1 text-[11px] font-medium ${
          connected
            ? 'bg-[#8DBE9B]/12 border-[#8DBE9B]/30 text-[#8DBE9B]'
            : 'bg-[#D98B80]/14 border-[#D98B80]/30 text-[#D98B80]'
        }`}
      >
        <span
          className={`h-1.5 w-1.5 rounded-full shrink-0 ${
            connected ? 'bg-[#8DBE9B]' : 'bg-[#D98B80]'
          }`}
          aria-hidden="true"
        />
        <span>{label}</span>
      </div>
      {!connected && onRetry && (
        <WafaButton variant="ghost" compact onClick={onRetry}>
          Retry
        </WafaButton>
      )}
    </div>
  );
}

interface WafaToolBadgeProps {
  activity: ToolActivity;
  onOpenFile?: (workspaceId: string, filePath: string) => void;
  onToggleDetails?: (id: string) => void;
  detailsOpen?: boolean;
}

export function WafaToolBadge({
  activity,
  onOpenFile,
  onToggleDetails,
  detailsOpen,
}: WafaToolBadgeProps) {
  const isClickableFile = Boolean(activity.filePath && onOpenFile);

  const KindIcon =
    activity.kind === 'rag'
      ? Search
      : activity.kind === 'web'
        ? Globe
        : activity.kind === 'shell'
          ? Terminal
          : FileCode2;

  const statusMeta = {
    queued: {
      tone: 'bg-[#1E222A] border-[#252A34] text-[#6F7480]',
      icon: <Clock className="h-3.5 w-3.5 text-[#6F7480] shrink-0" strokeWidth={1.5} />,
      pulse: '',
    },
    running: {
      tone: 'bg-[#7CB4E6]/14 border-[#7CB4E6]/30 text-[#7CB4E6]',
      icon: (
        <Loader2
          className="h-3.5 w-3.5 text-[#7CB4E6] shrink-0 animate-spin"
          strokeWidth={1.5}
        />
      ),
      pulse: 'animate-wafa-pulse',
    },
    done: {
      tone: 'bg-[#8DBE9B]/12 border-[#8DBE9B]/30 text-[#8DBE9B]',
      icon: <CheckCircle2 className="h-3.5 w-3.5 text-[#8DBE9B] shrink-0" strokeWidth={1.5} />,
      pulse: '',
    },
    failed: {
      tone: 'bg-[#D98B80]/14 border-[#D98B80]/30 text-[#D98B80]',
      icon: <AlertCircle className="h-3.5 w-3.5 text-[#D98B80] shrink-0" strokeWidth={1.5} />,
      pulse: '',
    },
  }[activity.status];

  const handleOpen = () => {
    if (isClickableFile && activity.filePath && onOpenFile) {
      onOpenFile(activity.workspaceId ?? 'ws-wafa-architect', activity.filePath);
    }
  };

  return (
    <div
      className={`inline-flex items-center gap-2 rounded-[6px] border px-2.5 py-1 text-[11px] font-medium transition-colors duration-150 ${statusMeta.tone} ${statusMeta.pulse}`}
    >
      {statusMeta.icon}
      <KindIcon className="h-3.5 w-3.5 opacity-80 shrink-0" strokeWidth={1.5} />
      {isClickableFile ? (
        <button
          type="button"
          onClick={handleOpen}
          className="text-left text-[#E4E1D8] hover:text-[#7CB4E6] underline decoration-[#7CB4E6]/45 underline-offset-2 transition-colors"
          title={`Open ${activity.filePath} in Inspector`}
        >
          {activity.label}
        </button>
      ) : (
        <span className={activity.status === 'done' ? 'text-[#E4E1D8]' : undefined}>
          {activity.label}
        </span>
      )}
      {activity.durationLabel && (
        <span className="text-[#6F7480] tabular-nums">{activity.durationLabel}</span>
      )}
      {activity.status === 'failed' && activity.errorDetails && onToggleDetails && (
        <button
          type="button"
          onClick={() => onToggleDetails(activity.id)}
          aria-expanded={detailsOpen}
          className="ml-1 text-[#D98B80] underline underline-offset-2 hover:text-[#E4E1D8]"
        >
          {detailsOpen ? 'Hide details' : 'Details'}
        </button>
      )}
    </div>
  );
}

interface EmptyStateProps {
  icon: React.ReactNode;
  title: string;
  description?: string;
  action?: React.ReactNode;
  compact?: boolean;
}

export function WafaEmptyState({
  icon,
  title,
  description,
  action,
  compact = false,
}: EmptyStateProps) {
  return (
    <div
      className={`flex flex-col items-center justify-center text-center ${
        compact ? 'px-4 py-8' : 'px-6 py-12'
      }`}
    >
      <div className="mb-3 flex h-10 w-10 items-center justify-center rounded-[10px] border border-[#252A34] bg-[#1E222A] text-[#6F7480]">
        {icon}
      </div>
      <p className="text-[13px] font-medium text-[#E4E1D8]">{title}</p>
      {description && (
        <p className="mt-1 max-w-[260px] text-[12px] text-[#6F7480] leading-[1.5]">
          {description}
        </p>
      )}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}

export function SkeletonLine({
  width = '100%',
  height = 12,
  className = '',
}: {
  width?: string | number;
  height?: number;
  className?: string;
}) {
  return (
    <div
      style={{ width, height }}
      className={`rounded-[6px] bg-[#232833] animate-wafa-skeleton ${className}`}
      aria-hidden="true"
    />
  );
}

export function WafaToastStack({
  toasts,
  onDismiss,
}: {
  toasts: ToastNotice[];
  onDismiss: (id: string) => void;
}) {
  if (toasts.length === 0) return null;

  const toneBorder = {
    info: 'border-[#7CB4E6]/30 text-[#E4E1D8]',
    success: 'border-[#8DBE9B]/30 text-[#E4E1D8]',
    warning: 'border-[#E3B766]/30 text-[#E4E1D8]',
    error: 'border-[#D98B80]/30 text-[#E4E1D8]',
  };

  const toneDot = {
    info: 'bg-[#7CB4E6]',
    success: 'bg-[#8DBE9B]',
    warning: 'bg-[#E3B766]',
    error: 'bg-[#D98B80]',
  };

  return (
    <div
      aria-live="polite"
      className="pointer-events-none fixed bottom-5 right-5 z-50 flex flex-col gap-2"
    >
      {toasts.map((toast) => (
        <div
          key={toast.id}
          style={{ boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)' }}
          className={`pointer-events-auto flex items-center gap-2.5 rounded-[10px] border bg-[#1E222A] px-3.5 py-2.5 text-[12px] ${toneBorder[toast.tone]}`}
        >
          <span className={`h-2 w-2 rounded-full shrink-0 ${toneDot[toast.tone]}`} />
          <span>{toast.message}</span>
          <button
            type="button"
            onClick={() => onDismiss(toast.id)}
            aria-label="Dismiss notification"
            className="ml-1 rounded p-0.5 text-[#6F7480] hover:bg-[#232833] hover:text-[#E4E1D8]"
          >
            <X className="h-3.5 w-3.5" strokeWidth={1.5} />
          </button>
        </div>
      ))}
    </div>
  );
}

export function WafaAvatarMark() {
  return (
    <div
      className="flex h-6 w-6 shrink-0 items-center justify-center rounded-[6px] border border-[#7CB4E6]/30 bg-[#7CB4E6]/14 text-[#7CB4E6]"
      aria-hidden="true"
    >
      <svg width="13" height="13" viewBox="0 0 16 16" fill="none">
        <path
          d="M2.2 3.5L5.1 12.5L8 5.8L10.9 12.5L13.8 3.5"
          stroke="currentColor"
          strokeWidth="1.7"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
      </svg>
    </div>
  );
}
