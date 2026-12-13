import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../formatters.dart';
import '../models/listing.dart';

class CompareListingsScreen extends StatelessWidget {
  const CompareListingsScreen({super.key, required this.listings});

  final List<Listing> listings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Compare listings')),
      body: SafeArea(
        top: false,
        child: listings.length < 2
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.compare_arrows_outlined,
                        size: 52,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Select at least 2 saved listings to compare',
                        style: theme.textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => context.pop(),
                        child: const Text('Back to saved listings'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    key: const Key('compare_listings_table'),
                    headingRowColor: WidgetStatePropertyAll(
                      colors.surfaceContainerHighest,
                    ),
                    columns: [
                      const DataColumn(label: Text('Feature')),
                      for (final listing in listings)
                        DataColumn(
                          label: SizedBox(
                            width: 170,
                            child: Text(
                              listing.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ),
                    ],
                    rows: [
                      _buildRow(
                        'Monthly rent',
                        listings.map((l) => formatRentUzs(l.monthlyRentUzs)),
                      ),
                      _buildRow('District', listings.map((l) => l.district)),
                      _buildRow(
                        'Room count',
                        listings.map((l) => '${l.roomCount}'),
                      ),
                      _buildRow(
                        'Property type',
                        listings.map((l) => l.propertyType),
                      ),
                      _buildRow(
                        'Amenities',
                        listings.map(
                          (l) => l.amenities.isEmpty
                              ? 'None listed'
                              : l.amenities.join(', '),
                        ),
                      ),
                      DataRow(
                        cells: [
                          const DataCell(
                            Text(
                              'Action',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          for (final listing in listings)
                            DataCell(
                              OutlinedButton.icon(
                                key: Key('compare_contact_${listing.id}'),
                                onPressed: () => context.pushNamed(
                                  'contact-landlord',
                                  pathParameters: {'id': listing.id},
                                ),
                                icon: const Icon(
                                  Icons.phone_outlined,
                                  size: 16,
                                ),
                                label: const Text('Contact'),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  DataRow _buildRow(String label, Iterable<String> values) {
    return DataRow(
      cells: [
        DataCell(
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        for (final value in values)
          DataCell(SizedBox(width: 170, child: Text(value))),
      ],
    );
  }
}
