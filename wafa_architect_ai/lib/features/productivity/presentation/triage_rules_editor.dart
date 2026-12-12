import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_chip.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';
import '../application/productivity_controller.dart';
import '../domain/google_workspace_models.dart';

/// Triage rules editor (Phase 6): client domains + keywords that mark
/// mail "important". Loads current rules on open; Save persists via the
/// backend (0600 store) and re-runs triage immediately.
class TriageRulesEditor extends ConsumerStatefulWidget {
  const TriageRulesEditor({super.key});

  @override
  ConsumerState<TriageRulesEditor> createState() => _TriageRulesEditorState();
}

class _TriageRulesEditorState extends ConsumerState<TriageRulesEditor> {
  List<String> _domains = const [];
  List<String> _keywords = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  final TextEditingController _domainInput = TextEditingController();
  final TextEditingController _keywordInput = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _domainInput.dispose();
    _keywordInput.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final result = await ref
        .read(productivityControllerProvider.notifier)
        .fetchRules();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (rules) => setState(() {
        _loading = false;
        _domains = rules.clientDomains;
        _keywords = rules.keywords;
      }),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await ref
        .read(productivityControllerProvider.notifier)
        .saveRules(TriageRules(clientDomains: _domains, keywords: _keywords));
    if (!mounted) return;
    setState(() => _saving = false);
    ref
        .read(toastControllerProvider.notifier)
        .push(
          ok ? 'Rules saved — triage refreshed' : 'Could not save rules',
          ok ? WafaToastTone.success : WafaToastTone.error,
        );
    if (ok) Navigator.of(context).maybePop();
  }

  void _addDomain() {
    final value = _domainInput.text.trim().toLowerCase();
    if (value.isEmpty || _domains.contains(value)) return;
    setState(() {
      _domains = [..._domains, value];
      _domainInput.clear();
    });
  }

  void _addKeyword() {
    final value = _keywordInput.text.trim().toLowerCase();
    if (value.isEmpty || _keywords.contains(value)) return;
    setState(() {
      _keywords = [..._keywords, value];
      _keywordInput.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return AlertDialog(
      backgroundColor: colors.bgElevated,
      title: Row(
        children: [
          Icon(
            LucideIcons.slidersHorizontal,
            size: 18,
            color: colors.textPrimary,
          ),
          SizedBox(width: metrics.sp8),
          Text(
            'Important mail rules',
            style: typo.bodyMedium.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: typo.small.copyWith(color: colors.statusError),
                      ),
                      SizedBox(height: metrics.sp12),
                    ],
                    Text(
                      'Client domains — mail from these senders is always important:',
                      style: typo.small.copyWith(color: colors.textSecondary),
                    ),
                    SizedBox(height: metrics.sp8),
                    _chipEditor(
                      items: _domains,
                      input: _domainInput,
                      hint: 'e.g. acme.com',
                      onAdd: _addDomain,
                      onRemove: (v) => setState(
                        () => _domains = _domains.where((d) => d != v).toList(),
                      ),
                    ),
                    SizedBox(height: metrics.sp16),
                    Text(
                      'Keywords — subject/snippet matches:',
                      style: typo.small.copyWith(color: colors.textSecondary),
                    ),
                    SizedBox(height: metrics.sp8),
                    _chipEditor(
                      items: _keywords,
                      input: _keywordInput,
                      hint: 'e.g. invoice',
                      onAdd: _addKeyword,
                      onRemove: (v) => setState(
                        () =>
                            _keywords = _keywords.where((k) => k != v).toList(),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        WafaButton(
          label: _saving ? 'Saving…' : 'Save rules',
          icon: LucideIcons.check,
          compact: true,
          onPressed: _saving || _loading ? null : _save,
        ),
      ],
    );
  }

  Widget _chipEditor({
    required List<String> items,
    required TextEditingController input,
    required String hint,
    required VoidCallback onAdd,
    required ValueChanged<String> onRemove,
  }) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (items.isNotEmpty)
          Wrap(
            spacing: metrics.sp4,
            runSpacing: metrics.sp4,
            children: [
              for (final item in items)
                WafaChip(
                  label: item,
                  tone: WafaChipTone.sky,
                  onRemove: () => onRemove(item),
                ),
            ],
          ),
        SizedBox(height: metrics.sp8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: input,
                style: typo.small.copyWith(color: colors.textPrimary),
                decoration: InputDecoration(
                  hintText: hint,
                  filled: true,
                  fillColor: colors.bgSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
                    borderSide: BorderSide(color: colors.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
                    borderSide: BorderSide(color: colors.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
                    borderSide: BorderSide(color: colors.accentSky, width: 1.5),
                  ),
                ),
                onSubmitted: (_) => onAdd(),
              ),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              label: 'Add',
              compact: true,
              variant: WafaButtonVariant.secondary,
              onPressed: onAdd,
            ),
          ],
        ),
      ],
    );
  }
}
