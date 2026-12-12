import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../application/auth_controller.dart';
import '../data/auth_config.dart';

/// Supabase Auth login gate screen (email + password, sign-in / sign-up).
///
/// Shown only when the backend reports `REQUIRE_AUTH=true` (VPS deploy)
/// or `WAFA_FORCE_LOGIN=true`. Local Mac mode (gate OFF) never sees this
/// screen. Uses Wafa theme tokens only — zero hardcoded visuals.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUpMode = false;
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final ok = _signUpMode
        ? await ref
              .read(authControllerProvider.notifier)
              .signUp(email: _email.text, password: _password.text)
        : await ref
              .read(authControllerProvider.notifier)
              .signIn(email: _email.text, password: _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      // Gate widget swaps to the shell automatically (state change).
      return;
    }
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 16, color: colors.textSecondary),
      suffixIcon: suffix,
      filled: true,
      fillColor: colors.bgElevated,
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final authState = ref.watch(authControllerProvider);
    final configured = AuthConfig.isConfigured;

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: EdgeInsets.all(metrics.sp24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    LucideIcons.lock,
                    size: 28,
                    color: colors.accentSky,
                  ),
                  SizedBox(height: metrics.sp16),
                  Text(
                    'Wafa Architect AI',
                    textAlign: TextAlign.center,
                    style: typo.heading.copyWith(color: colors.textPrimary),
                  ),
                  SizedBox(height: metrics.sp8),
                  Text(
                    _signUpMode
                        ? 'Create your account to continue.'
                        : 'Sign in to continue to your workspace.',
                    textAlign: TextAlign.center,
                    style: typo.body.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  SizedBox(height: metrics.sp24),
                  if (!configured)
                    Semantics(
                      label: 'Login is not configured in this build',
                      child: Text(
                        'Login keys are missing in this build. Rebuild with '
                        '--dart-define=SUPABASE_URL and '
                        '--dart-define=SUPABASE_ANON_KEY.',
                        textAlign: TextAlign.center,
                        style: typo.body.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  if (authState.errorMessage != null) ...[
                    Semantics(
                      label: 'Error: ${authState.errorMessage}',
                      child: Text(
                        authState.errorMessage!,
                        textAlign: TextAlign.center,
                        style: typo.body.copyWith(
                          color: colors.statusError,
                        ),
                      ),
                    ),
                    SizedBox(height: metrics.sp16),
                  ],
                  TextFormField(
                    controller: _email,
                    enabled: !_busy && configured,
                    keyboardType: TextInputType.emailAddress,
                    style: typo.body.copyWith(color: colors.textPrimary),
                    decoration: _fieldDecoration(
                      hint: 'you@example.com',
                      icon: LucideIcons.mail,
                    ),
                    validator: (v) {
                      final t = v?.trim() ?? '';
                      if (t.isEmpty) return 'Email is required';
                      if (!t.contains('@')) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  SizedBox(height: metrics.sp12),
                  TextFormField(
                    controller: _password,
                    enabled: !_busy && configured,
                    obscureText: _obscure,
                    style: typo.body.copyWith(color: colors.textPrimary),
                    decoration: _fieldDecoration(
                      hint: 'Password',
                      icon: LucideIcons.keyRound,
                      suffix: IconButton(
                        icon: Icon(
                          _obscure ? LucideIcons.eyeOff : LucideIcons.eye,
                          size: 16,
                          color: colors.textSecondary,
                        ),
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) {
                      if ((v ?? '').isEmpty) return 'Password is required';
                      if (_signUpMode && v!.length < 6) {
                        return 'At least 6 characters';
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) => _busy ? null : _submit(),
                  ),
                  SizedBox(height: metrics.sp20),
                  Semantics(
                    button: true,
                    label: _signUpMode ? 'Create account' : 'Sign in',
                    child: WafaButton(
                      label: _busy
                          ? 'Please wait…'
                          : (_signUpMode ? 'Create account' : 'Sign in'),
                      icon: _signUpMode
                          ? LucideIcons.userPlus
                          : LucideIcons.logIn,
                      onPressed: (_busy || !configured) ? null : _submit,
                    ),
                  ),
                  SizedBox(height: metrics.sp12),
                  Center(
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() => _signUpMode = !_signUpMode),
                      child: Text(
                        _signUpMode
                            ? 'Already have an account? Sign in'
                            : 'New here? Create an account',
                        style: typo.body.copyWith(
                          color: colors.accentSky,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
