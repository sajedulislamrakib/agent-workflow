import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_chip.dart';
import '../../chat/application/chat_controller.dart';
import '../../chat/domain/chat_models.dart';
import '../../sessions/application/sessions_controller.dart';
import '../domain/google_workspace_models.dart';

/// Embedded Portal 1 chat (Phase 4): an always-visible assistant scoped to
/// a dedicated portal session (`workspaceId: portal-productivity`), never
/// the coding shell's active session.
///
/// The session is created lazily on first send and kept in widget state;
/// the screen drives it via [sendWithContext] so quick actions and free
/// text share one path. Google context (digest + triage counts) is
/// prepended so the model answers from live data.
class PortalChatPane extends ConsumerStatefulWidget {
  const PortalChatPane({super.key, required this.digest, required this.triage});

  /// Set by the mounted pane; navigation/quick actions call this to ask
  /// the portal assistant without holding a BuildContext chain.
  static void Function(String prompt)? sendExternal;

  final DailyDigest digest;
  final InboxTriage? triage;

  @override
  ConsumerState<PortalChatPane> createState() => _PortalChatPaneState();
}

class _PortalChatPaneState extends ConsumerState<PortalChatPane> {
  final TextEditingController _inputController = TextEditingController();
  String? _sessionId;

  @override
  void initState() {
    super.initState();
    PortalChatPane.sendExternal = sendWithContext;
  }

  @override
  void dispose() {
    if (identical(PortalChatPane.sendExternal, sendWithContext)) {
      PortalChatPane.sendExternal = null;
    }
    _inputController.dispose();
    super.dispose();
  }

  String get _contextPrefix {
    final important = widget.triage?.important ?? const [];
    final lines = <String>[
      'You are my Personal Productivity assistant inside Wafa Architect AI.',
      'Answer from this live Google context (do not invent mail/events/files):',
      '- Unread email: ${widget.digest.unreadEmailCount} (${widget.digest.recentEmails.join('; ')})',
      '- Important mail by my rules: ${important.length}${important.isEmpty ? '' : ' — ${important.map((m) => m.subject).join('; ')}'}',
      '- Next events: ${widget.digest.upcomingEvents.join('; ')}',
      '- Recent Drive files: ${widget.digest.recentFiles.join('; ')}',
      'Keep answers short and actionable. If I ask you to draft a reply, produce the draft only — I confirm before anything is sent.',
    ];
    return lines.join('\n');
  }

  /// Sends [prompt] into the portal session (creating it on first use).
  void sendWithContext(String prompt) {
    final sessions = ref.read(sessionsControllerProvider.notifier);
    _sessionId ??= sessions.createNewSession(
      workspaceId: 'portal-productivity',
      title: 'Productivity assistant',
    );
    sessions.selectSession(_sessionId!);
    ref
        .read(chatControllerProvider.notifier)
        .sendPrompt('$_contextPrefix\n\n$prompt', const []);
  }

  void _submit() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    sendWithContext(text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final sessionsState = ref.watch(sessionsControllerProvider);
    final session = _sessionId == null
        ? null
        : sessionsState.sessions.where((s) => s.id == _sessionId).firstOrNull;
    final messages = session?.messages ?? const <ChatMessage>[];

    return Container(
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              metrics.sp16,
              metrics.sp12,
              metrics.sp16,
              metrics.sp8,
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.messageCircle,
                  size: 16,
                  color: colors.accentSky,
                ),
                SizedBox(width: metrics.sp8),
                Text(
                  'Assistant',
                  style: typo.uiLabel.copyWith(color: colors.textPrimary),
                ),
                SizedBox(width: metrics.sp8),
                WafaChip(label: 'Google Workspace', tone: WafaChipTone.sky),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: metrics.sp16),
            child: Wrap(
              spacing: metrics.sp8,
              runSpacing: metrics.sp8,
              children: [
                WafaChip(
                  label: 'What do I have to do today?',
                  onTap: () => sendWithContext('What do I have to do today?'),
                ),
                WafaChip(
                  label: 'Any important mail?',
                  onTap: () => sendWithContext(
                    'Is there any important mail in my inbox?',
                  ),
                ),
                WafaChip(
                  label: 'Draft a reply',
                  onTap: () => sendWithContext(
                    'Draft a reply to the most important unread email. '
                    'I will review and confirm before sending.',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: metrics.sp8),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(metrics.sp16),
                      child: Text(
                        'Ask about today, important mail, or say '
                        '“draft a reply” — I answer from your live '
                        'Gmail, Calendar and Drive.',
                        textAlign: TextAlign.center,
                        style: typo.small.copyWith(color: colors.textSecondary),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: metrics.sp16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) =>
                        _bubble(context, messages[index]),
                  ),
          ),
          Padding(
            padding: EdgeInsets.all(metrics.sp12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    style: typo.body.copyWith(color: colors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Ask about today, mail, events…',
                      filled: true,
                      fillColor: colors.bgSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          metrics.radiusMedium,
                        ),
                        borderSide: BorderSide(color: colors.borderSubtle),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          metrics.radiusMedium,
                        ),
                        borderSide: BorderSide(color: colors.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          metrics.radiusMedium,
                        ),
                        borderSide: BorderSide(
                          color: colors.accentSky,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                SizedBox(width: metrics.sp8),
                WafaButton(
                  label: 'Send',
                  icon: LucideIcons.send,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(BuildContext context, ChatMessage message) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final isUser = message.role == ChatRole.user;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: metrics.sp8),
        padding: EdgeInsets.symmetric(
          horizontal: metrics.sp12,
          vertical: metrics.sp8,
        ),
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: isUser ? colors.accentSky : colors.bgSurface,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Text(
          message.content,
          style: typo.small.copyWith(
            color: isUser ? colors.bgBase : colors.textPrimary,
          ),
        ),
      ),
    );
  }
}
