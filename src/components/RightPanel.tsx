import React, { useEffect, useRef, useState } from 'react';
import {
  ChevronDown,
  ChevronRight,
  Code2,
  Copy,
  ExternalLink,
  FileCode2,
  FileJson,
  FileText,
  Folder,
  FolderOpen,
  FolderPlus,
  Minus,
  Plus,
  RefreshCw,
  WrapText,
  X,
} from 'lucide-react';
import type {
  ExplorerViewMode,
  FileNode,
  OpenFileTab,
  WorkspaceProject,
} from '../types/wafa';
import { findFileByPath } from '../utils/workspaceLogic';
import { HighlightedCodeLines } from './CodeBlock';
import {
  SkeletonLine,
  WafaButton,
  WafaEmptyState,
} from './ui/Primitives';

interface CodeInspectorBodyProps {
  workspaces: WorkspaceProject[];
  openTabs: OpenFileTab[];
  activeTabPath: string | null;
  onSelectTab: (path: string) => void;
  onCloseTab: (path: string) => void;
  wrapLines: boolean;
  onToggleWrapLines: () => void;
  fontSize: number;
  onChangeFontSize: (delta: number) => void;
  onCopyCode: (content: string, fileName: string) => void;
  onOpenInVsCode: (path: string) => void;
}

