import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'landlord_profile_providers.dart';

class TrustExplanationScreen extends ConsumerWidget {
  const TrustExplanationScreen({super.key, required this.landlordId});

  final String landlordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final explanation = ref.watch(landlordTrustExplanationProvider(landlordId));

    return Scaffold(
      appBar: AppBar(title: const Text('About the trust indicator')),
      body: explanation.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load the trust explanation.'),
              TextButton(
                onPressed: () => ref.invalidate(
                  landlordTrustExplanationProvider(landlordId),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (trust) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Chip(
              avatar: const Icon(Icons.shield_outlined),
              label: Text(trust.badge.label),
            ),
            const SizedBox(height: 16),
            Text(trust.reason, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Text('Tip: ${trust.advice}'),
            const SizedBox(height: 24),
            Text(
              'How the posting-count rule works',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'The app counts this landlord’s published, available listings. '
              'Three or fewer is labelled “Likely owner”; 4–19 is “Check '
              'carefully”; 20 or more is “Likely broker”. The thresholds are '
              'a simple deterministic rule, not an AI judgment.',
            ),
            const SizedBox(height: 16),
            const Text(
              'A posting count, student review, or AI analysis cannot prove '
              'that a landlord is safe. Meet in person, view the room, check '
              'the ownership or rental documents, and do not pay before you '
              'are comfortable.',
              key: Key('trust_safety_disclaimer'),
            ),
          ],
        ),
      ),
    );
  }
}
