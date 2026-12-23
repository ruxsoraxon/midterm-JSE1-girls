import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../data/listing_repository.dart';
import '../data/listing_sort.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;
import '../formatters.dart';
import '../search_results/search_results_providers.dart';
import 'map_providers.dart';

/// Tashkent city centre, used when there is no campus and nothing to show.
const LatLng _defaultCenter = LatLng(41.3111, 69.2797);
const double _defaultZoom = 12;
const double _campusZoom = 13;

/// The current search results on a map. The markers come from the same
/// results as the list (query, filters, sort and campus), so nothing is
/// filtered or measured a second time. Listings without coordinates have no
/// marker, and the screen says how many are left out.
class MapResultsScreen extends ConsumerStatefulWidget {
  const MapResultsScreen({super.key});

  @override
  ConsumerState<MapResultsScreen> createState() => _MapResultsScreenState();
}

class _MapResultsScreenState extends ConsumerState<MapResultsScreen> {
  final MapController _mapController = MapController();
  bool _tilesFailed = false;

  static LatLng _campusPoint(UniversityCampus campus) =>
      LatLng(campus.latitude, campus.longitude);

  /// The point the map starts on: the campus if there is one, otherwise the
  /// middle of the located listings, otherwise the city centre.
  static LatLng _startCenter(
    UniversityCampus? campus,
    List<SearchResult> located,
  ) {
    if (campus != null) return _campusPoint(campus);
    if (located.isEmpty) return _defaultCenter;
    var latitude = 0.0;
    var longitude = 0.0;
    for (final result in located) {
      latitude += result.listing.latitude!;
      longitude += result.listing.longitude!;
    }
    return LatLng(latitude / located.length, longitude / located.length);
  }

  static List<SearchResult> _located(List<SearchResult> items) => [
    for (final item in items)
      if (item.listing.latitude != null && item.listing.longitude != null)
        item,
  ];

  @override
  Widget build(BuildContext context) {
    // Changing the campus re-centres the map on it.
    ref.listen<UniversityCampus?>(selectedCampusProvider, (previous, next) {
      if (next != null) _mapController.move(_campusPoint(next), _campusZoom);
    });
    // Without a campus, centre on the results once they have loaded.
    ref.listen<AsyncValue<List<SearchResult>>>(searchResultsProvider, (
      previous,
      next,
    ) {
      final items = next.value;
      if (items == null || previous?.value != null) return;
      if (ref.read(selectedCampusProvider) != null) return;
      final located = _located(items);
      if (located.isNotEmpty) {
        _mapController.move(_startCenter(null, located), _defaultZoom);
      }
    });

    final results = ref.watch(searchResultsProvider);
    final campus = ref.watch(selectedCampusProvider);
    final config = ref.watch(mapTileConfigProvider);
    final tileProvider = ref.watch(mapTileProviderProvider);
    final items = results.value ?? const <SearchResult>[];
    final located = _located(items);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map'),
        actions: [
          TextButton.icon(
            key: const Key('map_filters_button'),
            onPressed: () => context.pushNamed('filters'),
            icon: const Icon(Icons.tune),
            label: const Text('Filters'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            key: const Key('results_map'),
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _startCenter(campus, located),
              initialZoom: campus != null ? _campusZoom : _defaultZoom,
              minZoom: 3,
              maxZoom: 20,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              if (config.hasApiKey)
                TileLayer(
                  urlTemplate: config.urlTemplate,
                  userAgentPackageName: 'real_landlords_for_students',
                  maxNativeZoom: 20,
                  retinaMode: MediaQuery.devicePixelRatioOf(context) > 1,
                  tileProvider: tileProvider,
                  errorTileCallback: (tile, error, stackTrace) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !_tilesFailed) {
                        setState(() => _tilesFailed = true);
                      }
                    });
                  },
                ),
              MarkerLayer(
                markers: [
                  if (campus != null)
                    Marker(
                      key: const Key('map_campus_marker'),
                      point: _campusPoint(campus),
                      width: 40,
                      height: 40,
                      child: Tooltip(
                        message: campus.universityName,
                        child: Icon(
                          Icons.school,
                          size: 32,
                          color: Theme.of(context).colorScheme.tertiary,
                        ),
                      ),
                    ),
                  for (final result in located)
                    Marker(
                      key: Key('map_marker_${result.listing.id}'),
                      point: LatLng(
                        result.listing.latitude!,
                        result.listing.longitude!,
                      ),
                      width: 104,
                      height: 66,
                      alignment: Alignment.topCenter,
                      child: _ListingMarker(
                        result: result,
                        onTap: () => context.pushNamed(
                          'listing-details',
                          pathParameters: {'id': result.listing.id},
                        ),
                      ),
                    ),
                ],
              ),
              // Always visible, also while tiles load or fail.
              SafeArea(
                child: SimpleAttributionLayer(
                  builder: (context) =>
                      const Text(mapAttributionText, key: Key('map_attribution')),
                ),
              ),
            ],
          ),
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: _MapStatus(
              results: results,
              shown: located.length,
              total: items.length,
              campus: campus,
              hasApiKey: config.hasApiKey,
              tilesFailed: _tilesFailed,
              onRetry: () => ref.invalidate(loadListingsProvider),
              onFilters: () => context.pushNamed('filters'),
            ),
          ),
        ],
      ),
    );
  }
}