export function CodeInspectorBody({
  workspaces,
  openTabs,
  activeTabPath,
  onSelectTab,
  onCloseTab,
  wrapLines,
  onToggleWrapLines,
  fontSize,
  onChangeFontSize,
  onCopyCode,
  onOpenInVsCode,
}: CodeInspectorBodyProps) {
  const activeTab = openTabs.find((t) => t.path === activeTabPath) ?? openTabs[0] ?? null;
  const activeWs = activeTab
    ? workspaces.find((w) => w.id === activeTab.workspaceId)
    : null;
  const fileNode =
    activeWs && activeTab ? findFileByPath(activeWs.files, activeTab.path) : null;

  if (!activeTab || !fileNode) {
    return (
      <div className="flex h-full flex-col items-center justify-center bg-[#121418]/40">
        <WafaEmptyState
          compact
          icon={<FileCode2 className="h-4 w-4" strokeWidth={1.5} />}
          title="Select a file to inspect it"
          description="Click any file in the Explorer tree or a file-write badge in the conversation."
        />
      </div>
    );
  }

  const content = fileNode.content ?? '';
  const breadcrumbSegments = [activeWs?.name ?? 'workspace', ...fileNode.path.split('/')];

  return (
    <div className="flex h-full flex-col overflow-hidden bg-[#121418]/50">
      {/* Closable File Tabs */}
      <div
        role="tablist"
        aria-label="Open files"
        className="flex shrink-0 items-center overflow-x-auto border-b border-[#252A34] bg-[#181B20]"
      >
        {openTabs.map((tab) => {
          const isActive = tab.path === activeTab.path;
          return (
            <div
              key={`${tab.workspaceId}:${tab.path}`}
              role="tab"
              aria-selected={isActive}
              onMouseDown={(e) => {
                if (e.button === 1) {
                  e.preventDefault();
                  onCloseTab(tab.path);
                }
              }}
              className={`group flex h-8 shrink-0 items-center gap-1.5 border-r border-[#252A34] px-2.5 text-[12px] transition-colors ${
                isActive
                  ? 'bg-[#28303D] text-[#E4E1D8]'
                  : 'bg-[#181B20] text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
              }`}
            >
              <button
                type="button"
                onClick={() => onSelectTab(tab.path)}
                className="flex items-center gap-1.5 whitespace-nowrap focus:outline-none"
              >
                {tab.modified && (
                  <span
                    className="h-1.5 w-1.5 rounded-full bg-[#E3B766]"
                    title="Modified by Wafa AI"
                  />
                )}
                <span className="font-code text-[11.5px]">{tab.name}</span>
              </button>
              <button
                type="button"
                onClick={() => onCloseTab(tab.path)}
                aria-label={`Close ${tab.name}`}
                title="Close tab (middle-click also closes)"
                className="rounded p-0.5 text-[#6F7480] opacity-70 hover:bg-[#1E222A] hover:text-[#E4E1D8] hover:opacity-100"
              >
                <X className="h-3 w-3" strokeWidth={1.5} />
              </button>
            </div>
          );
        })}
      </div>

      {/* Inspector Toolbar */}
      <div className="flex shrink-0 items-center justify-between gap-2 border-b border-[#252A34] bg-[#181B20]/90 px-2.5 py-1.5">
        <div className="flex items-center gap-1">
          <WafaButton
            variant="ghost"
            compact
            onClick={() => onCopyCode(content, fileNode.name)}
            title="Copy Code"
            shortcut="Cmd+Shift+C"
          >
            <Copy className="h-3.5 w-3.5" strokeWidth={1.5} />
            <span>Copy Code</span>
          </WafaButton>
          <WafaButton
            variant="ghost"
            compact
            onClick={() => onOpenInVsCode(fileNode.path)}
            title="Open in VS Code"
          >
            <ExternalLink className="h-3.5 w-3.5" strokeWidth={1.5} />
            <span>VS Code</span>
          </WafaButton>
        </div>

        <div className="flex items-center gap-1">
          <WafaButton
            variant="icon"
            onClick={onToggleWrapLines}
            aria-label="Toggle wrap lines"
            aria-pressed={wrapLines}
            title={wrapLines ? 'Disable line wrap' : 'Wrap lines'}
            className={`h-7 w-7 ${wrapLines ? 'bg-[#28303D] text-[#7CB4E6]' : ''}`}
          >
            <WrapText className="h-3.5 w-3.5" strokeWidth={1.5} />
          </WafaButton>

          <div className="flex items-center rounded-[6px] border border-[#252A34] bg-[#1E222A]">
            <button
              type="button"
              onClick={() => onChangeFontSize(-1)}
              aria-label="Decrease code font size"
              title="Decrease font size"
              className="flex h-6 w-6 items-center justify-center text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]"
            >
              <Minus className="h-3 w-3" strokeWidth={1.5} />
            </button>
            <span className="px-1.5 text-[11px] text-[#A8A59B] tabular-nums">
              {fontSize}
            </span>
            <button
              type="button"
              onClick={() => onChangeFontSize(1)}
              aria-label="Increase code font size"
              title="Increase font size"
              className="flex h-6 w-6 items-center justify-center text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]"
            >
              <Plus className="h-3 w-3" strokeWidth={1.5} />
            </button>
          </div>
        </div>
      </div>

      {/* Scrollable Code Viewport with Sticky Breadcrumb */}
      <div className="flex-1 overflow-auto">
        <div className="sticky top-0 z-10 flex items-center gap-1 border-b border-[#252A34] bg-[#121418]/95 px-3 py-1.5 text-[11px] text-[#6F7480] backdrop-blur-sm">
          {breadcrumbSegments.map((seg, i) => (
            <React.Fragment key={i}>
              {i > 0 && <ChevronRight className="h-3 w-3 shrink-0" strokeWidth={1.5} />}
              <span
                className={
                  i === breadcrumbSegments.length - 1
                    ? 'font-code text-[#E4E1D8]'
                    : 'truncate'
                }
              >
                {seg}
              </span>
            </React.Fragment>
          ))}
        </div>

        <div className="px-2 py-3">
          <HighlightedCodeLines
            code={content}
            language={fileNode.language ?? 'dart'}
            showLineNumbers
            wrapLines={wrapLines}
            fontSize={fontSize}
          />
        </div>
      </div>
    </div>
  );
}

interface RightPanelProps {
  width: number;
  viewMode: ExplorerViewMode;
  onChangeViewMode: (mode: ExplorerViewMode) => void;
  splitRatio: number;
  onChangeSplitRatio: (ratio: number) => void;
  workspaces: WorkspaceProject[];
  activeWorkspaceId: string;
  onSelectWorkspace: (id: string) => void;
  openTabs: OpenFileTab[];
  activeTabPath: string | null;
  onOpenFile: (workspaceId: string, filePath: string) => void;
  onSelectTab: (path: string) => void;
  onCloseTab: (path: string) => void;
  wrapLines: boolean;
  onToggleWrapLines: () => void;
  fontSize: number;
  onChangeFontSize: (delta: number) => void;
  onRefreshWorkspace: () => void;
  onScaffoldFirstWorkspace: () => void;
  onToast: (message: string, tone?: 'info' | 'success' | 'warning' | 'error') => void;
  isLoading: boolean;
}

