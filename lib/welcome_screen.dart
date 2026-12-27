import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth/auth_models.dart';
import 'auth/auth_providers.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final session = ref.watch(authSessionProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Icon(
                        Icons.home_work_outlined,
                        color: colors.primary,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Find a room.\nKnow who you rent from.',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'A student-first way to find rooms and learn about '
                    'landlords in Tashkent.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (session != null) ...[
                    Text(
                      'Signed in as ${session.email}',
                      key: const Key('welcome_signed_in_text'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ..._actions(context, ref, session),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(
    BuildContext context,
    WidgetRef ref,
    AuthSession? session,
  ) {
    Widget wide(Widget child) => SizedBox(width: double.infinity, child: child);
    const gap = SizedBox(height: 12);

    if (session == null) {
      return [
        wide(
          FilledButton.icon(
            onPressed: () => context.pushNamed('explore'),
            icon: const Icon(Icons.search),
            label: const Text('Browse rooms'),
          ),
        ),
        gap,
        wide(
          OutlinedButton.icon(
            key: const Key('welcome_sign_in_button'),
            onPressed: () => context.pushNamed('sign-in'),
            icon: const Icon(Icons.login),
            label: const Text('Sign in'),
          ),
        ),
        gap,
        wide(
          TextButton(
            key: const Key('welcome_sign_up_button'),
            onPressed: () => context.pushNamed('sign-up'),
            child: const Text('Create an account'),
          ),
        ),
      ];
    }

    final signOut = wide(
      TextButton(
        key: const Key('welcome_sign_out_button'),
        onPressed: () => ref.read(authSessionProvider.notifier).signOut(),
        child: const Text('Sign out'),
      ),
    );

    final settings = wide(
      OutlinedButton.icon(
        key: const Key('welcome_account_settings_button'),
        onPressed: () => context.pushNamed('account-settings'),
        icon: const Icon(Icons.manage_accounts_outlined),
        label: const Text('Account settings'),
      ),
    );

    if (!session.roleSelected) {
      return [
        wide(
          FilledButton.icon(
            key: const Key('welcome_choose_role_button'),
            onPressed: () => context.pushNamed('role-selection'),
            icon: const Icon(Icons.how_to_reg_outlined),
            label: const Text('Choose your role'),
          ),
        ),
        gap,
        signOut,
      ];
    }

    if (session.role == UserRole.landlord) {
      return [
        wide(
          FilledButton.icon(
            key: const Key('welcome_dashboard_button'),
            onPressed: () => context.pushNamed('landlord-dashboard'),
            icon: const Icon(Icons.dashboard_outlined),
            label: const Text('Landlord dashboard'),
          ),
        ),
        gap,
        wide(
          FilledButton.icon(
            key: const Key('welcome_post_room_button'),
            onPressed: () => context.pushNamed('create-listing'),
            icon: const Icon(Icons.add_home_outlined),
            label: const Text('Post a room'),
          ),
        ),
        gap,
        wide(
          OutlinedButton.icon(
            key: const Key('welcome_my_profile_button'),
            onPressed: () => context.pushNamed(
              'landlord-profile',
              pathParameters: {'id': session.userId},
            ),
            icon: const Icon(Icons.person_outline),
            label: const Text('My landlord profile'),
          ),
        ),
        gap,
        settings,
        gap,
        signOut,
      ];
    }

    return [
      wide(
        FilledButton.icon(
          onPressed: () => context.pushNamed('explore'),
          icon: const Icon(Icons.search),
          label: const Text('Browse rooms'),
        ),
      ),
      gap,
      wide(
        OutlinedButton.icon(
          key: const Key('welcome_requests_button'),
          onPressed: () => context.pushNamed('viewing-requests'),
          icon: const Icon(Icons.event_note_outlined),
          label: const Text('My viewing requests'),
        ),
      ),
      gap,
      settings,
      gap,
      signOut,
    ];
  }
}
