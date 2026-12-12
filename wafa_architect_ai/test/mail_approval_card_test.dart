import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/productivity/presentation/mail_approval_card.dart';

/// Confirm-before-send contract (Phase 3): Confirm fires exactly once with
/// the (possibly edited) fields; Reject dismisses with zero sends.
void main() {
  testWidgets('Confirm sends the edited fields exactly once', (tester) async {
    final sent = <({String to, String subject, String body})>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: MailApprovalCard(
            initialTo: 'billing@acme.com',
            initialSubject: 'Re: Invoice #42 overdue',
            initialBody: 'Original draft body.',
            onConfirm: ({required to, required subject, required body}) async {
              sent.add((to: to, subject: subject, body: body));
              return true;
            },
            onReject: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField).last, 'Edited body text.');
    await tester.pump();
    await tester.tap(find.text('Confirm & send'));
    await tester.pumpAndSettle();

    expect(sent, hasLength(1));
    expect(sent.single.to, 'billing@acme.com');
    expect(sent.single.subject, 'Re: Invoice #42 overdue');
    expect(sent.single.body, 'Edited body text.');
  });

  testWidgets('Reject dismisses with zero sends', (tester) async {
    var sends = 0;
    var rejected = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: MailApprovalCard(
            initialTo: 'a@b.com',
            initialSubject: 'Hi',
            initialBody: 'Body',
            onConfirm: ({required to, required subject, required body}) async {
              sends++;
              return true;
            },
            onReject: () => rejected = true,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Reject'));
    await tester.pump();

    expect(sends, 0);
    expect(rejected, isTrue);
  });
}
