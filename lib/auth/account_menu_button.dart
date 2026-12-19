import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth_models.dart';
import 'auth_providers.dart';

enum _AccountMenuAction { settings, requests, signIn, signOut }

/// App-bar menu with the account actions that fit the signed-in person.
class AccountMenuButton extends ConsumerWidget {
  const AccountMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final isLandlord = session?.role == UserRole.landlord;

    return PopupMenuButton<_AccountMenuAction>(
      key: const Key('account_menu_button'),
      tooltip: 'Account',
      icon: const Icon(Icons.account_circle_outlined),
      onSelected: (action) {
        switch (action) {
          case _AccountMenuAction.settings:
            context.pushNamed('account-settings');
          case _AccountMenuAction.requests:
            context.pushNamed('viewing-requests');
          case _AccountMenuAction.signIn:
            context.pushNamed('sign-in');
          case _AccountMenuAction.signOut:
            ref.read(authSessionProvider.notifier).signOut();
        }
      },
      itemBuilder: (context) => [
        if (session != null) ...[
          PopupMenuItem<_AccountMenuAction>(
            enabled: false,
            child: Text(session.email),
          ),
          const PopupMenuItem<_AccountMenuAction>(
            key: Key('menu_account_settings_item'),
            value: _AccountMenuAction.settings,
            child: Text('Account settings'),
          ),
        ],
        if (!isLandlord)
          const PopupMenuItem<_AccountMenuAction>(
            key: Key('menu_requests_item'),
            value: _AccountMenuAction.requests,
            child: Text('My viewing requests'),
          ),
        if (session == null)
          const PopupMenuItem<_AccountMenuAction>(
            key: Key('menu_sign_in_item'),
            value: _AccountMenuAction.signIn,
            child: Text('Sign in'),
          )
        else
          const PopupMenuItem<_AccountMenuAction>(
            key: Key('menu_sign_out_item'),
            value: _AccountMenuAction.signOut,
            child: Text('Sign out'),
          ),
      ],
    );
  }
}
