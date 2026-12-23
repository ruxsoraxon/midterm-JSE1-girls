# `lib/map_results/`

The map view of the search results.

## Responsibility
Shows the located listings of the current search as markers on a Stadia Maps
raster map. It reads `searchResultsProvider` (the Explore query and filters,
sort and campus), so it never filters or measures distance a second time.

## Files
- `map_providers.dart`: `MapTileConfig` (the Stadia "Alidade Smooth" standard
  raster URL and the API key), `mapTileConfigProvider`,
  `mapTileProviderFactoryProvider` (a new tile loader for every map, because the
  map closes its loader when it is closed) and the attribution text.
- `map_results_screen.dart`: `MapResultsScreen` at `/explore/map`.

## Main flow
1. A marker is shown for every listing with coordinates. Tapping it opens the
   existing `listing-details` route with that listing's ID.
2. With a campus selected, the map is centred on it, a campus marker is shown,
   and each listing marker shows the approximate distance from the #32 results.
   Changing the campus moves the map and refreshes the distances. Without a
   campus the map zooms to fit all located listings.
3. Listings without coordinates get no marker; the card says how many are left
   out. An empty result shows a message instead of an empty map.
4. "Stadia Maps, OpenMapTiles, OpenStreetMap contributors" is always on screen,
   also when tiles fail to load or no key is set.

## Map key and terms
The Stadia key is client-visible configuration, not a secret. It is kept out of Git, but anyone with the built app can extract it. Pass it with --dart-define-from-file=env.json. Stadia's domain restrictions apply to web builds only, so for mobile we use a separate project key, monitor its usage and revoke it if it is misused. We use the free plan (non-commercial, monthly credit limit, no paid overage), always show attribution and do not download tiles for offline use.

## Testing
Tests override `mapTileProviderFactoryProvider` with a fake, so no real tiles are
requested.
