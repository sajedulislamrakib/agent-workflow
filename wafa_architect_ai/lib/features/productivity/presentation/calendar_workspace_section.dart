import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_skeleton.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';
import '../application/productivity_controller.dart';
import '../domain/google_workspace_models.dart';

/// Full Calendar workspace (Phase 2): upcoming events with create/edit/
/// delete. All actions act immediately — no confirmation gate (plan
/// Decision 3; only mail send is gated).
class CalendarWorkspaceSection extends ConsumerStatefulWidget {
  const CalendarWorkspaceSection({super.key});

  @override
  ConsumerState<CalendarWorkspaceSection> createState() =>
      _CalendarWorkspaceSectionState();
}

class _CalendarWorkspaceSectionState
    extends ConsumerState<CalendarWorkspaceSection> {
  List<WorkspaceCalendarEvent> _events = const [];
  bool _loading = false;
  String? _error;
  String? _editingId;
  bool _creating = false;

  final TextEditingController _summaryController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  DateTime? _startAt;
  DateTime? _endAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ref
        .read(productivityControllerProvider.notifier)
        .listEvents();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (events) => setState(() {
        _loading = false;
        _events = events;
      }),
    );
  }

  void _toast(String msg, WafaToastTone tone) =>
      ref.read(toastControllerProvider.notifier).push(msg, tone);

  void _beginCreate() {
    final start = DateTime.now().add(const Duration(hours: 1));
    setState(() {
      _creating = true;
      _editingId = null;
      _summaryController.text = '';
      _descController.text = '';
      _startAt = start;
      _endAt = start.add(const Duration(minutes: 30));
    });
  }

  void _beginEdit(WorkspaceCalendarEvent event) {
    final fallback = DateTime.now().add(const Duration(hours: 1));
    setState(() {
      _creating = false;
      _editingId = event.id;
      _summaryController.text = event.summary;
      _descController.text = event.description;
      _startAt = DateTime.tryParse(event.startIso) ?? fallback;
      _endAt =
          DateTime.tryParse(event.endIso) ??
          fallback.add(const Duration(minutes: 30));
    });
  }

  void _cancelForm() => setState(() {
    _creating = false;
    _editingId = null;
  });

  Future<void> _save() async {
    final notifier = ref.read(productivityControllerProvider.notifier);
    final summary = _summaryController.text.trim();
    final startAt = _startAt;
    final endAt = _endAt;
    final description = _descController.text;

    if (summary.isEmpty || startAt == null || endAt == null) {
      _toast('Title, start and end are required', WafaToastTone.error);
      return;
    }
    if (!endAt.isAfter(startAt)) {
      _toast('End must be after start', WafaToastTone.error);
      return;
    }
    final startIso = startAt.toIso8601String();
    final endIso = endAt.toIso8601String();

    final bool ok;
    if (_creating) {
      ok = await notifier.createApprovedEvent(
        summary: summary,
        startIso: startIso,
        endIso: endIso,
        description: description,
      );
    } else if (_editingId != null) {
      ok = await notifier.updateEvent(
        _editingId!,
        summary: summary,
        startIso: startIso,
        endIso: endIso,
        description: description,
      );
    } else {
      return;
    }
    if (!mounted) return;
    if (ok) {
      _toast('Event saved', WafaToastTone.success);
      _cancelForm();
      unawaited(_load());
    } else {
      _toast('Save failed — check connection', WafaToastTone.error);
    }
  }

  Future<void> _delete(String id) async {
    final ok = await ref
        .read(productivityControllerProvider.notifier)
        .deleteEvent(id);
    if (!mounted) return;
    if (ok) {
      _toast('Event deleted', WafaToastTone.success);
      unawaited(_load());
    } else {
      _toast('Delete failed — check connection', WafaToastTone.error);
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
              Icon(LucideIcons.calendar, size: 16, color: colors.accentSky),
              SizedBox(width: metrics.sp8),
              Text(
                'Calendar',
                style: typo.uiLabel.copyWith(color: colors.textPrimary),
              ),
              const Spacer(),
              WafaButton(
                label: 'New event',
                icon: LucideIcons.plus,
                compact: true,
                onPressed: _beginCreate,
              ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          if (_creating || _editingId != null) ...[
            _eventForm(context),
            SizedBox(height: metrics.sp12),
          ],
          if (_loading && _events.isEmpty)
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
                  semanticLabel: 'Retry loading calendar',
                  onPressed: _load,
                ),
              ],
            )
          else if (_events.isEmpty)
            Text(
              'Nothing scheduled in the next 30 days.',
              style: typo.small.copyWith(color: colors.textSecondary),
            )
          else
            for (final event in _events) ...[
              _eventRow(context, event),
              SizedBox(height: metrics.sp8),
            ],
        ],
      ),
    );
  }

  Widget _eventForm(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    Widget field(String label, TextEditingController c, {int lines = 1}) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: typo.uiLabel.copyWith(color: colors.textSecondary),
            ),
            SizedBox(height: metrics.sp4),
            TextField(
              controller: c,
              maxLines: lines,
              style: typo.body.copyWith(color: colors.textPrimary),
              decoration: InputDecoration(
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
            ),
          ],
        );

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.accentSky),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _creating ? 'New event' : 'Edit event',
            style: typo.uiLabel.copyWith(color: colors.textPrimary),
          ),
          SizedBox(height: metrics.sp8),
          field('Title', _summaryController),
          SizedBox(height: metrics.sp8),
          Row(
            children: [
              Expanded(
                child: _pickerField(
                  context,
                  label: 'Start',
                  value: _startAt,
                  onPick: (picked) => setState(() => _startAt = picked),
                ),
              ),
              SizedBox(width: metrics.sp8),
              Expanded(
                child: _pickerField(
                  context,
                  label: 'End',
                  value: _endAt,
                  onPick: (picked) => setState(() => _endAt = picked),
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.sp8),
          field('Description', _descController, lines: 3),
          SizedBox(height: metrics.sp12),
          Row(
            children: [
              WafaButton(
                label: 'Cancel',
                variant: WafaButtonVariant.secondary,
                compact: true,
                onPressed: _cancelForm,
              ),
              const Spacer(),
              WafaButton(
                label: _creating ? 'Create event' : 'Save changes',
                icon: LucideIcons.check,
                compact: true,
                onPressed: _save,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pickerField(
    BuildContext context, {
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime> onPick,
  }) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    String format(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';

    Future<void> pick() async {
      final base = value ?? DateTime.now().add(const Duration(hours: 1));
      final date = await showDatePicker(
        context: context,
        initialDate: base,
        firstDate: DateTime(base.year - 5),
        lastDate: DateTime(base.year + 5),
      );
      if (!context.mounted || date == null) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(base),
      );
      if (!context.mounted || time == null) return;
      onPick(DateTime(date.year, date.month, date.day, time.hour, time.minute));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: typo.uiLabel.copyWith(color: colors.textSecondary)),
        SizedBox(height: metrics.sp4),
        Semantics(
          button: true,
          label: 'Pick $label date and time',
          child: InkWell(
            onTap: pick,
            borderRadius: BorderRadius.circular(metrics.radiusMedium),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp12,
                vertical: metrics.sp8,
              ),
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: BorderRadius.circular(metrics.radiusMedium),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value == null ? 'Pick date & time' : format(value),
                      style: typo.body.copyWith(color: colors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    LucideIcons.calendarDays,
                    size: metrics.iconSm,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _eventRow(BuildContext context, WorkspaceCalendarEvent event) {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.summary,
                  style: typo.bodyMedium.copyWith(color: colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: metrics.sp4),
                Text(
                  '${event.startIso} → ${event.endIso}',
                  style: typo.micro.copyWith(color: colors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (event.description.isNotEmpty) ...[
                  SizedBox(height: metrics.sp4),
                  Text(
                    event.description,
                    style: typo.small.copyWith(color: colors.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: metrics.sp8),
          WafaButton(
            variant: WafaButtonVariant.icon,
            compact: true,
            icon: LucideIcons.pencil,
            tooltip: 'Edit event',
            semanticLabel: 'Edit ${event.summary}',
            onPressed: () => _beginEdit(event),
          ),
          WafaButton(
            variant: WafaButtonVariant.icon,
            compact: true,
            icon: LucideIcons.trash2,
            foregroundOverride: colors.statusError,
            tooltip: 'Delete event',
            semanticLabel: 'Delete ${event.summary}',
            onPressed: () => _delete(event.id),
          ),
        ],
      ),
    );
  }
}
