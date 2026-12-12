import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'auth_models.dart';

/// Opens the right next screen for a signed-in account: the role step if it
/// was never finished, otherwise the student or landlord entry point.
void goToEntryFor(BuildContext context, AuthSession session) {
  if (!session.roleSelected) {
    context.goNamed('role-selection');
    return;
  }
  if (session.role == UserRole.landlord) {
    context.goNamed('landlord-profile', pathParameters: {'id': session.userId});
  } else {
    context.goNamed('explore');
  }
}
