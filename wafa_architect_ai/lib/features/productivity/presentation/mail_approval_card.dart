import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';

/// Confirm-before-send card for an email reply (Phase 3).
///
/// Fully editable (To / Subject / Body) so the user reviews and fixes the
/// draft before it leaves. Confirm calls [onConfirm]; Reject dismisses
/// with zero network traffic. Nothing sends without the explicit tap —
/// and the backend refuses unconfirmed writes as a second gate.
class MailApprovalCard extends StatefulWidget {
  const MailApprovalCard({
    super.key,
    required this.initialTo,
    required this.initialSubject,
    required this.initialBody,
    required this.onConfirm,
    required this.onReject,
  });

  final String initialTo;
  final String initialSubject;
  final String initialBody;

  /// Returns true when the send succeeded (card then closes itself).
  final Future<bool> Function({
    required String to,
    required String subject,
    required String body,
  })
  onConfirm;
  final VoidCallback onReject;

  @override
  State<MailApprovalCard> createState() => _MailApprovalCardState();
}

class _MailApprovalCardState extends State<MailApprovalCard> {
  late final TextEditingController _toController;
  late final TextEditingController _subjectController;
  late final TextEditingController _bodyController;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _toController = TextEditingController(text: widget.initialTo);
    _subjectController = TextEditingController(text: widget.initialSubject);
    _bodyController = TextEditingController(text: widget.initialBody);
  }

  @override
  void dispose() {
    _toController.dispose();
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _sending = true);
    final ok = await widget.onConfirm(
      to: _toController.text.trim(),
      subject: _subjectController.text.trim(),
      body: _bodyController.text,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) widget.onReject(); // success: dismiss like a completed approval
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
        border: Border.all(color: colors.accentAmber),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.mailWarning,
                size: metrics.iconSm,
                color: colors.accentAmber,
              ),
              SizedBox(width: metrics.sp8),
              Text(
                'Review before sending',
                style: typo.uiLabel.copyWith(color: colors.textPrimary),
              ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          _field(context, label: 'To', controller: _toController),
          SizedBox(height: metrics.sp8),
          _field(context, label: 'Subject', controller: _subjectController),
          SizedBox(height: metrics.sp8),
          _field(
            context,
            label: 'Reply',
            controller: _bodyController,
            maxLines: 6,
          ),
          SizedBox(height: metrics.sp12),
          Row(
            children: [
              WafaButton(
                label: 'Reject',
                variant: WafaButtonVariant.secondary,
                icon: LucideIcons.x,
                onPressed: _sending ? null : widget.onReject,
              ),
              const Spacer(),
              WafaButton(
                label: _sending ? 'Sending…' : 'Confirm & send',
                icon: LucideIcons.send,
                onPressed: _sending ? null : _confirm,
              ),
            ],
          ),
          SizedBox(height: metrics.sp4),
          Text(
            'Nothing is sent until you tap Confirm & send.',
            style: typo.micro.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _field(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
  }) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: typo.uiLabel.copyWith(color: colors.textSecondary)),
        SizedBox(height: metrics.sp4),
        TextField(
          controller: controller,
          maxLines: maxLines,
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
  }
}
