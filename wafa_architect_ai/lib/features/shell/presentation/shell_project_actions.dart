import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/macos_actions.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../workspace/application/workspace_controller.dart';
import '../../workspace/domain/workspace_models.dart';
import '../application/layout_controller.dart';
import '../domain/shell_models.dart';

/// Coordinates the shell's workspace/file I/O (open in inspector, copy, reveal,
/// VS Code) so `WafaShellScreen` stays a thin layout facade.
class ShellProjectActions {
  ShellProjectActions({required this.ref, required this.onOpenSlideOver});

  final WidgetRef ref;
  final VoidCallback onOpenSlideOver;

  Future<void> openFile(String workspaceId, String filePath) async {
    await ref
        .read(workspaceControllerProvider.notifier)
        .openFile(workspaceId, filePath);
    final layout = ref.read(layoutControllerProvider);
    if (!layout.rightOpen) {
      onOpenSlideOver();
    } else if (layout.rightViewMode == ExplorerViewMode.tree) {
      ref
          .read(layoutControllerProvider.notifier)
          .setRightViewMode(ExplorerViewMode.split);
    }
  }

  Future<void> copyActiveFileContents() async {
    final toast = ref.read(toastControllerProvider.notifier);
    final wsState = ref.read(workspaceControllerProvider);
    final tab = wsState.activeTab;
    if (tab == null) {
      toast.push('No active file to copy', WafaToastTone.warning);
      return;
    }
    final ws = wsState.workspaces
        .where((w) => w.id == tab.workspaceId)
        .firstOrNull;
    if (ws == null) {
      toast.push('Workspace unavailable for ${tab.name}', WafaToastTone.error);
      return;
    }
    // Tree nodes are deferred (content == null) until a file is opened;
    // load on demand instead of silently returning.
    final controller = ref.read(workspaceControllerProvider.notifier);
    final content = await controller.loadFileContent(ws, tab.path);
    if (content == null) {
      toast.push('Could not read ${tab.name}', WafaToastTone.error);
      return;
    }
    await MacOsActions.copyToClipboard(content);
    toast.push(
      'Copied ${tab.name} contents (Cmd+Shift+C)',
      WafaToastTone.success,
    );
  }

  Future<void> revealInFinder(WorkspaceProject ws, FileNode? node) async {
    final target = node == null ? ws.rootPath : '${ws.rootPath}/${node.path}';
    final ok = await MacOsActions.revealInFinder(target);
    ref
        .read(toastControllerProvider.notifier)
        .push(
          ok
              ? 'Revealed ${node?.name ?? ws.name} in Finder'
              : 'Could not reveal ${node?.name ?? ws.rootPath} in Finder — path not found on disk',
          ok ? WafaToastTone.success : WafaToastTone.warning,
        );
  }

  Future<void> openInVsCode(WorkspaceProject ws, String filePath) async {
    final fullPath = '${ws.rootPath}/$filePath';
    final ok = await MacOsActions.openInVsCode(fullPath);
    ref
        .read(toastControllerProvider.notifier)
        .push(
          ok
              ? 'Opened $filePath in Visual Studio Code'
              : 'Could not open $filePath in VS Code — path not found on disk',
          ok ? WafaToastTone.success : WafaToastTone.warning,
        );
  }

  void copyProjectPath() {
    final path = ref.read(workspaceControllerProvider).activeProjectPath;
    if (path == null || path.isEmpty) return;
    unawaited(MacOsActions.copyToClipboard(path));
    ref
        .read(toastControllerProvider.notifier)
        .push('Copied project path', WafaToastTone.success);
  }
}
