import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../data/listing_repository.dart';
import '../data/listing_sort.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;
import '../formatters.dart';
import '../search_results/results_view_toggle.dart';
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

  /// Owned by this map: its TileLayer disposes it when the map closes.
  late final TileProvider _tileProvider = ref.read(
    mapTileProviderFactoryProvider,
  )();
  bool _tilesFailed = false;

  /// What the camera was last pointed at, so it only moves when the campus or
  /// the listings change and not on every rebuild.
  String? _framedTarget;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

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
      if (item.listing.latitude != null && item.listing.longitude != null) item,
  ];

  /// Shows every located listing, or null when they share one point (or there
  /// are none), where there is no area to fit.
  static CameraFit? _fitListings(List<SearchResult> located) {
    final points = {
      for (final result in located)
        LatLng(result.listing.latitude!, result.listing.longitude!),
    };
    if (points.length < 2) return null;
    return CameraFit.coordinates(
      coordinates: points.toList(),
      // Room for the status card, the markers and the attribution.
      padding: const EdgeInsets.fromLTRB(56, 140, 56, 48),
      maxZoom: 15,
    );
  }

  /// Points the map at the campus, or at the listings when there is no campus,
  /// whenever those change. It runs after the frame and is driven by build, so
  /// it also works for changes made on the Filters route on top of the map.
  void _frameMap(UniversityCampus? campus, List<SearchResult> located) {
    final ids = [for (final result in located) result.listing.id]..sort();
    final target = campus != null
        ? 'campus:${campus.id}'
        : 'listings:${ids.join(',')}';
    if (target == _framedTarget) return;
    final isFirstBuild = _framedTarget == null;
    _framedTarget = target;
    // MapOptions sets the first position.
    if (isFirstBuild) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _framedTarget != target) return;
      if (campus != null) {
        _mapController.move(_campusPoint(campus), _campusZoom);
        return;
      }
      if (located.isEmpty) return;
      final fit = _fitListings(located);
      if (fit != null) {
        _mapController.fitCamera(fit);
      } else {
        _mapController.move(_startCenter(null, located), _defaultZoom);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchResultsProvider);
    final campus = ref.watch(selectedCampusProvider);
    final config = ref.watch(mapTileConfigProvider);
    final items = results.value ?? const <SearchResult>[];
    final located = _located(items);
    _frameMap(campus, located);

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
      body: Column(
        children: [
          const ResultsViewToggle(selected: ResultsView.map),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  key: const Key('results_map'),
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _startCenter(campus, located),
                    initialZoom: campus != null ? _campusZoom : _defaultZoom,
                    initialCameraFit: campus != null
                        ? null
                        : _fitListings(located),
                    minZoom: 3,
                    maxZoom: 20,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    if (config.canLoadTiles)
                      TileLayer(
                        urlTemplate: config.urlTemplate,
                        userAgentPackageName: 'real_landlords_for_students',
                        maxNativeZoom: 20,
                        retinaMode: MediaQuery.devicePixelRatioOf(context) > 1,
                        tileProvider: _tileProvider,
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
                            width: _ListingMarker.width,
                            height: _ListingMarker.height,
                            alignment: _ListingMarker.alignment,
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
                        builder: (context) => const Text(
                          mapAttributionText,
                          key: Key('map_attribution'),
                        ),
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
                    tilesOff: !config.canLoadTiles,
                    tilesFailed: _tilesFailed,
                    onRetry: () => ref.invalidate(loadListingsProvider),
                    onFilters: () => context.pushNamed('filters'),
                  ),
                ),
              ],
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

  static const double width = 104;
  static const double height = 66;
  static const double _pinSize = 36;

  /// Puts the tip of the pin on the coordinates. The pin is at the bottom of
  /// the box, but its tip is 2/24 of the icon size above the icon's lower edge.
  ///
  /// flutter_map's alignment says where the box goes relative to the point, so
  /// this is almost [Alignment.topCenter] (the whole box above the point).
  static final Alignment alignment = Marker.computePixelAlignment(
    width: width,
    height: height,
    left: width / 2,
    top: height - _pinSize * 2 / 24,
  );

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
        // Only the pin and the distance take taps. The empty part of the box
        // would otherwise cover the pin of a listing close by.
        behavior: HitTestBehavior.deferToChild,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (distance != null)
              // One line that shrinks to fit, so a long distance or a large
              // system font never overflows the marker box.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DecoratedBox(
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
                ),
              ),
            Icon(Icons.location_on, size: _pinSize, color: colors.primary),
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
    required this.tilesOff,
    required this.tilesFailed,
    required this.onRetry,
    required this.onFilters,
  });

  final AsyncValue<List<SearchResult>> results;
  final int shown;
  final int total;
  final UniversityCampus? campus;
  final bool tilesOff;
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
      if (tilesOff)
        Text(
          'Map tiles need a key: run the app with '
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
