import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_search_field.dart';
import '../../../core/widgets/wafa_skeleton.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';
import '../application/productivity_controller.dart';
import '../domain/google_workspace_models.dart';
import 'mail_approval_card.dart';
import 'mail_body_view.dart';

/// Full Gmail workspace (Phase 1): searchable inbox list with per-message
/// open/star/archive/trash actions, full-body reader, and compose.
/// Only sending is confirmation-gated (approval card); everything else
/// acts immediately, per plan Decision 3.
class MailWorkspaceSection extends ConsumerStatefulWidget {
  const MailWorkspaceSection({super.key});

  @override
  ConsumerState<MailWorkspaceSection> createState() =>
      _MailWorkspaceSectionState();
}

class _MailWorkspaceSectionState extends ConsumerState<MailWorkspaceSection> {
  final TextEditingController _searchController = TextEditingController();
  List<MailSummary> _messages = const [];
  String? _nextPageToken;
  bool _loading = false;
  String? _error;
  String? _openId;
  MailDetail? _openDetail;
  bool _composing = false;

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

  Future<void> _load({String? q, bool append = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ref
        .read(productivityControllerProvider.notifier)
        .searchMail(
          q: (q == null || q.trim().isEmpty) ? 'in:inbox' : q.trim(),
          pageToken: append ? _nextPageToken : null,
        );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (data) => setState(() {
        _loading = false;
        _messages = append ? [..._messages, ...data.messages] : data.messages;
        _nextPageToken = data.nextPageToken;
      }),
    );
  }

  Future<void> _open(MailSummary mail) async {
    setState(() {
      _openId = mail.id;
      _openDetail = null;
    });
    final result = await ref
        .read(productivityControllerProvider.notifier)
        .openMail(mail.id);
    if (!mounted) return;
    result.fold(
      (failure) => _toast(failure.message, WafaToastTone.error),
      (detail) => setState(() => _openDetail = detail),
    );
  }

  Future<void> _act(Future<bool> Function() action, String doneMsg) async {
    final ok = await action();
    if (!mounted) return;
    if (ok) {
      _toast(doneMsg, WafaToastTone.success);
      unawaited(_load(q: _searchController.text));
    } else {
      _toast(
        'Action failed — check connection / permissions',
        WafaToastTone.error,
      );
    }
  }

