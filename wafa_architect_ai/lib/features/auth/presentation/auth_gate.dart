import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import 'login_screen.dart';

/// Gates the app behind Supabase login only when required.
///
/// - `unknown`  → brief neutral loading (never blocks local open mode for
///   more than the probe timeout; probe failure resolves to open).
/// - `open`     → backend gate OFF (local Mac) → child (shell) directly.
/// - `signedOut`→ login screen.
/// - `signedIn` → child (shell).
/// On transition to `signedOut`, any existing shell state is disposed
/// by the framework when the subtree is replaced.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    return switch (state.status) {
      AuthStatus.unknown => const _GateLoading(),
      AuthStatus.open || AuthStatus.signedIn => child,
      AuthStatus.signedOut => const LoginScreen(),
    };
  }
}

class _GateLoading extends StatelessWidget {
  const _GateLoading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
