import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/auth_repository.dart';
import '../../../core/state/auth_controller.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../application/auth_validators.dart';
import 'widgets/auth_layout.dart';
import '../../../core/widgets/voxora_consent.dart';

/// Which account form is shown.
enum AuthMode {
  login('Welcome back', 'Log in'),
  signup('Create your account', 'Create account'),
  forgotPassword('Reset your password', 'Send reset link'),
  newPassword('Choose a new password', 'Save password');

  const AuthMode(this.title, this.action);

  final String title;
  final String action;

  bool get asksEmail => this != newPassword;
  bool get asksPassword => this != forgotPassword;
  bool get createsPassword => this == signup || this == newPassword;
}

/// Screens 04 and 05 — Log in and Sign up, plus password recovery.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.mode});

  final AuthMode mode;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  bool _isPasswordVisible = false;
  bool _agreed = false;
  String? _error;

  /// Set when the next step happens in the user's inbox.
  String? _emailSentTitle;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _formKey.currentState?.validate() != true) return;
    if (widget.mode == AuthMode.signup && !_agreed) {
      setState(
        () => _error = 'Agree to the terms and privacy policy to continue.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(authRepositoryProvider);
    final session = ref.read(authSessionProvider.notifier);
    final email = _email.text.trim();
    try {
      switch (widget.mode) {
        case AuthMode.login:
          await auth.signIn(email: email, password: _password.text);
          session.sync();
        case AuthMode.signup:
          final needsConfirmation = await auth.signUp(
            email: email,
            password: _password.text,
          );
          if (needsConfirmation) {
            if (mounted) setState(() => _emailSentTitle = 'Confirm your email');
          } else {
            session.sync();
          }
        case AuthMode.forgotPassword:
          await auth.sendPasswordReset(email);
          if (mounted) setState(() => _emailSentTitle = 'Check your email');
        case AuthMode.newPassword:
          await auth.updatePassword(_password.text);
          session.sync();
      }
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final emailSentTitle = _emailSentTitle;
    if (emailSentTitle != null) {
      return AuthLayout(
        child: VoxoraEmptyState(
          icon: LucideIcons.mail,
          title: emailSentTitle,
          message:
              'If ${_email.text.trim()} can be used, a link is on its way. '
              'Open it on this device to continue.',
          action: VoxoraButton(
            label: 'Back to log in',
            variant: VoxoraButtonVariant.secondary,
            onPressed: () => context.go(AppRoutes.login),
          ),
        ),
      );
    }

    final error = _error;
    return AuthLayout(
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(mode.title, style: VoxoraTypography.displaySmall),
              const SizedBox(height: VoxoraSpacing.lg),
              if (error != null) ...[
                VoxoraNotice(message: error, isError: true),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              if (mode.asksEmail) ...[
                TextFormField(
                  key: const ValueKey('auth-email'),
                  controller: _email,
                  validator: AuthValidators.email,
                  style: VoxoraTypography.bodyLarge,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: mode.asksPassword
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onFieldSubmitted: mode.asksPassword ? null : (_) => _submit(),
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              if (mode.asksPassword) ...[
                TextFormField(
                  key: const ValueKey('auth-password'),
                  controller: _password,
                  validator: mode.createsPassword
                      ? AuthValidators.newPassword
                      : AuthValidators.existingPassword,
                  style: VoxoraTypography.bodyLarge,
                  obscureText: !_isPasswordVisible,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  autofillHints: [
                    mode.createsPassword
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  decoration: InputDecoration(
                    labelText: mode == AuthMode.newPassword
                        ? 'New password'
                        : 'Password',
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible,
                      ),
                      icon: Icon(
                        _isPasswordVisible
                            ? LucideIcons.eyeOff
                            : LucideIcons.eye,
                        size: 18,
                      ),
                      tooltip: _isPasswordVisible
                          ? 'Hide password'
                          : 'Show password',
                    ),
                  ),
                ),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              if (mode == AuthMode.signup) ...[
                VoxoraConsentTile(
                  text:
                      'I have read and agree to the terms and privacy policy.',
                  value: _agreed,
                  onChanged: (value) => setState(() => _agreed = value),
                ),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              VoxoraButton(
                label: _busy ? 'One moment…' : mode.action,
                expand: true,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: VoxoraSpacing.sm),
              ..._links(context),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _links(BuildContext context) {
    Widget link(String label, String route) =>
        TextButton(onPressed: () => context.go(route), child: Text(label));
    return switch (widget.mode) {
      AuthMode.login => [
        link('Forgot password?', AppRoutes.forgotPassword),
        link('New to VOXORA? Create an account', AppRoutes.signup),
      ],
      AuthMode.signup => [
        link('Already have an account? Log in', AppRoutes.login),
      ],
      AuthMode.forgotPassword => [link('Back to log in', AppRoutes.login)],
      AuthMode.newPassword => const [],
    };
  }
}
