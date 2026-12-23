import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'landlord_profile_providers.dart';

class ActiveLandlordListingsScreen extends ConsumerWidget {
  const ActiveLandlordListingsScreen({super.key, required this.landlordId});

  final String landlordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(landlordActiveListingsProvider(landlordId));

    return Scaffold(
      appBar: AppBar(title: const Text('Active listings')),
      body: listings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load active listings.'),
              TextButton(
                onPressed: () =>
                    ref.invalidate(landlordActiveListingsProvider(landlordId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (items) => items.isEmpty
            ? const Center(
                key: Key('landlord_active_listings_empty'),
                child: Text('No active listings right now.'),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final listing = items[index];
                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      key: Key('active_listing_${listing.id}'),
                      title: Text(listing.title),
                      subtitle: Text('${listing.district} · Available'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushNamed(
                        'listing-details',
                        pathParameters: {'id': listing.id},
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
