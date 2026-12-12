import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/mcp_controller.dart';
import '../domain/mcp_models.dart';

/// "+ Add MCP Server" modal: stdio (command/args/env) or remote (url/headers)
/// with an inline Test Connection action.
class McpAddServerDialog extends ConsumerStatefulWidget {
  const McpAddServerDialog({super.key});

  @override
  ConsumerState<McpAddServerDialog> createState() => _McpAddServerDialogState();
}

class _McpAddServerDialogState extends ConsumerState<McpAddServerDialog> {
  final _id = TextEditingController();
  final _label = TextEditingController();
  final _stacks = TextEditingController(text: 'all');
  final _command = TextEditingController();
  final _args = TextEditingController();
  final _env = TextEditingController();
  final _url = TextEditingController();
  final _headers = TextEditingController();

  McpTransport _transport = McpTransport.stdio;
  McpActivationMode _activation = McpActivationMode.manual;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _id,
      _label,
      _stacks,
      _command,
      _args,
      _env,
      _url,
      _headers,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Official Notion MCP server preset (stdio via npx). The integration
  /// token is deliberately left blank for the user to paste — never
  /// embedded, never logged by this form.
  void _applyNotionPreset() {
    setState(() {
      _id.text = 'notion';
      _label.text = 'Notion';
      _transport = McpTransport.stdio;
      _activation = McpActivationMode.manual;
      _stacks.text = 'all';
      _command.text = 'npx';
      _args.text = '-y @notionhq/notion-mcp-server';
      _env.text = 'NOTION_API_TOKEN=';
      _error = null;
    });
  }

  McpServerDraft? _buildDraft() {
    final id = _id.text.trim();
    final label = _label.text.trim();
    if (id.isEmpty || label.isEmpty) {
      setState(() => _error = 'Server id and label are required.');
      return null;
    }
    final stacks = _stacks.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    return McpServerDraft(
      id: id,
      label: label,
      transport: _transport,
      activationMode: _activation,
      targetStacks: stacks.isEmpty ? const ['all'] : stacks,
      command: _transport == McpTransport.stdio ? _command.text.trim() : null,
      args: _transport == McpTransport.stdio ? _parseArgs(_args.text) : const [],
      env: _transport == McpTransport.stdio ? _parseLines(_env.text, '=') : const {},
      url: _transport == McpTransport.stdio ? null : _url.text.trim(),
      headers:
          _transport == McpTransport.stdio ? const {} : _parseLines(_headers.text, ':'),
    );
  }

  List<String> _parseArgs(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const [];
    return trimmed.split(RegExp(r'\s+')).toList(growable: false);
  }

  Map<String, String> _parseLines(String raw, String sep) {
    final result = <String, String>{};
    for (final line in raw.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final idx = trimmed.indexOf(sep);
      if (idx <= 0) continue;
      result[trimmed.substring(0, idx).trim()] =
          trimmed.substring(idx + sep.length).trim();
    }
    return result;
  }

  Future<void> _submit({required bool testAfter}) async {
    final draft = _buildDraft();
    if (draft == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final notifier = ref.read(mcpControllerProvider.notifier);
    final saved = await notifier.addServer(draft);
    if (!mounted) return;
    if (!saved) {
      setState(() => _busy = false);
      return;
    }
    if (testAfter) {
      final server = ref
          .read(mcpControllerProvider)
          .servers
          .where((s) => s.id == draft.id)
          .firstOrNull;
      if (server != null) await notifier.testConnection(server);
    }
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final isStdio = _transport == McpTransport.stdio;

    return WafaModalShell(
      icon: LucideIcons.graphHub,
      title: 'Add MCP Server',
      subtitle: 'stdio (local CLI) or streamable HTTP / SSE (remote)',
      width: 560,
      actions: [
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          label: 'Cancel',
          onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
        ),
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          icon: LucideIcons.plug,
          label: 'Test Connection',
          onPressed: _busy ? null : () => _submit(testAfter: true),
        ),
        WafaButton(
          variant: WafaButtonVariant.primary,
          compact: true,
          icon: LucideIcons.plus,
          label: _busy ? 'Saving…' : 'Save Server',
          onPressed: _busy ? null : () => _submit(testAfter: false),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Notion preset (Personal Productivity): one tap pre-fills the
          // official Notion MCP server; the user pastes their integration
          // token into the ENV field and shares the target page with it.
          WafaButton(
            label: 'Use Notion preset',
            icon: LucideIcons.notebookPen,
            variant: WafaButtonVariant.secondary,
            compact: true,
            onPressed: _busy ? null : _applyNotionPreset,
          ),
          SizedBox(height: metrics.sp12),
          WafaLabeledField(label: 'Server ID', controller: _id, hintText: 'github-mcp'),
          SizedBox(height: metrics.sp12),
          WafaLabeledField(label: 'Display name', controller: _label, hintText: 'GitHub Official MCP'),
          SizedBox(height: metrics.sp12),
          _SelectorRow<McpTransport>(
            label: 'Connection type',
            values: McpTransport.values,
            selected: _transport,
            labelOf: (t) => t.label,
            onSelect: (t) => setState(() => _transport = t),
          ),
          SizedBox(height: metrics.sp8),
          _SelectorRow<McpActivationMode>(
            label: 'When to use',
            values: McpActivationMode.values,
            selected: _activation,
            labelOf: (m) => m.label,
            onSelect: (m) => setState(() => _activation = m),
          ),
          SizedBox(height: metrics.sp12),
          WafaLabeledField(
            label: 'TARGET STACKS (comma-separated)',
            controller: _stacks,
            hintText: 'flutter, nextjs, all',
          ),
          SizedBox(height: metrics.sp12),
          if (isStdio) ...[
            WafaLabeledField(label: 'Command', controller: _command, hintText: 'npx'),
            SizedBox(height: metrics.sp12),
            WafaLabeledField(
              label: 'ARGS (space-separated)',
              controller: _args,
              hintText: '-y @modelcontextprotocol/server-github',
            ),
            SizedBox(height: metrics.sp12),
            WafaLabeledField(
              label: 'ENV (KEY=VALUE per line)',
              controller: _env,
              maxLines: 2,
            ),
          ] else ...[
            WafaLabeledField(
              label: 'URL',
              controller: _url,
              hintText: 'https://mcp.figma.com/mcp',
            ),
            SizedBox(height: metrics.sp12),
            WafaLabeledField(
              label: 'HEADERS (KEY: VALUE per line)',
              controller: _headers,
              maxLines: 2,
            ),
          ],
          if (_error != null) ...[
            SizedBox(height: metrics.sp12),
            Text(_error!, style: typo.small.copyWith(color: colors.statusError)),
          ],
        ],
      ),
    );
  }
}

class _SelectorRow<T> extends StatelessWidget {
  const _SelectorRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelect,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Row(
      children: [
        SizedBox(
          width: metrics.sp32 * 4,
          child: Text(label, style: typo.micro.copyWith(color: colors.textMuted)),
        ),
        Expanded(
          child: Wrap(
            spacing: metrics.sp8,
            runSpacing: metrics.sp4,
            children: [
              for (final value in values)
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  active: value == selected,
                  label: labelOf(value),
                  onPressed: () => onSelect(value),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
