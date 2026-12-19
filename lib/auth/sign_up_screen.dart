import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth_messages.dart';
import 'auth_models.dart';
import 'auth_providers.dart';
import 'auth_validators.dart';
import 'auth_navigation.dart';
import 'password_form_field.dart';
import 'resend_confirmation_button.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _submitting = false;
  String? _errorMessage;
  String? _confirmationEmail;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final email = _emailController.text.trim();
      final session = await ref
          .read(authSessionProvider.notifier)
          .signUp(email: email, password: _passwordController.text);
      if (!mounted) {
        return;
      }
      if (session == null) {
        setState(() => _confirmationEmail = email);
      } else {
        goToEntryFor(context, session);
      }
    } on AuthFailure catch (failure) {
      if (!mounted) {
        return;
      }
      setState(() => _errorMessage = authFailureMessage(failure.reason));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final confirmationEmail = _confirmationEmail;

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: confirmationEmail != null
                  ? _CheckEmailNotice(email: confirmationEmail)
                  : Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Join Real Landlords',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create an account with your email and a password.',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            key: const Key('auth_email_field'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                            validator: AuthValidators.validateEmail,
                          ),
                          const SizedBox(height: 16),
                          PasswordFormField(
                            key: const Key('auth_password_field'),
                            controller: _passwordController,
                            labelText: 'Password',
                            helperText: 'At least 8 characters',
                            validator: AuthValidators.validateNewPassword,
                            visibilityToggleKey: const Key(
                              'auth_password_visibility_toggle',
                            ),
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 16),
                          PasswordFormField(
                            key: const Key('auth_confirm_password_field'),
                            controller: _confirmController,
                            labelText: 'Confirm password',
                            validator: (value) =>
                                AuthValidators.validateConfirmPassword(
                                  value,
                                  _passwordController.text,
                                ),
                            visibilityToggleKey: const Key(
                              'auth_confirm_visibility_toggle',
                            ),
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 16),
                            Text(
                              _errorMessage!,
                              key: const Key('auth_error_text'),
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ],
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const Key('auth_submit_button'),
                            onPressed: _submitting ? null : _submit,
                            child: _submitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Create account'),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            key: const Key('auth_switch_button'),
                            onPressed: () =>
                                context.pushReplacementNamed('sign-in'),
                            child: const Text(
                              'Already have an account? Sign in',
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckEmailNotice extends StatelessWidget {
  const _CheckEmailNotice({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const Key('sign_up_check_email'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.mark_email_unread_outlined,
          size: 48,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Check your email',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'We sent a confirmation link to $email. '
          'Open it, then sign in.',
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ResendConfirmationButton(email: email),
        FilledButton(
          key: const Key('auth_go_to_sign_in_button'),
          onPressed: () => context.pushReplacementNamed('sign-in'),
          child: const Text('Go to sign in'),
        ),
      ],
    );
  }
}
