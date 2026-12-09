import type {
  DateBucket,
  FileNode,
  PersistedLayout,
  SessionItem,
  WorkspaceProject,
} from '../types/wafa';

export const DATE_BUCKET_ORDER: DateBucket[] = [
  'Today',
  'Yesterday',
  'Previous 7 Days',
  'Earlier',
];

export function getDateBucket(isoDate: string, nowMs: number = Date.now()): DateBucket {
  const target = new Date(isoDate);
  const now = new Date(nowMs);

  const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  const startOfTarget = new Date(
    target.getFullYear(),
    target.getMonth(),
    target.getDate(),
  ).getTime();

  const diffDays = Math.floor((startOfToday - startOfTarget) / (1000 * 60 * 60 * 24));

  if (diffDays <= 0) return 'Today';
  if (diffDays === 1) return 'Yesterday';
  if (diffDays <= 7) return 'Previous 7 Days';
  return 'Earlier';
}

export interface SessionGroup {
  bucket: DateBucket;
  sessions: SessionItem[];
}

export function groupAndFilterSessions(
  sessions: SessionItem[],
  query: string,
  nowMs: number = Date.now(),
): SessionGroup[] {
  const normalized = query.trim().toLowerCase();

  const filtered = normalized
    ? sessions.filter(
        (s) =>
          s.title.toLowerCase().includes(normalized) ||
          s.stack.toLowerCase().includes(normalized),
      )
    : sessions;

  const sorted = [...filtered].sort((a, b) => {
    if (Boolean(a.pinned) !== Boolean(b.pinned)) {
      return a.pinned ? -1 : 1;
    }
    return new Date(b.updatedAtIso).getTime() - new Date(a.updatedAtIso).getTime();
  });

  const map = new Map<DateBucket, SessionItem[]>();
  for (const bucket of DATE_BUCKET_ORDER) {
    map.set(bucket, []);
  }

  for (const session of sorted) {
    const bucket = getDateBucket(session.updatedAtIso, nowMs);
    map.get(bucket)!.push(session);
  }

  return DATE_BUCKET_ORDER.map((bucket) => ({
    bucket,
    sessions: map.get(bucket) ?? [],
  })).filter((g) => g.sessions.length > 0);
}

export function flattenFiles(nodes: FileNode[]): FileNode[] {
  const result: FileNode[] = [];
  const walk = (list: FileNode[]) => {
    for (const node of list) {
      if (node.type === 'file') {
        result.push(node);
      }
      if (node.children && node.children.length > 0) {
        walk(node.children);
      }
    }
  };
  walk(nodes);
  return result;
}

export function findFileByPath(nodes: FileNode[], targetPath: string): FileNode | null {
  const normalizedTarget = targetPath.replace(/^\/+/, '');
  for (const node of nodes) {
    if (node.type === 'file' && node.path.replace(/^\/+/, '') === normalizedTarget) {
      return node;
    }
    if (node.children) {
      const found = findFileByPath(node.children, normalizedTarget);
      if (found) return found;
    }
  }
  return null;
}

export function upsertFileInTree(
  nodes: FileNode[],
  filePath: string,
  content: string,
  language: string,
  statusFlag: 'new' | 'modified' = 'new',
): FileNode[] {
  const cleanPath = filePath.replace(/^\/+/, '');
  const segments = cleanPath.split('/').filter(Boolean);
  if (segments.length === 0) return nodes;

  const insertAt = (list: FileNode[], depth: number, prefix: string): FileNode[] => {
    const name = segments[depth];
    const currentPath = prefix ? `${prefix}/${name}` : name;
    const isLeaf = depth === segments.length - 1;

    const existingIdx = list.findIndex((n) => n.name === name);

    if (isLeaf) {
      const nextLeaf: FileNode = {
        id: `file:${currentPath}`,
        name,
        path: currentPath,
        type: 'file',
        language,
        content,
        statusFlag,
      };
      if (existingIdx >= 0) {
        const clone = [...list];
        clone[existingIdx] = { ...clone[existingIdx], ...nextLeaf };
        return clone;
      }
      return [...list, nextLeaf].sort(sortTreeNodes);
    }

    if (existingIdx >= 0 && list[existingIdx].type === 'folder') {
      const clone = [...list];
      clone[existingIdx] = {
        ...clone[existingIdx],
        children: insertAt(clone[existingIdx].children ?? [], depth + 1, currentPath),
      };
      return clone;
    }

    const newFolder: FileNode = {
      id: `folder:${currentPath}`,
      name,
      path: currentPath,
      type: 'folder',
      children: insertAt([], depth + 1, currentPath),
    };
    return [...list, newFolder].sort(sortTreeNodes);
  };

  return insertAt(nodes, 0, '');
}