export function RightPanel({
  width,
  viewMode,
  onChangeViewMode,
  splitRatio,
  onChangeSplitRatio,
  workspaces,
  activeWorkspaceId,
  onSelectWorkspace,
  openTabs,
  activeTabPath,
  onOpenFile,
  onSelectTab,
  onCloseTab,
  wrapLines,
  onToggleWrapLines,
  fontSize,
  onChangeFontSize,
  onRefreshWorkspace,
  onScaffoldFirstWorkspace,
  onToast,
  isLoading,
}: RightPanelProps) {
  const [expandedFolders, setExpandedFolders] = useState<Record<string, boolean>>({
    docs: true,
    lib: true,
    'lib/core': true,
    'lib/core/theme': true,
    'lib/features': true,
    'lib/features/agent': true,
    'lib/features/agent/domain': true,
    'lib/features/shell': true,
    'lib/features/shell/presentation': true,
    'lib/shared': true,
    'lib/shared/widgets': true,
    supabase: true,
    src: true,
  });

  const [contextMenu, setContextMenu] = useState<{
    x: number;
    y: number;
    node: FileNode;
  } | null>(null);

  const panelRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!contextMenu) return;
    const close = () => setContextMenu(null);
    window.addEventListener('click', close);
    window.addEventListener('keydown', close);
    return () => {
      window.removeEventListener('click', close);
      window.removeEventListener('keydown', close);
    };
  }, [contextMenu]);

  const activeWorkspace =
    workspaces.find((w) => w.id === activeWorkspaceId) ?? workspaces[0] ?? null;

  const toggleFolder = (path: string) => {
    setExpandedFolders((prev) => ({ ...prev, [path]: !prev[path] }));
  };

  const handleVerticalDrag = (e: React.MouseEvent) => {
    e.preventDefault();
    const container = panelRef.current;
    if (!container) return;
    const rect = container.getBoundingClientRect();
    const headerOffset = 40;
    const usableHeight = rect.height - headerOffset;

    const onMove = (ev: MouseEvent) => {
      const relativeY = ev.clientY - rect.top - headerOffset;
      const ratio = Math.min(0.78, Math.max(0.22, relativeY / usableHeight));
      onChangeSplitRatio(ratio);
    };
    const onUp = () => {
      window.removeEventListener('mousemove', onMove);
      window.removeEventListener('mouseup', onUp);
    };
    window.addEventListener('mousemove', onMove);
    window.addEventListener('mouseup', onUp);
  };

  const renderFileIcon = (node: FileNode, isOpen: boolean) => {
    if (node.type === 'folder') {
      return isOpen ? (
        <FolderOpen className="h-3.5 w-3.5 shrink-0 text-[#7CB4E6]/85" strokeWidth={1.5} />
      ) : (
        <Folder className="h-3.5 w-3.5 shrink-0 text-[#A8A59B]" strokeWidth={1.5} />
      );
    }
    if (node.name.endsWith('.yaml') || node.name.endsWith('.json')) {
      return <FileJson className="h-3.5 w-3.5 shrink-0 text-[#E3B766]" strokeWidth={1.5} />;
    }
    if (node.name.endsWith('.md')) {
      return <FileText className="h-3.5 w-3.5 shrink-0 text-[#A8A59B]" strokeWidth={1.5} />;
    }
    return <FileCode2 className="h-3.5 w-3.5 shrink-0 text-[#7CB4E6]" strokeWidth={1.5} />;
  };

  const renderTreeNodes = (nodes: FileNode[], depth = 0): React.ReactNode => {
    return nodes.map((node) => {
      const isFolder = node.type === 'folder';
      const isExpanded = Boolean(expandedFolders[node.path]);
      const isSelected = !isFolder && node.path === activeTabPath;

      return (
        <div key={node.id}>
          <button
            type="button"
            onClick={() => {
              if (isFolder) {
                toggleFolder(node.path);
              } else if (activeWorkspace) {
                onOpenFile(activeWorkspace.id, node.path);
                if (viewMode === 'tree') {
                  onChangeViewMode('split');
                }
              }
            }}
            onContextMenu={(e) => {
              e.preventDefault();
              setContextMenu({ x: e.clientX, y: e.clientY, node });
            }}
            style={{ paddingLeft: `${10 + depth * 14}px` }}
            className={`group flex h-7 w-full items-center gap-1.5 rounded-[6px] pr-2 text-left text-[12px] transition-colors duration-120 ${
              isSelected
                ? 'bg-[#28303D] text-[#E4E1D8]'
                : node.statusFlag
                  ? 'text-[#E4E1D8] hover:bg-[#232833]'
                  : 'text-[#A8A59B] hover:bg-[#232833] hover:text-[#E4E1D8]'
            }`}
          >
            {isFolder ? (
              isExpanded ? (
                <ChevronDown className="h-3 w-3 shrink-0 text-[#6F7480]" strokeWidth={1.5} />
              ) : (
                <ChevronRight className="h-3 w-3 shrink-0 text-[#6F7480]" strokeWidth={1.5} />
              )
            ) : (
              <span className="w-3 shrink-0" aria-hidden="true" />
            )}

            {renderFileIcon(node, isExpanded)}

            <span
              className={`truncate flex-1 ${
                node.statusFlag === 'modified' ? 'text-[#E3B766]' : ''
              }`}
            >
              {node.name}
            </span>

            {node.statusFlag === 'new' && (
              <span
                className="flex items-center gap-1 text-[10px] font-medium text-[#8DBE9B]"
                title="Created by Wafa AI"
              >
                <span className="h-1.5 w-1.5 rounded-full bg-[#8DBE9B]" />
                <span>new</span>
              </span>
            )}
            {node.statusFlag === 'modified' && (
              <span
                className="h-1.5 w-1.5 rounded-full bg-[#E3B766]"
                title="Modified by Wafa AI"
              />
            )}
          </button>

          {isFolder && isExpanded && node.children && (
            <div>{renderTreeNodes(node.children, depth + 1)}</div>
          )}
        </div>
      );
    });
  };

  return (
    <aside
      ref={panelRef}
      aria-label="Workspace Explorer and Code Inspector"
      style={{ width }}
      className="relative flex h-full shrink-0 flex-col border-l border-[#252A34] bg-[#181B20]"
    >
      {/* Top Mode Toggle & Workspace Controls */}
      <div className="flex h-10 shrink-0 items-center justify-between gap-2 border-b border-[#252A34] px-2.5">
        <div
          role="group"
          aria-label="Right pane view mode"
          className="inline-flex items-center rounded-[6px] border border-[#252A34] bg-[#121418] p-0.5"
        >
          {(['split', 'tree', 'code'] as ExplorerViewMode[]).map((mode) => (
            <button
              key={mode}
              type="button"
              onClick={() => onChangeViewMode(mode)}
              className={`rounded-[4px] px-2 py-0.5 text-[11px] font-medium capitalize transition-colors ${
                viewMode === mode
                  ? 'bg-[#28303D] text-[#E4E1D8]'
                  : 'text-[#6F7480] hover:text-[#E4E1D8]'
              }`}
            >
              {mode}
            </button>
          ))}
        </div>

        <div className="flex items-center gap-0.5">
          <WafaButton
            variant="icon"
            onClick={onRefreshWorkspace}
            aria-label="Refresh workspace tree"
            title="Refresh workspace tree"
            className="h-7 w-7"
          >
            <RefreshCw className="h-3.5 w-3.5" strokeWidth={1.5} />
          </WafaButton>
          <WafaButton
            variant="icon"
            onClick={() =>
              onToast(
                activeWorkspace
                  ? `Revealed ${activeWorkspace.rootPath} in Finder`
                  : 'Opened ~/workspaces in Finder',
                'info',
              )
            }
            aria-label="Open workspace in Finder"
            title="Open in Finder"
            className="h-7 w-7"
          >
            <ExternalLink className="h-3.5 w-3.5" strokeWidth={1.5} />
          </WafaButton>
        </div>
      </div>

      {/* Explorer Tree Pane */}
      {(viewMode === 'split' || viewMode === 'tree') && (
        <div
          style={
            viewMode === 'split'
              ? { height: `${Math.round(splitRatio * 100)}%` }
              : { flex: 1 }
          }
          className="flex min-h-[120px] flex-col overflow-hidden"
        >
          {/* Workspace Selector */}
          <div className="flex shrink-0 items-center justify-between gap-2 border-b border-[#252A34] px-2.5 py-2">
            {workspaces.length > 0 && activeWorkspace ? (
              <label className="flex w-full items-center gap-1.5">
                <span className="sr-only">Active workspace</span>
                <select
                  value={activeWorkspace.id}
                  onChange={(e) => onSelectWorkspace(e.target.value)}
                  className="h-7 w-full rounded-[6px] border border-[#252A34] bg-[#1E222A] px-2 font-code text-[12px] text-[#E4E1D8] focus:border-[#7CB4E6] focus:outline-none"
                >
                  {workspaces.map((ws) => (
                    <option key={ws.id} value={ws.id}>
                      workspaces/{ws.name}
                    </option>
                  ))}
                </select>
              </label>
            ) : (
              <span className="text-[11px] font-semibold uppercase tracking-[0.06em] text-[#6F7480]">
                workspaces/
              </span>
            )}
          </div>

          <div className="flex-1 overflow-y-auto px-1.5 py-2">
            {isLoading ? (
              <div className="space-y-2.5 px-2 py-1" aria-label="Loading workspace tree">
                <SkeletonLine width="60%" height={12} />
                <SkeletonLine width="78%" height={12} className="ml-3" />
                <SkeletonLine width="70%" height={12} className="ml-6" />
                <SkeletonLine width="64%" height={12} className="ml-6" />
                <SkeletonLine width="55%" height={12} className="ml-3" />
              </div>
            ) : !activeWorkspace ? (
              <WafaEmptyState
                compact
                icon={<FolderPlus className="h-4 w-4" strokeWidth={1.5} />}
                title="No workspaces yet"
                description="Ask Wafa to scaffold a Flutter or backend project under ~/workspaces."
                action={
                  <WafaButton
                    variant="secondary"
                    compact
                    onClick={onScaffoldFirstWorkspace}
                  >
                    Scaffold Flutter Workspace
                  </WafaButton>
                }
              />
            ) : (
              <div role="tree" aria-label={`Files in ${activeWorkspace.name}`}>
                {renderTreeNodes(activeWorkspace.files)}
              </div>
            )}
          </div>
        </div>
      )}

      {/* Draggable Vertical Splitter when Split mode is active */}
      {viewMode === 'split' && (
        <div
          role="separator"
          aria-orientation="horizontal"
          aria-label="Resize Explorer and Code Inspector"
          onMouseDown={handleVerticalDrag}
          className="group flex h-2 shrink-0 cursor-row-resize items-center justify-center border-y border-[#252A34] bg-[#181B20] hover:bg-[#232833]"
        >
          <span className="h-[2px] w-8 rounded-full bg-[#343B48] group-hover:bg-[#7CB4E6] transition-colors" />
        </div>
      )}

      {/* Code Inspector Pane */}
      {(viewMode === 'split' || viewMode === 'code') && (
        <div className="flex min-h-[160px] flex-1 flex-col overflow-hidden">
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
      )}

      {/* Right-Click Context Menu */}
      {contextMenu && (
        <div
          role="menu"
          style={{
            position: 'fixed',
            top: Math.min(contextMenu.y, window.innerHeight - 130),
            left: Math.min(contextMenu.x, window.innerWidth - 190),
            boxShadow: '0 8px 24px rgba(0, 0, 0, 0.35)',
          }}
          className="z-50 w-[180px] rounded-[10px] border border-[#343B48] bg-[#1E222A] p-1.5 text-[12px]"
        >
          <button
            type="button"
            role="menuitem"
            onClick={() => {
              const fullPath = `${activeWorkspace?.rootPath ?? '~/workspaces'}/${contextMenu.node.path}`;
              navigator.clipboard?.writeText(fullPath).catch(() => {});
              onToast(`Copied path: ${contextMenu.node.path}`, 'success');
              setContextMenu(null);
            }}
            className="flex w-full items-center gap-2 rounded-[6px] px-2.5 py-1.5 text-left text-[#E4E1D8] hover:bg-[#232833]"
          >
            <Copy className="h-3.5 w-3.5 text-[#A8A59B]" strokeWidth={1.5} />
            <span>Copy path</span>
          </button>
          <button
            type="button"
            role="menuitem"
            onClick={() => {
              onToast(`Revealed ${contextMenu.node.name} in Finder`, 'info');
              setContextMenu(null);
            }}
            className="flex w-full items-center gap-2 rounded-[6px] px-2.5 py-1.5 text-left text-[#E4E1D8] hover:bg-[#232833]"
          >
            <ExternalLink className="h-3.5 w-3.5 text-[#A8A59B]" strokeWidth={1.5} />
            <span>Reveal in Finder</span>
          </button>
          <button
            type="button"
            role="menuitem"
            onClick={() => {
              onToast(`Opened ${contextMenu.node.name} in VS Code`, 'info');
              setContextMenu(null);
            }}
            className="flex w-full items-center gap-2 rounded-[6px] px-2.5 py-1.5 text-left text-[#E4E1D8] hover:bg-[#232833]"
          >
            <Code2 className="h-3.5 w-3.5 text-[#A8A59B]" strokeWidth={1.5} />
            <span>Open in VS Code</span>
          </button>
        </div>
      )}
    </aside>
  );
}
