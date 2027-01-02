import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_theme.dart';
import 'auth/role_selection_screen.dart';
import 'auth/sign_in_screen.dart';
import 'auth/sign_up_screen.dart';
import 'explore/explore_screen.dart';
import 'landlord_dashboard/draft_details_screen.dart';
import 'landlord_dashboard/landlord_dashboard_screen.dart';
import 'landlord_dashboard/location_screen.dart';
import 'landlord_dashboard/my_listings_screen.dart';
import 'landlord_dashboard/rent_amenities_screen.dart';
import 'landlord_profile/active_landlord_listings_screen.dart';
import 'landlord_profile/landlord_reviews_screen.dart';
import 'landlord_profile/landlord_profile_screen.dart';
import 'landlord_profile/trust_explanation_screen.dart';
import 'landlord_profile/write_landlord_review_screen.dart';
import 'listing_details/contact_landlord_screen.dart';
import 'listing_details/listing_details_screen.dart';
import 'listing_details/report_listing_screen.dart';
import 'listing_form/create_listing_form_screen.dart';
import 'listing_form/listing_form_data.dart';
import 'listing_form/listing_preview_screen.dart';
import 'models/listing.dart';
import 'saved/compare_listings_screen.dart';
import 'saved/saved_listings_screen.dart';
import 'search_results/search_results_screen.dart';
import 'search_results/sort_results_screen.dart';
import 'viewing_requests/viewing_requests_screen.dart';
import 'welcome_screen.dart';
import 'auth/forgot_password_screen.dart';
import 'account/profile_setup_screen.dart';
import 'account/account_settings_screen.dart';
import 'map_results/map_results_screen.dart';
import 'search_filters/filters_screen.dart';
import 'search_preferences/search_preferences_screen.dart';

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
        path: '/explore/results',
        name: 'search-results',
        builder: (context, state) => const SearchResultsScreen(),
      ),
      GoRoute(
        path: '/explore/results/sort',
        name: 'sort-results',
        builder: (context, state) => const SortResultsScreen(),
      ),
      GoRoute(
        path: '/explore/map',
        name: 'map-results',
        builder: (context, state) => const MapResultsScreen(),
      ),
      GoRoute(
        path: '/explore/filters',
        name: 'filters',
        builder: (context, state) => const FiltersScreen(),
      ),
      GoRoute(
        path: '/search-preferences',
        name: 'search-preferences',
        builder: (context, state) => const SearchPreferencesScreen(),
      ),
      GoRoute(
        path: '/saved',
        name: 'saved',
        builder: (context, state) => const SavedListingsScreen(),
      ),
      GoRoute(
        path: '/saved/compare',
        name: 'compare-listings',
        builder: (context, state) => CompareListingsScreen(
          listings: state.extra is List<Listing>
              ? state.extra! as List<Listing>
              : const <Listing>[],
        ),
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
            ContactLandlordScreen(listingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/listings/:id/contact',
        name: 'contact-landlord',
        builder: (context, state) =>
            ContactLandlordScreen(listingId: state.pathParameters['id']!),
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
        path: '/landlord/:id/listings',
        name: 'landlord-active-listings',
        builder: (context, state) => ActiveLandlordListingsScreen(
          landlordId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/landlord/:id/trust',
        name: 'landlord-trust-explanation',
        builder: (context, state) =>
            TrustExplanationScreen(landlordId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/landlord/:id/reviews',
        name: 'landlord-reviews',
        builder: (context, state) =>
            LandlordReviewsScreen(landlordId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/landlord/:id/reviews/new',
        name: 'write-landlord-review',
        builder: (context, state) =>
            WriteLandlordReviewScreen(landlordId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/listings/:id/report',
        name: 'report-listing',
        builder: (context, state) =>
            ReportListingScreen(listingId: state.pathParameters['id']!),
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
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) =>
            ForgotPasswordScreen(initialEmail: state.extra as String?),
      ),
      GoRoute(
        path: '/profile-setup',
        name: 'profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: '/account',
        name: 'account-settings',
        builder: (context, state) => const AccountSettingsScreen(),
      ),
      GoRoute(
        path: '/role-selection',
        name: 'role-selection',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        name: 'landlord-dashboard',
        builder: (context, state) => const LandlordDashboardScreen(),
      ),
      GoRoute(
        path: '/dashboard/listings',
        name: 'my-listings',
        builder: (context, state) => const MyListingsScreen(),
      ),
      GoRoute(
        path: '/dashboard/new',
        name: 'draft-details',
        builder: (context, state) => const DraftDetailsScreen(),
      ),
      GoRoute(
        path: '/dashboard/new/location',
        name: 'draft-location',
        builder: (context, state) => const LocationScreen(),
      ),
      GoRoute(
        path: '/dashboard/new/rent',
        name: 'draft-rent',
        builder: (context, state) => const RentAmenitiesScreen(),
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
