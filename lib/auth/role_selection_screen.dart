import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth_messages.dart';
import 'auth_models.dart';
import 'auth_navigation.dart';
import 'auth_providers.dart';
import 'auth_validators.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  UserRole? _selectedRole;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _select(UserRole role) {
    setState(() {
      _selectedRole = role;
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final role = _selectedRole;
    if (role == null) {
      setState(() => _errorMessage = 'Choose student or landlord to continue.');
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
      final session = await ref
          .read(authSessionProvider.notifier)
          .selectRole(
            role: role,
            phone: role == UserRole.landlord
                ? AuthValidators.normalizePhone(_phoneController.text)
                : null,
          );
      if (!mounted) {
        return;
      }
      goToEntryFor(context, session);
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

  Future<void> _useDifferentAccount() async {
    await ref.read(authSessionProvider.notifier).signOut();
    if (!mounted) {
      return;
    }
    context.goNamed('sign-up');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLandlord = _selectedRole == UserRole.landlord;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose your role'),
        automaticallyImplyLeading: false,
      ),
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
                    Text(
                      'How will you use the app?',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You can pick one role for this account.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _RoleCard(
                      key: const Key('role_student_card'),
                      icon: Icons.school_outlined,
                      title: 'I am a student',
                      subtitle: 'I am looking for a room near my university.',
                      selected: _selectedRole == UserRole.student,
                      onTap: () => _select(UserRole.student),
                    ),
                    const SizedBox(height: 12),
                    _RoleCard(
                      key: const Key('role_landlord_card'),
                      icon: Icons.home_work_outlined,
                      title: 'I am a landlord',
                      subtitle: 'I want to post rooms for students.',
                      selected: isLandlord,
                      onTap: () => _select(UserRole.landlord),
                    ),
                    if (isLandlord) ...[
                      const SizedBox(height: 24),
                      TextFormField(
                        key: const Key('role_phone_field'),
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone number',
                          hintText: 'e.g. +998 90 123 45 67',
                          helperText:
                              'Students can use it to contact you. '
                              'It is not used to sign in.',
                          helperMaxLines: 2,
                        ),
                        validator: AuthValidators.validatePhone,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ],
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
                      key: const Key('role_continue_button'),
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Continue'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      key: const Key('role_switch_account_button'),
                      onPressed: _submitting ? null : _useDifferentAccount,
                      child: const Text('Not you? Use a different account'),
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

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: colors.primary, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
