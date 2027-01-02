import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'auth/auth_providers.dart';
import 'auth/shared_preferences_session_store.dart';
import 'data/supabase_listing_repository.dart';
import 'saved/saved_providers.dart';
import 'search_preferences/saved_search_providers.dart';
import 'search_preferences/saved_search_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const dataMode = String.fromEnvironment(
    'APP_DATA_MODE',
    defaultValue: 'sample',
  );
  if (dataMode != 'sample' && dataMode != 'supabase') {
    throw StateError('APP_DATA_MODE must be "sample" or "supabase".');
  }
  final supabaseConfig = dataMode == 'supabase'
      ? SupabaseConfig.fromEnvironment()
      : null;
  final preferences = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      supabaseConfigProvider.overrideWithValue(supabaseConfig),
      sessionStoreProvider.overrideWithValue(
        SharedPreferencesSessionStore(preferences),
      ),
      sharedPreferencesProvider.overrideWithValue(preferences),
      savedSearchStoreProvider.overrideWithValue(
        SharedPreferencesSavedSearchStore(preferences),
      ),
    ],
  );
  // Sign the person back in before the first screen is drawn, so Welcome never
  // flashes the signed-out buttons.
  await container.read(authSessionProvider.notifier).restore();

  runApp(UncontrolledProviderScope(container: container, child: const App()));
}
