import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/main.dart';

void main() {
  testWidgets('WafaArchitectApp renders three-pane shell at desktop size',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: WafaArchitectApp()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pane-sidebar')), findsOneWidget);
    expect(find.byKey(const Key('pane-canvas')), findsOneWidget);
    expect(find.byKey(const Key('pane-explorer')), findsOneWidget);
    expect(find.text('New Session'), findsOneWidget);
  });
}
