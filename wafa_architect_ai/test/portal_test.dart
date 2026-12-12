import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/features/portal/application/portal_controller.dart';
import 'package:wafa_architect_ai/features/portal/domain/portal_models.dart';
import 'package:wafa_architect_ai/features/portal/presentation/portal_root.dart';
import 'package:wafa_architect_ai/features/portal/presentation/portal_switcher_screen.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/productivity/application/productivity_controller.dart';
import 'package:wafa_architect_ai/features/productivity/domain/google_workspace_models.dart';
import 'package:wafa_architect_ai/features/productivity/presentation/productivity_screen.dart';

void main() {
  group('PortalController', () {
    test('boots into the Client portal shell', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(portalControllerProvider);
      expect(state.activePortal, PortalKind.client);
      expect(state.showSwitcher, isFalse);
    });

    test('selectPortal switches portal and hides the switcher', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(portalControllerProvider.notifier);

      notifier.showSwitcher();
      expect(container.read(portalControllerProvider).showSwitcher, isTrue);

      notifier.selectPortal(PortalKind.freelance);
      final state = container.read(portalControllerProvider);
      expect(state.activePortal, PortalKind.freelance);
      expect(state.showSwitcher, isFalse);
    });
  });

  testWidgets('portal switcher renders all four portals', (tester) async {
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp(theme: buildWafaDarkTheme(), home: const PortalSwitcherScreen())),
    );
    await tester.pump();

    expect(find.text('Personal Productivity'), findsOneWidget);
    expect(find.text('Client Portal'), findsOneWidget);
    expect(find.text('Production Portal'), findsOneWidget);
    expect(find.text('Freelance Portal'), findsOneWidget);
  });

  testWidgets('Productivity portal shows honest disconnected state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          portalControllerProvider.overrideWith(() => _AlwaysProductivity()),
          // Hermetic: never fires the real Dio connection probe in tests.
          productivityControllerProvider.overrideWith(
            () => _HermeticProductivity(),
          ),
        ],
        child: MaterialApp(theme: buildWafaDarkTheme(), home: const ProductivityScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Google Workspace not connected'), findsOneWidget);
  });

  testWidgets('PortalRoot shows switcher when showSwitcher is true', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          portalControllerProvider.overrideWith(() => _SwitcherVisible()),
        ],
        child: MaterialApp(theme: buildWafaDarkTheme(), home: const PortalRoot()),
      ),
    );
    await tester.pump();

    expect(find.byType(PortalSwitcherScreen), findsOneWidget);
  });
}

class _AlwaysProductivity extends PortalController {
  @override
  PortalState build() => const PortalState(
    activePortal: PortalKind.productivity,
    showSwitcher: false,
  );
}

/// Disconnected without probing — keeps the widget test hermetic.
class _HermeticProductivity extends ProductivityController {
  @override
  ProductivityState build() => const ProductivityDisconnected();
}

class _SwitcherVisible extends PortalController {
  @override
  PortalState build() => const PortalState(
    activePortal: PortalKind.client,
    showSwitcher: true,
  );
}
