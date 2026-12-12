import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_search_field.dart';
import '../../../core/widgets/wafa_skeleton.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../application/productivity_controller.dart';
import '../domain/google_workspace_models.dart';

/// Full Drive workspace (Phase 3): search/list with open (browser),
/// rename, trash, new-folder, and upload (≤25MB). All actions immediate.
class DriveWorkspaceSection extends ConsumerStatefulWidget {
  const DriveWorkspaceSection({super.key});

  @override
  ConsumerState<DriveWorkspaceSection> createState() =>
      _DriveWorkspaceSectionState();
}

class _DriveWorkspaceSectionState extends ConsumerState<DriveWorkspaceSection> {
  final TextEditingController _searchController = TextEditingController();
  List<DriveFileItem> _files = const [];
  String? _nextPageToken;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final raw = _searchController.text.trim();
    final q = raw.isEmpty ? null : "name contains '$raw'";
    final result = await ref
        .read(productivityControllerProvider.notifier)
        .searchDrive(q: q, pageToken: append ? _nextPageToken : null);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (data) => setState(() {
        _loading = false;
        _files = append ? [..._files, ...data.files] : data.files;
        _nextPageToken = data.nextPageToken;
      }),
    );
  }

  void _toast(String msg, WafaToastTone tone) =>
      ref.read(toastControllerProvider.notifier).push(msg, tone);

  Future<void> _rename(DriveFileItem file) async {
    final controller = TextEditingController(text: file.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename file'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'New name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || name == null || name.isEmpty || name == file.name) return;
    final ok = await ref
        .read(productivityControllerProvider.notifier)
        .renameDriveFile(file.id, name);
    if (!mounted) return;
    if (ok) {
      _toast('Renamed to $name', WafaToastTone.success);
      unawaited(_load());
    } else {
      _toast('Rename failed', WafaToastTone.error);
    }
  }

  Future<void> _createFolder() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Folder name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || name == null || name.isEmpty) return;
    final ok = await ref
        .read(productivityControllerProvider.notifier)
        .createFolder(name);
    if (!mounted) return;
    if (ok) {
      _toast('Folder created', WafaToastTone.success);
      unawaited(_load());
    } else {
      _toast('Folder create failed', WafaToastTone.error);
    }
  }

  Future<void> _upload() async {
    final path = await ref.read(directoryPickerProvider).pickFile();
    if (!mounted || path == null) return;
    final file = File(path);
    final bytes = await file.readAsBytes();
    final name = path.split('/').last;
    await _uploadBytes(name, bytes, name.split('.').lastOrNull);
  }

  Future<void> _uploadBytes(String name, List<int> bytes, String? ext) async {
    if (bytes.length > 25 * 1024 * 1024) {
      _toast('File exceeds the 25MB limit', WafaToastTone.error);
      return;
    }
    final ok = await ref
        .read(productivityControllerProvider.notifier)
        .uploadFile(name: name, contentBase64: base64Encode(bytes));
    if (!mounted) return;
    if (ok) {
      _toast('Uploaded $name', WafaToastTone.success);
      unawaited(_load());
    } else {
      _toast('Upload failed', WafaToastTone.error);
    }
  }

  Future<void> _trash(DriveFileItem file) async {
    final ok = await ref
        .read(productivityControllerProvider.notifier)
        .trashDriveFile(file.id);
    if (!mounted) return;
    if (ok) {
      _toast('Moved to Trash', WafaToastTone.success);
      unawaited(_load());
    } else {
      _toast('Trash failed', WafaToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.all(metrics.sp16),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.folderOpen, size: 16, color: colors.accentSky),
              SizedBox(width: metrics.sp8),
              Text(
                'Drive',
                style: typo.uiLabel.copyWith(color: colors.textPrimary),
              ),
              const Spacer(),
              WafaButton(
                label: 'New folder',
                icon: LucideIcons.folderPlus,
                compact: true,
                variant: WafaButtonVariant.secondary,
                onPressed: _createFolder,
              ),
              SizedBox(width: metrics.sp8),
              WafaButton(
                label: 'Upload',
                icon: LucideIcons.upload,
                compact: true,
                onPressed: _upload,
              ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          WafaSearchField(
            controller: _searchController,
            placeholder: 'Search Drive by name…',
            semanticLabel: 'Search Drive',
            onChanged: (_) => _load(),
          ),
          SizedBox(height: metrics.sp8),
          if (_loading && _files.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WafaSkeletonLine(height: metrics.sp32 + metrics.sp12),
                SizedBox(height: metrics.sp8),
                WafaSkeletonLine(height: metrics.sp32 + metrics.sp12),
              ],
            )
          else if (_error != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _error!,
                    style: typo.small.copyWith(color: colors.statusError),
                  ),
                ),
                WafaButton(
                  label: 'Retry',
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  icon: LucideIcons.refreshCw,
                  semanticLabel: 'Retry loading Drive files',
                  onPressed: _load,
                ),
              ],
            )
          else if (_files.isEmpty)
            Text(
              'No files match.',
              style: typo.small.copyWith(color: colors.textSecondary),
            )
          else
            for (final file in _files) ...[
              _fileRow(context, file),
              SizedBox(height: metrics.sp8),
            ],
          if (_nextPageToken != null && !_loading)
            Center(
              child: WafaButton(
                label: 'Load more',
                variant: WafaButtonVariant.secondary,
                compact: true,
                onPressed: () => _load(append: true),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fileRow(BuildContext context, DriveFileItem file) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            file.isFolder ? LucideIcons.folder : LucideIcons.file,
            size: metrics.iconSm,
            color: colors.textMuted,
          ),
          SizedBox(width: metrics.sp8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  style: typo.bodyMedium.copyWith(color: colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (file.modifiedTime != null)
                  Text(
                    file.modifiedTime!,
                    style: typo.micro.copyWith(color: colors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          SizedBox(width: metrics.sp8),
          if (file.webViewLink != null)
            WafaButton(
              variant: WafaButtonVariant.icon,
              compact: true,
              icon: LucideIcons.externalLink,
              foregroundOverride: colors.accentSky,
              tooltip: 'Open in browser',
              semanticLabel: 'Open ${file.name} in browser',
              onPressed: () => launchUrl(Uri.parse(file.webViewLink!)),
            ),
          WafaButton(
            variant: WafaButtonVariant.icon,
            compact: true,
            icon: LucideIcons.pencil,
            tooltip: 'Rename',
            semanticLabel: 'Rename ${file.name}',
            onPressed: () => _rename(file),
          ),
          WafaButton(
            variant: WafaButtonVariant.icon,
            compact: true,
            icon: LucideIcons.trash2,
            foregroundOverride: colors.statusError,
            tooltip: 'Trash',
            semanticLabel: 'Move ${file.name} to Trash',
            onPressed: () => _trash(file),
          ),
        ],
      ),
    );
  }
}
