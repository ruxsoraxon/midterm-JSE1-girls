import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shown when an account screen is opened without being signed in.
class SignedOutNotice extends StatelessWidget {
  const SignedOutNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('account_signed_out_notice'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('You are signed out', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('signed_out_sign_in_button'),
              onPressed: () => context.pushNamed('sign-in'),
              child: const Text('Sign in'),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('signed_out_sign_up_button'),
              onPressed: () => context.pushNamed('sign-up'),
              child: const Text('Create an account'),
            ),
          ],
        ),
      ),
    );
  }
}
