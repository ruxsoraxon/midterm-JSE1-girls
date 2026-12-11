import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'auth_models.dart';

/// Opens the right entry point for a signed-in account.
void goToEntryFor(BuildContext context, AuthSession session) {
  if (session.role == UserRole.landlord) {
    context.goNamed('landlord-profile', pathParameters: {'id': session.userId});
  } else {
    context.goNamed('explore');
  }
}
