import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/shell/domain/shell_models.dart';
import 'package:wafa_architect_ai/features/workspace/data/local_workspace_repository.dart';
import 'fakes/mock_workspace_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_models.dart';
import 'package:wafa_architect_ai/features/workspace/presentation/project_header_bar.dart';
import 'package:wafa_architect_ai/features/workspace/presentation/right_panel.dart';
import 'package:wafa_architect_ai/features/workspace/presentation/workspace_tree.dart';

void main() {
  test('LocalWorkspaceRepository reads real directory tree and file contents',
      () async {
    final tempRoot = await Directory.systemTemp.createTemp('wafa_ws_test_');
    addTearDown(() async {
      if (await tempRoot.exists()) await tempRoot.delete(recursive: true);
    });

    final appDir = Directory('${tempRoot.path}/demo_app/lib');
    await appDir.create(recursive: true);
    await File('${tempRoot.path}/demo_app/pubspec.yaml')
        .writeAsString('name: demo_app\n');
    await File('${appDir.path}/main.dart')
        .writeAsString('void main() {}\n');

    final repo = LocalWorkspaceRepository(rootPath: tempRoot.path);
    final workspaces = await repo.loadWorkspaces();

    expect(workspaces.length, 1);
    expect(workspaces.first.name, 'demo_app');
    expect(workspaces.first.isLocalDisk, isTrue);
    expect(workspaces.first.stack, contains('Flutter'));

    final content = await repo.readFileContent(workspaces.first, 'lib/main.dart');
    expect(content, 'void main() {}\n');
  });

  testWidgets('WorkspaceTree expands and collapses folders on tap',
      (tester) async {
    final ws = buildMockWorkspaces().first;
    final expanded = <String>{'lib'};
    String? openedFile;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 600,
            child: StatefulBuilder(
              builder: (context, setState) {
                return WorkspaceTree(
                  workspace: ws,
                  expandedFolders: expanded,
                  activeFilePath: null,
                  onToggleFolder: (path) {
                    setState(() {
                      if (!expanded.add(path)) expanded.remove(path);
                    });
                  },
                  onOpenFile: (path) => openedFile = path,
                  onCopyPath: (_) {},
                  onRevealInFinder: (_) {},
                  onOpenInVsCode: (_) {},
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // `lib` is initially expanded, so `main.dart` is visible.
    expect(find.text('main.dart'), findsOneWidget);

    // Tap `lib` folder to collapse it.
    await tester.tap(find.text('lib'));
    await tester.pumpAndSettle();
    expect(find.text('main.dart'), findsNothing);

    // Tap `lib` again to expand it, then tap `main.dart` to open.
    await tester.tap(find.text('lib'));
    await tester.pumpAndSettle();
    expect(find.text('main.dart'), findsOneWidget);

    await tester.tap(find.text('main.dart'));
    expect(openedFile, 'lib/main.dart');
  });

  testWidgets('RightPanel switches between Split, Tree, and Code modes',
      (tester) async {
    final workspaces = buildMockWorkspaces();
    var mode = ExplorerViewMode.split;
    var wrap = false;
    var fontSize = 13.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 800,
            child: StatefulBuilder(
              builder: (context, setState) {
                return RightPanel(
                  viewMode: mode,
                  splitRatio: 0.44,
                  workspaces: workspaces,
                  activeWorkspaceId: workspaces.first.id,
                  expandedFolders: const {'lib', 'lib/core', 'lib/core/theme'},
                  openTabs: const [
                    OpenFileTab(
                      workspaceId: 'ws-wafa-architect',
                      path: 'lib/core/theme/wafa_theme.dart',
                      name: 'wafa_theme.dart',
                      language: 'dart',
                      modified: true,
                    ),
                  ],
                  activeTabPath: 'lib/core/theme/wafa_theme.dart',
                  wrapLines: wrap,
                  fontSize: fontSize,
                  isLoading: false,
                  onChangeViewMode: (next) => setState(() => mode = next),
                  onChangeSplitRatio: (_) {},
                  onSelectWorkspace: (_) {},
                  onToggleFolder: (_) {},
                  onOpenFile: (_, _) {},
                  onSelectTab: (_) {},
                  onCloseTab: (_) {},
                  onToggleWrapLines: () => setState(() => wrap = !wrap),
                  onChangeFontSize: (d) => setState(() => fontSize += d),
                  onRefreshWorkspace: () {},
                  onScaffoldFirstWorkspace: () {},
                  onCopyCode: (_, _) {},
                  onCopyPath: (_, _) {},
                  onRevealInFinder: (_, _) {},
                  onOpenInVsCode: (_, _) {},
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('wafa_theme.dart'), findsWidgets);
    expect(find.text('Copy Code'), findsOneWidget);

    await tester.tap(find.text('Tree'));
    await tester.pumpAndSettle();
    expect(find.text('Copy Code'), findsNothing);

    await tester.tap(find.text('Code'));
    await tester.pumpAndSettle();
    expect(find.text('Copy Code'), findsOneWidget);
  });

  testWidgets(
      'ProjectHeaderBar shows truncated path + backend chip and fires callbacks',
      (tester) async {
    var selectedFolder = false;
    var copied = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: ProjectHeaderBar(
            activeProjectPath: '/Users/me/Developer/Company/sanchay',
            backendInfo: const ProjectBackendInfo(
              activeProjectPath: '/Users/me/Developer/Company/sanchay',
              detectedBackends: [
                DetectedBackend(
                  type: 'supabase',
                  framework: 'Supabase',
                  hasLiveReadAccess: true,
                ),
              ],
            ),
            isLoading: false,
            onSelectFolder: () => selectedFolder = true,
            onCopyPath: () => copied = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Supabase'), findsOneWidget);
    expect(find.textContaining('sanchay'), findsWidgets);

    await tester.tap(find.text('Select Project Folder'));
    expect(selectedFolder, isTrue);

    await tester.tap(find.textContaining('sanchay').first);
    expect(copied, isTrue);
  });
}