function sortTreeNodes(a: FileNode, b: FileNode): number {
  if (a.type !== b.type) {
    return a.type === 'folder' ? -1 : 1;
  }
  return a.name.localeCompare(b.name);
}

export const LAYOUT_LIMITS = {
  leftMin: 220,
  leftMax: 360,
  leftDefault: 280,
  rightMin: 320,
  rightMax: 560,
  rightDefault: 380,
  centerMin: 520,
  splitMin: 0.22,
  splitMax: 0.78,
  splitDefault: 0.44,
};

export function clampLayout(
  layout: PersistedLayout,
  viewportWidth: number,
): PersistedLayout {
  let leftWidth = Math.min(
    LAYOUT_LIMITS.leftMax,
    Math.max(LAYOUT_LIMITS.leftMin, Math.round(layout.leftWidth)),
  );
  let rightWidth = Math.min(
    LAYOUT_LIMITS.rightMax,
    Math.max(LAYOUT_LIMITS.rightMin, Math.round(layout.rightWidth)),
  );
  const rightSplitRatio = Math.min(
    LAYOUT_LIMITS.splitMax,
    Math.max(LAYOUT_LIMITS.splitMin, Number(layout.rightSplitRatio.toFixed(3))),
  );

  const effectiveLeft = layout.leftOpen ? leftWidth : 0;
  const effectiveRight = layout.rightOpen ? rightWidth : 0;
  const availableCenter = viewportWidth - effectiveLeft - effectiveRight;

  if (availableCenter < LAYOUT_LIMITS.centerMin && viewportWidth > LAYOUT_LIMITS.centerMin) {
    const deficit = LAYOUT_LIMITS.centerMin - availableCenter;
    if (layout.rightOpen) {
      const shrinkRight = Math.min(deficit, rightWidth - LAYOUT_LIMITS.rightMin);
      rightWidth -= shrinkRight;
      const remaining = deficit - shrinkRight;
      if (remaining > 0 && layout.leftOpen) {
        const shrinkLeft = Math.min(remaining, leftWidth - LAYOUT_LIMITS.leftMin);
        leftWidth -= shrinkLeft;
      }
    } else if (layout.leftOpen) {
      const shrinkLeft = Math.min(deficit, leftWidth - LAYOUT_LIMITS.leftMin);
      leftWidth -= shrinkLeft;
    }
  }

  return {
    ...layout,
    leftWidth,
    rightWidth,
    rightSplitRatio,
  };
}

export interface PaletteActionItem {
  id: string;
  label: string;
  shortcut?: string;
  description?: string;
}

export interface CommandPaletteResult {
  category: 'Sessions' | 'Workspaces' | 'Files' | 'Actions';
  id: string;
  title: string;
  subtitle?: string;
  shortcut?: string;
  payload: Record<string, string>;
}

export function searchCommandPalette(
  query: string,
  sessions: SessionItem[],
  workspaces: WorkspaceProject[],
  actions: PaletteActionItem[],
): Record<'Sessions' | 'Workspaces' | 'Files' | 'Actions', CommandPaletteResult[]> {
  const q = query.trim().toLowerCase();
  const matches = (text: string) => !q || text.toLowerCase().includes(q);

  const sessionResults: CommandPaletteResult[] = sessions
    .filter((s) => matches(s.title) || matches(s.stack))
    .slice(0, 6)
    .map((s) => ({
      category: 'Sessions',
      id: `session:${s.id}`,
      title: s.title,
      subtitle: `${s.stack} · ${s.displayTime}`,
      payload: { sessionId: s.id },
    }));

  const workspaceResults: CommandPaletteResult[] = workspaces
    .filter((w) => matches(w.name) || matches(w.description) || w.stack.some(matches))
    .slice(0, 5)
    .map((w) => ({
      category: 'Workspaces',
      id: `workspace:${w.id}`,
      title: w.name,
      subtitle: w.rootPath,
      payload: { workspaceId: w.id },
    }));

  const fileResults: CommandPaletteResult[] = [];
  for (const ws of workspaces) {
    const files = flattenFiles(ws.files);
    for (const f of files) {
      if (matches(f.name) || matches(f.path)) {
        fileResults.push({
          category: 'Files',
          id: `file:${ws.id}:${f.path}`,
          title: f.name,
          subtitle: `${ws.name}/${f.path}`,
          payload: { workspaceId: ws.id, filePath: f.path },
        });
      }
      if (fileResults.length >= 8) break;
    }
    if (fileResults.length >= 8) break;
  }

  const actionResults: CommandPaletteResult[] = actions
    .filter((a) => matches(a.label) || (a.description ? matches(a.description) : false))
    .map((a) => ({
      category: 'Actions',
      id: `action:${a.id}`,
      title: a.label,
      subtitle: a.description,
      shortcut: a.shortcut,
      payload: { actionId: a.id },
    }));

  return {
    Sessions: sessionResults,
    Workspaces: workspaceResults,
    Files: fileResults,
    Actions: actionResults,
  };
}

