import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_messages.dart';
import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../auth/auth_validators.dart';
import '../data/contact_repository.dart' show studentProfilePhoneProvider;
import 'account_providers.dart';
import 'account_validators.dart';
import 'signed_out_notice.dart';

class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final appBar = AppBar(title: const Text('Account settings'));

    if (session == null) {
      return Scaffold(
        appBar: appBar,
        body: const SafeArea(
          child: SignedOutNotice(
            message: 'Sign in to see and change your account settings.',
          ),
        ),
      );
    }

    final profile = ref.watch(accountProfileProvider);
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _SettingsLoadError(
            error: error,
            onRetry: () => ref.invalidate(accountProfileProvider),
          ),
          data: (data) => _SettingsForm(email: session.email, profile: data),
        ),
      ),
    );
  }
}

class _SettingsLoadError extends StatelessWidget {
  const _SettingsLoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is AuthFailure
        ? authFailureMessage((error as AuthFailure).reason)
        : 'Could not load your account.';
    return Center(
      key: const Key('settings_load_error'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('settings_retry_button'),
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.email, required this.profile});

  final String email;
  final AccountProfile profile;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController = TextEditingController(
    text: widget.profile.displayName,
  );
  late final TextEditingController _phoneController = TextEditingController(
    text: widget.profile.phone ?? '',
  );
  bool _saving = false;
  bool _saved = false;
  String? _errorMessage;

  bool get _isLandlord => widget.profile.role == UserRole.landlord;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _clearSavedNotice() {
    if (_saved) {
      setState(() => _saved = false);
    }
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final phoneInput = _phoneController.text.trim();
    final phone = phoneInput.isEmpty
        ? null
        : AuthValidators.normalizePhone(phoneInput);

    setState(() {
      _saving = true;
      _saved = false;
      _errorMessage = null;
    });
    try {
      final updated = await ref
          .read(authSessionProvider.notifier)
          .updateProfile(displayName: _nameController.text, phone: phone);
      // The contact screen reads the same phone, so make it look again.
      ref.invalidate(studentProfilePhoneProvider);
      if (!mounted) {
        return;
      }
      _nameController.text = updated.displayName;
      _phoneController.text = updated.phone ?? '';
      setState(() => _saved = true);
    } on AuthFailure catch (failure) {
      if (!mounted) {
        return;
      }
      setState(() => _errorMessage = authFailureMessage(failure.reason));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _confirmSignOut() async {
    // Signing out rebuilds the screen without this form, so take the router
    // now instead of relying on this widget still being mounted afterwards.
    final router = GoRouter.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('sign_out_dialog'),
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again to use your account.',
        ),
        actions: [
          TextButton(
            key: const Key('sign_out_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('sign_out_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await ref.read(authSessionProvider.notifier).signOut();
    router.goNamed('welcome');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            onChanged: _clearSavedNotice,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ReadOnlyRow(
                  label: 'Email',
                  value: widget.email,
                  valueKey: const Key('settings_email_value'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('settings_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Display name'),
                  validator: AccountValidators.validateDisplayName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('settings_phone_field'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone number',
                    hintText: 'e.g. +998 90 123 45 67',
                    helperText: _isLandlord
                        ? 'Not verified. Students see it only when they '
                              'contact you.'
                        : 'Optional. Not verified and not shown publicly. '
                              'It is needed to request a viewing.',
                    helperMaxLines: 3,
                  ),
                  validator: (value) => AccountValidators.validatePhone(
                    value,
                    required: _isLandlord,
                  ),
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 16),
                _ReadOnlyRow(
                  label: 'Role',
                  value: _isLandlord ? 'Landlord' : 'Student',
                  valueKey: const Key('settings_role_value'),
                  note: 'Your role cannot be changed here.',
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    key: const Key('settings_error_text'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                if (_saved) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Changes saved.',
                    key: const Key('settings_saved_text'),
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('settings_save_button'),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save changes'),
                ),
                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const Key('settings_sign_out_button'),
                  onPressed: _confirmSignOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({
    required this.label,
    required this.value,
    required this.valueKey,
    this.note,
  });

  final String label;
  final String value;
  final Key valueKey;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(value, key: valueKey, style: theme.textTheme.bodyLarge),
        if (note != null) ...[
          const SizedBox(height: 2),
          Text(
            note!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
