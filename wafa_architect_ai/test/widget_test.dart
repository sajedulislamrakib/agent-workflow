import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/main.dart';

void main() {
  testWidgets('WafaArchitectApp boots inside ProviderScope', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: WafaArchitectApp()));
    expect(find.text('Wafa Architect AI — Phase 1 Initialized'), findsOneWidget);
  });
}
