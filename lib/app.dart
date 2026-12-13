import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_theme.dart';
import 'explore/explore_screen.dart';
import 'landlord_profile/landlord_profile_screen.dart';
import 'listing_details/listing_details_screen.dart';
import 'listing_form/create_listing_form_screen.dart';
import 'listing_form/listing_form_data.dart';
import 'listing_form/listing_preview_screen.dart';
import 'saved/saved_listings_screen.dart';
import 'welcome_screen.dart';
import 'viewing_requests/viewing_request_form_screen.dart';
import 'viewing_requests/viewing_requests_screen.dart';
import 'auth/role_selection_screen.dart';
import 'auth/sign_in_screen.dart';
import 'auth/sign_up_screen.dart';
import 'landlord_dashboard/landlord_dashboard_screen.dart';
import 'landlord_dashboard/my_listings_screen.dart';

class App extends StatelessWidget {
  const App({super.key, this.router});

  final GoRouter? router;

  static final GoRouter _router = createAppRouter();

  @visibleForTesting
  static GoRouter createAppRouter({String initialLocation = '/'}) => GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/explore',
        name: 'explore',
        builder: (context, state) => const ExploreScreen(),
      ),
      GoRoute(
        path: '/saved',
        name: 'saved',
        builder: (context, state) => const SavedListingsScreen(),
      ),
      GoRoute(
        path: '/listings/new',
        name: 'create-listing',
        builder: (context, state) => CreateListingFormScreen(
          onSubmitted: (data) =>
              context.pushNamed('listing-preview', extra: data),
        ),
      ),
      GoRoute(
        path: '/listings/new/preview',
        name: 'listing-preview',
        builder: (context, state) => ListingPreviewScreen(
          data: state.extra is ListingFormData
              ? state.extra! as ListingFormData
              : null,
        ),
      ),
      GoRoute(
        path: '/listings/:id/viewing-request',
        name: 'viewing-request-form',
        builder: (context, state) =>
            ViewingRequestFormScreen(listingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/viewing-requests',
        name: 'viewing-requests',
        builder: (context, state) => const ViewingRequestsScreen(),
      ),
      GoRoute(
        path: '/listings/:id',
        name: 'listing-details',
        builder: (context, state) =>
            ListingDetailsScreen(listingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/landlord/:id',
        name: 'landlord-profile',
        builder: (context, state) =>
            LandlordProfileScreen(landlordId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/sign-in',
        name: 'sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        name: 'sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/role-selection',
        name: 'role-selection',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/landlord/dashboard',
        name: 'landlord-dashboard',
        builder: (context, state) => const LandlordDashboardScreen(),
      ),
      GoRoute(
        path: '/landlord/listings',
        name: 'my-listings',
        builder: (context, state) => const MyListingsScreen(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Real Landlords for Students',
      theme: AppTheme.light,
      routerConfig: router ?? _router,
    );
  }
}
