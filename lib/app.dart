import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'landlord_profile/landlord_profile_screen.dart';
import 'app_theme.dart';
import 'welcome_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  static final GoRouter _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/landlord/:id',
        name: 'landlord-profile',
        builder: (context, state) => LandlordProfileScreen(
          landlordId: state.pathParameters['id']!,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Real Landlords for Students',
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