/// One listing on the map: a pin, and the distance when a campus is selected.
class _ListingMarker extends StatelessWidget {
  const _ListingMarker({required this.result, required this.onTap});

  final SearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final distance = result.distanceKm;

    return Semantics(
      button: true,
      label: [
        result.listing.title,
        if (distance != null) formatDistanceKm(distance),
      ].join(', '),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (distance != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    formatDistanceKm(distance),
                    key: Key('map_distance_${result.listing.id}'),
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ),
            Icon(Icons.location_on, size: 36, color: colors.primary),
          ],
        ),
      ),
    );
  }
}

/// The message card over the map: loading, an error with Retry, an empty
/// result, or how many listings are shown.
class _MapStatus extends StatelessWidget {
  const _MapStatus({
    required this.results,
    required this.shown,
    required this.total,
    required this.campus,
    required this.hasApiKey,
    required this.tilesFailed,
    required this.onRetry,
    required this.onFilters,
  });

  final AsyncValue<List<SearchResult>> results;
  final int shown;
  final int total;
  final UniversityCampus? campus;
  final bool hasApiKey;
  final bool tilesFailed;
  final VoidCallback onRetry;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final lines = <Widget>[
      results.when(
        loading: () => const Row(
          key: Key('map_loading'),
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('Loading listings…'),
          ],
        ),
        error: (error, stackTrace) => Row(
          key: const Key('map_error'),
          children: [
            Icon(Icons.error_outline, color: colors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Could not load listings.',
                style: TextStyle(color: colors.error),
              ),
            ),
            TextButton(
              key: const Key('map_retry_button'),
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
        data: (items) => total == 0
            ? Row(
                key: const Key('map_empty'),
                children: [
                  const Icon(Icons.search_off),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('No listings match your search.')),
                  TextButton(
                    key: const Key('map_empty_filters_button'),
                    onPressed: onFilters,
                    child: const Text('Filters'),
                  ),
                ],
              )
            : Text(
                [
                  '$shown of $total on the map',
                  if (total > shown) '${total - shown} without a location',
                ].join(' · '),
                key: const Key('map_summary'),
              ),
      ),
      if (campus != null && results.hasValue && total > 0)
        Text(
          'Distances from ${campus!.universityName}',
          key: const Key('map_campus_label'),
          style: theme.textTheme.bodySmall,
        ),
      if (!hasApiKey)
        Text(
          'Map tiles are off: run the app with '
          '--dart-define=STADIA_MAPS_API_KEY=<key>.',
          key: const Key('map_key_missing'),
          style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
        ),
      if (tilesFailed)
        Text(
          'Some map tiles could not be loaded.',
          key: const Key('map_tiles_failed'),
          style: theme.textTheme.bodySmall,
        ),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: lines,
        ),
      ),
    );
  }
}
