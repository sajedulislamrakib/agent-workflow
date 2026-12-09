import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/core/utils/date_buckets.dart';
import 'package:wafa_architect_ai/features/sessions/data/mock_session_repository.dart';
import 'package:wafa_architect_ai/features/sessions/domain/session_models.dart';
import 'package:wafa_architect_ai/features/sessions/presentation/sessions_sidebar.dart';

void main() {
  test('getDateBucket and groupAndFilterSessions classify and sort properly', () {
    final now = DateTime(2026, 12, 8, 15, 0);
    final sessions = [
      SessionItem(
        id: 's1',
        title: 'Flutter Material 3 Theme',
        updatedAt: DateTime(2026, 12, 8, 10, 0),
        displayTime: '10:00 AM',
        stack: 'Flutter',
        workspaceId: 'w1',
      ),
      SessionItem(
        id: 's2',
        title: 'Supabase RLS Policy',
        updatedAt: DateTime(2026, 12, 8, 8, 0),
        displayTime: '8:00 AM',
        stack: 'Supabase',
        pinned: true,
        workspaceId: 'w1',
      ),
      SessionItem(
        id: 's3',
        title: 'LangGraph SSE Heartbeat',
        updatedAt: DateTime(2026, 12, 7, 12, 0),
        displayTime: 'Yesterday',
        stack: 'Node.js',
        workspaceId: 'w2',
      ),
      SessionItem(
        id: 's4',
        title: 'Next.js Cache Tags',
        updatedAt: DateTime(2026, 12, 4, 12, 0),
        displayTime: '4d ago',
        stack: 'Next.js',
        workspaceId: 'w1',
      ),
      SessionItem(
        id: 's5',
        title: 'AST Chunking',
        updatedAt: DateTime(2026, 11, 20, 9, 0),
        displayTime: 'Nov 20',
        stack: 'Dart',
        workspaceId: 'w1',
      ),
    ];

    final groups = groupAndFilterSessions(sessions, '', now: now);
    expect(groups.map((g) => g.bucket).toList(), [
      DateBucket.today,
      DateBucket.yesterday,
      DateBucket.previous7Days,
      DateBucket.earlier,
    ]);
    // Pinned item sorts before newer unpinned item within Today.
    expect(groups.first.sessions.first.id, 's2');

    final filtered = groupAndFilterSessions(sessions, 'flutter', now: now);
    expect(filtered.length, 1);
    expect(filtered.first.sessions.single.id, 's1');
  });

  testWidgets('SessionsSidebar renders groups and triggers hover actions',
      (tester) async {
    final sessions = const MockSessionRepository().loadInitialSessions();
    final searchController = TextEditingController();
    final searchFocus = FocusNode();
    addTearDown(searchController.dispose);
    addTearDown(searchFocus.dispose);

    String? pinnedId;
    String? deletedId;
    String searchText = '';

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 280,
            height: 700,
            child: StatefulBuilder(
              builder: (context, setState) {
                return SessionsSidebar(
                  sessions: sessions,
                  activeSessionId: sessions.first.id,
                  searchController: searchController,
                  searchFocusNode: searchFocus,
                  searchQuery: searchText,
                  onSearchChanged: (q) => setState(() => searchText = q),
                  onSelectSession: (_) {},
                  onNewSession: () {},
                  onTogglePin: (id) => pinnedId = id,
                  onRenameSession: (_, _) {},
                  onDeleteSession: (id) => deletedId = id,
                  onOpenSettings: () {},
                  onToggleStateSwitcher: () {},
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('YESTERDAY'), findsOneWidget);
    expect(find.text('PREVIOUS 7 DAYS'), findsOneWidget);
    expect(find.text('EARLIER'), findsOneWidget);

    // Hover the first session row to reveal Pin/Rename/Delete actions.
    final firstRow = find.byKey(ValueKey('session-${sessions.first.id}'));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(firstRow));
    await tester.pumpAndSettle();

    await tester.tap(
      find.bySemanticsLabel('Unpin ${sessions.first.title}'),
    );
    expect(pinnedId, sessions.first.id);

    await tester.tap(
      find.bySemanticsLabel('Delete ${sessions.first.title}'),
    );
    expect(deletedId, sessions.first.id);

    // Filter via search field.
    await tester.enterText(find.byType(TextField), 'Supabase');
    await tester.pumpAndSettle();
    expect(find.text('Supabase RLS & Offline Sync Queue'), findsOneWidget);
    expect(find.text('LangGraph SSE Backpressure & Heartbeat'), findsNothing);
  });
}
