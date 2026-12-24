import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth_messages.dart';
import 'auth_models.dart';
import 'auth_navigation.dart';
import 'auth_providers.dart';
import 'auth_validators.dart';
import 'password_form_field.dart';
import 'resend_confirmation_button.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submitting = false;
  String? _errorMessage;
  String? _unconfirmedEmail;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
      _unconfirmedEmail = null;
    });
    try {
      final session = await ref
          .read(authSessionProvider.notifier)
          .signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (!mounted) {
        return;
      }
      goToEntryFor(context, session);
    } on AuthFailure catch (failure) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = authFailureMessage(failure.reason);
        if (failure.reason == AuthFailureReason.emailNotConfirmed) {
          _unconfirmedEmail = _emailController.text.trim();
        }
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Welcome back', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in with your email and password.',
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
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: AuthValidators.validateEmail,
                    ),
                    const SizedBox(height: 16),
                    PasswordFormField(
                      key: const Key('auth_password_field'),
                      controller: _passwordController,
                      labelText: 'Password',
                      validator: AuthValidators.validateSignInPassword,
                      visibilityToggleKey: const Key(
                        'auth_password_visibility_toggle',
                      ),
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const Key('auth_forgot_password_button'),
                        onPressed: () => context.pushNamed(
                          'forgot-password',
                          extra: _emailController.text.trim(),
                        ),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        key: const Key('auth_error_text'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      if (_unconfirmedEmail != null)
                        ResendConfirmationButton(email: _unconfirmedEmail!),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('auth_submit_button'),
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Sign in'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      key: const Key('auth_switch_button'),
                      onPressed: () => context.pushReplacementNamed('sign-up'),
                      child: const Text('New here? Create an account'),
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
