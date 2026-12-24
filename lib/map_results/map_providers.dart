import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Stadia Maps API key, passed with
/// `--dart-define=STADIA_MAPS_API_KEY=...` so it is not committed to GitHub.
///
/// This is client-visible configuration, not a secret: anyone can read it from
/// the running app. Follow Stadia's usage terms and quotas.
///
/// A web build opened on localhost works without a key (see [MapTileConfig]).
/// Mobile, desktop and hosted web builds need one.
const String _stadiaMapsApiKey = String.fromEnvironment('STADIA_MAPS_API_KEY');

/// The attribution text Stadia Maps requires next to its tiles. It is always
/// shown on the map, also when tiles fail to load or no key is set.
const String mapAttributionText =
    '© Stadia Maps © OpenMapTiles © OpenStreetMap contributors';

/// Where the map tiles come from: Stadia Maps "Alidade Smooth" standard raster
/// tiles on the free plan (non-commercial, no paid billing). Tiles are only
/// loaded as they are shown; nothing is downloaded for offline use.
class MapTileConfig {
  const MapTileConfig({this.apiKey = '', this.isLocalWeb = false});

  final String apiKey;

  /// Whether this is a web build opened on this computer. Stadia serves tiles
  /// without a key there, with strict rate limits.
  final bool isLocalWeb;

  bool get hasApiKey => apiKey.isNotEmpty;

  bool get canLoadTiles => hasApiKey || isLocalWeb;

  /// Stadia documents keyless access for these two hosts only. An app on a
  /// phone or an emulator is never local web, whatever [page] is.
  static bool isLocalWebPage(Uri page, {required bool isWeb}) =>
      isWeb && (page.host == 'localhost' || page.host == '127.0.0.1');

  /// `{r}` becomes `@2x` on high-density screens. A key is always used when
  /// there is one, also on localhost.
  String get urlTemplate =>
      'https://tiles.stadiamaps.com/tiles/alidade_smooth/{z}/{x}/{y}{r}.png'
      '${hasApiKey ? '?api_key=$apiKey' : ''}';
}

final mapTileConfigProvider = Provider<MapTileConfig>(
  (ref) => MapTileConfig(
    apiKey: _stadiaMapsApiKey,
    isLocalWeb: MapTileConfig.isLocalWebPage(Uri.base, isWeb: kIsWeb),
  ),
);

/// Creates the tile loader for one map. Caching to disk is switched off, so no
/// tiles are kept for offline use. Tests replace this with a fake that does no
/// network.
///
/// This is a factory because the map's [TileLayer] disposes its tile provider,
/// which closes the HTTP client. A shared one would load no tiles the second
/// time the map is opened.
final mapTileProviderFactoryProvider = Provider<TileProvider Function()>(
  (ref) =>
      () => NetworkTileProvider(
        cachingProvider: const DisabledMapCachingProvider(),
      ),
);