export type CodeTokenKind =
  | 'plain'
  | 'keyword'
  | 'type'
  | 'string'
  | 'number'
  | 'comment'
  | 'annotation'
  | 'property';

export interface CodeToken {
  text: string;
  kind: CodeTokenKind;
}

const KEYWORDS = new Set([
  'import', 'export', 'from', 'class', 'extends', 'implements', 'with', 'mixin',
  'abstract', 'sealed', 'final', 'const', 'var', 'late', 'static', 'void', 'return',
  'if', 'else', 'for', 'in', 'while', 'switch', 'case', 'default', 'break', 'continue',
  'try', 'catch', 'finally', 'throw', 'async', 'await', 'yield', 'super', 'this',
  'new', 'true', 'false', 'null', 'required', 'factory', 'get', 'set', 'enum',
  'typedef', 'part', 'of', 'is', 'as', 'function', 'interface', 'type', 'let',
]);

export function tokenizeCodeLine(line: string, language: string = 'dart'): CodeToken[] {
  if (!line) return [{ text: '', kind: 'plain' }];

  const trimmed = line.trimStart();
  if (
    trimmed.startsWith('//') ||
    trimmed.startsWith('/*') ||
    trimmed.startsWith('*') ||
    (language === 'yaml' && trimmed.startsWith('#'))
  ) {
    return [{ text: line, kind: 'comment' }];
  }

  if (language === 'yaml') {
    const yamlMatch = line.match(/^(\s*)([\w.-]+)(:)(.*)$/);
    if (yamlMatch) {
      const [, indent, key, colon, rest] = yamlMatch;
      const tokens: CodeToken[] = [];
      if (indent) tokens.push({ text: indent, kind: 'plain' });
      tokens.push({ text: key, kind: 'keyword' });
      tokens.push({ text: colon, kind: 'plain' });
      if (rest) {
        tokens.push({
          text: rest,
          kind: rest.trim().startsWith("'") || rest.trim().startsWith('"') ? 'string' : 'type',
        });
      }
      return tokens;
    }
  }

  const tokens: CodeToken[] = [];
  let i = 0;
  while (i < line.length) {
    const ch = line[i];

    // Inline comment
    if (ch === '/' && line[i + 1] === '/') {
      tokens.push({ text: line.slice(i), kind: 'comment' });
      break;
    }

    // String literal
    if (ch === "'" || ch === '"' || ch === '`') {
      const quote = ch;
      let j = i + 1;
      while (j < line.length) {
        if (line[j] === '\\') {
          j += 2;
          continue;
        }
        if (line[j] === quote) {
          j += 1;
          break;
        }
        j += 1;
      }
      tokens.push({ text: line.slice(i, j), kind: 'string' });
      i = j;
      continue;
    }

    // Annotation (@override, @immutable)
    if (ch === '@' && /[A-Za-z_]/.test(line[i + 1] ?? '')) {
      let j = i + 1;
      while (j < line.length && /[A-Za-z0-9_]/.test(line[j])) j++;
      tokens.push({ text: line.slice(i, j), kind: 'annotation' });
      i = j;
      continue;
    }

    // Number or hex literal
    if (/[0-9]/.test(ch) && (i === 0 || !/[A-Za-z0-9_]/.test(line[i - 1]))) {
      let j = i;
      if (ch === '0' && (line[i + 1] === 'x' || line[i + 1] === 'X')) {
        j += 2;
        while (j < line.length && /[0-9a-fA-F]/.test(line[j])) j++;
      } else {
        while (j < line.length && /[0-9._]/.test(line[j])) j++;
      }
      tokens.push({ text: line.slice(i, j), kind: 'number' });
      i = j;
      continue;
    }

    // Identifier / Keyword / Type
    if (/[A-Za-z_$]/.test(ch)) {
      let j = i + 1;
      while (j < line.length && /[A-Za-z0-9_$]/.test(line[j])) j++;
      const word = line.slice(i, j);
      if (KEYWORDS.has(word)) {
        tokens.push({ text: word, kind: 'keyword' });
      } else if (/^[A-Z][A-Za-z0-9_]*$/.test(word)) {
        tokens.push({ text: word, kind: 'type' });
      } else if (line[j] === ':') {
        tokens.push({ text: word, kind: 'property' });
      } else {
        tokens.push({ text: word, kind: 'plain' });
      }
      i = j;
      continue;
    }

    // Plain character run
    let j = i + 1;
    while (
      j < line.length &&
      !/[A-Za-z0-9_$'"`@/]/.test(line[j])
    ) {
      j++;
    }
    tokens.push({ text: line.slice(i, j), kind: 'plain' });
    i = j;
  }

  return tokens;
}