  void _toast(String msg, WafaToastTone tone) {
    ref.read(toastControllerProvider.notifier).push(msg, tone);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final notifier = ref.read(productivityControllerProvider.notifier);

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
              Icon(LucideIcons.mail, size: 16, color: colors.accentSky),
              SizedBox(width: metrics.sp8),
              Text(
                'Inbox',
                style: typo.uiLabel.copyWith(color: colors.textPrimary),
              ),
              const Spacer(),
              WafaButton(
                label: 'New mail',
                icon: LucideIcons.penLine,
                compact: true,
                onPressed: () => setState(() => _composing = !_composing),
              ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          WafaSearchField(
            controller: _searchController,
            placeholder: 'Search mail (from:, subject:, in:…)',
            semanticLabel: 'Search mail',
            onChanged: (v) => _load(q: v),
          ),
          if (_composing) ...[
            SizedBox(height: metrics.sp12),
            MailApprovalCard(
              initialTo: '',
              initialSubject: '',
              initialBody: '',
              onConfirm: ({required to, required subject, required body}) =>
                  notifier.sendApprovedReply(
                    to: to,
                    subject: subject,
                    body: body,
                  ),
              onReject: () => setState(() => _composing = false),
            ),
          ],
          SizedBox(height: metrics.sp8),
          if (_loading && _messages.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WafaSkeletonLine(height: metrics.sp32 + metrics.sp12),
                SizedBox(height: metrics.sp8),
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
                  semanticLabel: 'Retry loading mail',
                  onPressed: () => _load(q: _searchController.text),
                ),
              ],
            )
          else if (_messages.isEmpty)
            Text(
              'No messages match.',
              style: typo.small.copyWith(color: colors.textSecondary),
            )
          else
            for (final mail in _messages) ...[
              _mailRow(context, mail),
              SizedBox(height: metrics.sp8),
            ],
          if (_nextPageToken != null && !_loading)
            Center(
              child: WafaButton(
                label: 'Load more',
                variant: WafaButtonVariant.secondary,
                compact: true,
                onPressed: () => _load(q: _searchController.text, append: true),
              ),
            ),
        ],
      ),
    );
  }

  Widget _mailRow(BuildContext context, MailSummary mail) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final notifier = ref.read(productivityControllerProvider.notifier);
    final isOpen = _openId == mail.id;

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: mail.isUnread ? colors.bgSurface : colors.bgBase,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(
          color: isOpen ? colors.accentSky : colors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: isOpen
                      ? 'Close ${mail.subject}'
                      : 'Open ${mail.subject}',
                  child: InkWell(
                    onTap: () =>
                        isOpen ? setState(() => _openId = null) : _open(mail),
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mail.subject,
                          style: typo.bodyMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: mail.isUnread
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: metrics.sp4),
                        Text(
                          mail.from,
                          style: typo.micro.copyWith(color: colors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (mail.snippet.isNotEmpty) ...[
                          SizedBox(height: metrics.sp4),
                          Text(
                            mail.snippet,
                            style: typo.small.copyWith(
                              color: colors.textSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: metrics.sp8),
              _mailActions(context, mail, notifier),
            ],
          ),
          if (isOpen) ...[
            SizedBox(height: metrics.sp12),
            _openDetail == null
                ? WafaSkeletonLine(height: metrics.sp16)
                : MailBodyView(rawBody: _openDetail!.body),
          ],
        ],
      ),
    );
  }

  Widget _mailActions(
    BuildContext context,
    MailSummary mail,
    ProductivityController notifier,
  ) {
    final colors = context.wafaColors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        WafaButton(
          variant: WafaButtonVariant.icon,
          compact: true,
          active: mail.isStarred,
          icon: LucideIcons.star,
          foregroundOverride: mail.isStarred ? colors.accentAmber : null,
          tooltip: mail.isStarred ? 'Unstar' : 'Star',
          semanticLabel: mail.isStarred
              ? 'Unstar ${mail.subject}'
              : 'Star ${mail.subject}',
          onPressed: () => _act(
            () => notifier.setMailStarred(mail.id, !mail.isStarred),
            mail.isStarred ? 'Unstarred' : 'Starred',
          ),
        ),
        WafaButton(
          variant: WafaButtonVariant.icon,
          compact: true,
          icon: mail.isUnread ? LucideIcons.mailOpen : LucideIcons.mail,
          tooltip: mail.isUnread ? 'Mark read' : 'Mark unread',
          semanticLabel: mail.isUnread
              ? 'Mark ${mail.subject} as read'
              : 'Mark ${mail.subject} as unread',
          onPressed: () => _act(
            () => notifier.setMailRead(mail.id, !mail.isUnread),
            'Updated',
          ),
        ),
        WafaButton(
          variant: WafaButtonVariant.icon,
          compact: true,
          icon: LucideIcons.archive,
          tooltip: 'Archive',
          semanticLabel: 'Archive ${mail.subject}',
          onPressed: () =>
              _act(() => notifier.archiveMail(mail.id), 'Archived'),
        ),
        WafaButton(
          variant: WafaButtonVariant.icon,
          compact: true,
          icon: LucideIcons.trash2,
          foregroundOverride: colors.statusError,
          tooltip: 'Trash',
          semanticLabel: 'Move ${mail.subject} to Trash',
          onPressed: () =>
              _act(() => notifier.trashMail(mail.id), 'Moved to Trash'),
        ),
      ],
    );
  }
}
