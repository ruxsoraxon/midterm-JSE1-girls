import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../listing_form/create_listing_form_screen.dart';
import 'landlord_only_screen.dart';
import 'listing_draft.dart';

class DraftDetailsScreen extends ConsumerWidget {
  const DraftDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    if (session == null || session.role != UserRole.landlord) {
      return const LandlordOnlyScreen(title: 'Post a room');
    }

    final draft = ref.read(listingDraftProvider);
    return CreateListingFormScreen(
      initialData: draft.title.isEmpty ? null : draft.toListingFormData(),
      onSubmitted: (data) {
        ref.read(listingDraftProvider.notifier).saveFormData(data);
        context.pushNamed('draft-location');
      },
    );
  }
}
