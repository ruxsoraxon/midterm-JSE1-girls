import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/supabase_listing_repository.dart';

void main() {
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
  runApp(
    ProviderScope(
      overrides: [supabaseConfigProvider.overrideWithValue(supabaseConfig)],
      child: const App(),
    ),
  );
}
