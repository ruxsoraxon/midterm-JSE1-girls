import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_messages.dart';
import 'auth_models.dart';
import 'auth_providers.dart';

/// "Resend confirmation email" with its own sent and failed messages.
class ResendConfirmationButton extends ConsumerStatefulWidget {
  const ResendConfirmationButton({super.key, required this.email});

  final String email;

  @override
  ConsumerState<ResendConfirmationButton> createState() =>
      _ResendConfirmationButtonState();
}

class _ResendConfirmationButtonState
    extends ConsumerState<ResendConfirmationButton> {
  bool _sending = false;
  String? _message;
  bool _failed = false;

  Future<void> _resend() async {
    if (_sending) {
      return;
    }
    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      await ref.read(authServiceProvider).resendConfirmation(widget.email);
      if (!mounted) {
        return;
      }
      setState(() {
        _failed = false;
        _message = 'Confirmation email sent to ${widget.email}.';
      });
    } on AuthFailure catch (failure) {
      if (!mounted) {
        return;
      }
      setState(() {
        _failed = true;
        _message = authFailureMessage(failure.reason);
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton(
          key: const Key('resend_confirmation_button'),
          onPressed: _sending ? null : _resend,
          child: _sending
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Resend confirmation email'),
        ),
        if (_message != null)
          Text(
            _message!,
            key: const Key('resend_confirmation_message'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _failed
                  ? theme.colorScheme.error
                  : theme.colorScheme.primary,
            ),
          ),
      ],
    );
  }
}
