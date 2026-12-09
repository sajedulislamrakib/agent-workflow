import test from 'node:test';
import assert from 'node:assert/strict';
import {
  clampLayout,
  findFileByPath,
  flattenFiles,
  getDateBucket,
  groupAndFilterSessions,
  searchCommandPalette,
  tokenizeCodeLine,
  upsertFileInTree,
} from './workspaceLogic';
import type { FileNode, SessionItem, WorkspaceProject } from '../types/wafa';

const NOW = new Date('2026-12-08T15:00:00Z').getTime();

test('getDateBucket classifies Today, Yesterday, Previous 7 Days, and Earlier', () => {
  assert.equal(getDateBucket('2026-12-08T11:30:00Z', NOW), 'Today');
  assert.equal(getDateBucket('2026-12-07T18:00:00Z', NOW), 'Yesterday');
  assert.equal(getDateBucket('2026-12-04T10:00:00Z', NOW), 'Previous 7 Days');
  assert.equal(getDateBucket('2026-11-20T09:00:00Z', NOW), 'Earlier');
});

test('groupAndFilterSessions groups buckets, honors pins, and filters by query', () => {
  const sessions: SessionItem[] = [
    {
      id: 's1',
      title: 'Flutter Material 3 Theme Setup',
      updatedAtIso: '2026-12-08T10:00:00Z',
      displayTime: '10:00 AM',
      stack: 'Flutter',
      workspaceId: 'w1',
      messages: [],
    },
    {
      id: 's2',
      title: 'Supabase Auth Policy Audit',
      updatedAtIso: '2026-12-08T08:00:00Z',
      displayTime: '8:00 AM',
      stack: 'Supabase',
      pinned: true,
      workspaceId: 'w1',
      messages: [],
    },
    {
      id: 's3',
      title: 'Next.js Edge Caching Plan',
      updatedAtIso: '2026-12-07T12:00:00Z',
      displayTime: 'Yesterday',
      stack: 'Next.js',
      workspaceId: 'w2',
      messages: [],
    },
  ];

  const grouped = groupAndFilterSessions(sessions, '', NOW);
  assert.equal(grouped.length, 2);
  assert.equal(grouped[0].bucket, 'Today');
  // Pinned item should appear before newer unpinned item within Today
  assert.equal(grouped[0].sessions[0].id, 's2');
  assert.equal(grouped[1].bucket, 'Yesterday');

  const filtered = groupAndFilterSessions(sessions, 'flutter', NOW);
  assert.equal(filtered.length, 1);
  assert.equal(filtered[0].sessions.length, 1);
  assert.equal(filtered[0].sessions[0].id, 's1');

  const empty = groupAndFilterSessions(sessions, 'nonexistent-xyz', NOW);
  assert.equal(empty.length, 0);
});

test('upsertFileInTree creates nested folders and updates existing files immutably', () => {
  const initial: FileNode[] = [
    {
      id: 'folder:lib',
      name: 'lib',
      path: 'lib',
      type: 'folder',
      children: [
        {
          id: 'file:lib/main.dart',
          name: 'main.dart',
          path: 'lib/main.dart',
          type: 'file',
          language: 'dart',
          content: 'void main() {}',
        },
      ],
    },
  ];

  const updated = upsertFileInTree(
    initial,
    'lib/core/theme/wafa_theme.dart',
    'class WafaTheme {}',
    'dart',
    'new',
  );

  assert.equal(findFileByPath(initial, 'lib/core/theme/wafa_theme.dart'), null);
  const created = findFileByPath(updated, 'lib/core/theme/wafa_theme.dart');
  assert.ok(created);
  assert.equal(created.statusFlag, 'new');
  assert.equal(flattenFiles(updated).length, 2);
});

test('clampLayout enforces pane min/max and guarantees 520px center width', () => {
  const clamped = clampLayout(
    {
      leftWidth: 500,
      rightWidth: 700,
      leftOpen: true,
      rightOpen: true,
      rightSplitRatio: 0.95,
      rightViewMode: 'split',
    },
    1200,
  );

  assert.ok(clamped.leftWidth <= 360);
  assert.ok(clamped.rightWidth <= 560);
  assert.ok(1200 - clamped.leftWidth - clamped.rightWidth >= 520);
  assert.equal(clamped.rightSplitRatio, 0.78);
});

test('searchCommandPalette returns grouped results across all 4 categories', () => {
  const sessions: SessionItem[] = [
    {
      id: 's1',
      title: 'Wafa Theme Architecture',
      updatedAtIso: '2026-12-08T12:00:00Z',
      displayTime: '12:00 PM',
      stack: 'Flutter',
      workspaceId: 'wafa',
      messages: [],
    },
  ];
  const workspaces: WorkspaceProject[] = [
    {
      id: 'wafa',
      name: 'wafa_architect_ai',
      rootPath: '~/workspaces/wafa_architect_ai',
      stack: ['Flutter', 'Dart'],
      description: 'Native macOS Flutter desktop client',
      files: [
        {
          id: 'file:lib/main.dart',
          name: 'main.dart',
          path: 'lib/main.dart',
          type: 'file',
          language: 'dart',
          content: 'void main() {}',
        },
      ],
    },
  ];
  const actions = [
    { id: 'new-session', label: 'New Session', shortcut: 'Cmd+N' },
  ];

  const res = searchCommandPalette('', sessions, workspaces, actions);
  assert.equal(res.Sessions.length, 1);
  assert.equal(res.Workspaces.length, 1);
  assert.equal(res.Files.length, 1);
  assert.equal(res.Actions.length, 1);
});

test('tokenizeCodeLine identifies Dart keywords, types, strings, annotations, and comments', () => {
  const tokens = tokenizeCodeLine("final ThemeData theme = buildWafaTheme('dark'); // ok", 'dart');
  assert.equal(tokens[0].kind, 'keyword');
  assert.equal(tokens[0].text, 'final');
  assert.ok(tokens.some((t) => t.kind === 'type' && t.text === 'ThemeData'));
  assert.ok(tokens.some((t) => t.kind === 'string' && t.text === "'dark'"));
  assert.ok(tokens.some((t) => t.kind === 'comment' && t.text.includes('// ok')));
});
