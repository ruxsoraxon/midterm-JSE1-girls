# `lib/map_results/`

The map view of the search results.

## Responsibility
Shows the located listings of the current search as markers on a Stadia Maps
raster map. It reads `searchResultsProvider` (the Explore query and filters,
sort and campus), so it never filters or measures distance a second time.

## Files
- `map_providers.dart`: `MapTileConfig` (the Stadia "Alidade Smooth" standard
  raster URL and the API key), `mapTileConfigProvider`, `mapTileProviderProvider`
  and the attribution text.
- `map_results_screen.dart`: `MapResultsScreen` at `/explore/map`.

## Main flow
1. A marker is shown for every listing with coordinates. Tapping it opens the
   existing `listing-details` route with that listing's ID.
2. With a campus selected, the map is centred on it, a campus marker is shown,
   and each listing marker shows the approximate distance from the #32 results.
   Changing the campus moves the map and refreshes the distances.
3. Listings without coordinates get no marker; the card says how many are left
   out. An empty result shows a message instead of an empty map.
4. "Stadia Maps, OpenMapTiles, OpenStreetMap contributors" is always on screen,
   also when tiles fail to load or no key is set.

## Map key and terms
Run the app with `--dart-define=STADIA_MAPS_API_KEY=<key>` so the key is not
committed. The key is client-visible configuration, not a secret: bundling it
does not hide it. Restrict it in the Stadia Maps dashboard and follow Stadia's
terms. The free plan is for development, testing and non-commercial use. Tiles
are loaded only as they are shown: tile caching is off and nothing is
downloaded for offline use.

## Testing
Tests override `mapTileProviderProvider` with a fake, so no real tiles are
requested.
