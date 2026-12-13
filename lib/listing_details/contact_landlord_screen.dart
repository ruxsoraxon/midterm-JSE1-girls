import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_providers.dart';
import '../data/contact_repository.dart';
import '../data/listing_repository.dart';
import '../models/listing.dart';
import '../viewing_requests/viewing_request_providers.dart';
import '../viewing_requests/viewing_request_validators.dart';

/// Injectable dialer callback so widget tests can assert `tel:` actions cleanly.
final phoneDialerProvider = Provider<Future<bool> Function(Uri)>((ref) {
  return (Uri telUri) async {
    await SystemChannels.platform.invokeMethod<void>(
      'Clipboard.setData',
      <String, dynamic>{'text': telUri.path},
    );
    return true;
  };
});

final _landlordContactProvider =
    FutureProvider.family<LandlordContactInfo, Listing>((ref, listing) async {
      final session = ref.watch(authSessionProvider);
      return ref
          .watch(contactRepositoryProvider)
          .getLandlordContact(listing: listing, session: session);
    });

class ContactLandlordScreen extends ConsumerStatefulWidget {
  const ContactLandlordScreen({super.key, required this.listingId});

  final String listingId;

  @override
  ConsumerState<ContactLandlordScreen> createState() =>
      _ContactLandlordScreenState();
}

class _ContactLandlordScreenState extends ConsumerState<ContactLandlordScreen> {
  final _profilePhoneFormKey = GlobalKey<FormState>();
  final _profilePhoneController = TextEditingController();
  final _viewingFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _timeController = TextEditingController();

  bool _savingPhone = false;
  bool _submittingRequest = false;

  @override
  void dispose() {
    _profilePhoneController.dispose();
    _nameController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _callLandlord(String phone) async {
    final sanitized = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: sanitized);
    final launched = await ref.read(phoneDialerProvider)(uri);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          launched
              ? 'Ready to call $phone'
              : 'Could not open dialer for $phone',
        ),
      ),
    );
  }

  Future<void> _saveProfilePhone() async {
    final form = _profilePhoneFormKey.currentState;
    if (form == null || !form.validate()) return;
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    setState(() => _savingPhone = true);
    try {
      await ref
          .read(contactRepositoryProvider)
          .saveStudentProfilePhone(
            session: session,
            phone: _profilePhoneController.text,
          );
      ref.invalidate(studentProfilePhoneProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number saved to your profile.')),
      );
    } finally {
      if (mounted) setState(() => _savingPhone = false);
    }
  }

  Future<void> _submitViewingRequest(
    Listing listing,
    String profilePhone,
  ) async {
    final form = _viewingFormKey.currentState;
    if (form == null || !form.validate()) return;
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    setState(() => _submittingRequest = true);
    try {
      await ref
          .read(contactRepositoryProvider)
          .submitViewingRequest(
            session: session,
            listingId: listing.id,
            preferredTime: _timeController.text,
          );
      ref
          .read(viewingRequestsProvider.notifier)
          .add(
            listingId: listing.id,
            landlordId: listing.landlordId,
            studentName: _nameController.text,
            phone: profilePhone,
            preferredTime: _timeController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Viewing request sent for "${listing.title}".')),
      );
      context.pushReplacementNamed('viewing-requests');
    } on ContactAccessException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _submittingRequest = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final listingState = ref.watch(loadListingByIdProvider(widget.listingId));

    return Scaffold(
      appBar: AppBar(title: const Text('Contact landlord')),
      body: SafeArea(
        top: false,
        child: listingState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load listing contact details.'),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(loadListingByIdProvider(widget.listingId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (listing) {
            if (listing == null) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'This listing could not be found.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return _buildBody(context, listing);
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, Listing listing) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final session = ref.watch(authSessionProvider);

    if (session == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 48,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'Sign in to view landlord contact details and request a viewing.',
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('contact_sign_in_button'),
                onPressed: () => context.pushNamed('sign-in'),
                child: const Text('Sign in'),
              ),
            ],
          ),
        ),
      );
    }

    final contactAsync = ref.watch(_landlordContactProvider(listing));
    final profilePhoneAsync = ref.watch(studentProfilePhoneProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(listing.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            '${listing.district} · ${listing.address}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: contactAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Text(
                  error is ContactAccessException
                      ? error.message
                      : 'Landlord phone number is currently unavailable.',
                  key: const Key('contact_phone_unavailable'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
                data: (contact) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contact.landlordName,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      contact.phone,
                      key: const Key('landlord_phone_text'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Landlord-provided phone (unverified)',
                      key: const Key('landlord_phone_unverified_notice'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const Key('call_landlord_button'),
                      onPressed: () => _callLandlord(contact.phone),
                      icon: const Icon(Icons.call_outlined),
                      label: const Text('Call landlord'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Request a viewing', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          profilePhoneAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => const Text('Could not load your profile phone.'),
            data: (profilePhone) {
              if (profilePhone == null || profilePhone.isEmpty) {
                return Card(
                  key: const Key('missing_profile_phone_prompt'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _profilePhoneFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Add your phone number to your profile before sending a viewing request.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('profile_phone_input'),
                            controller: _profilePhoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Your profile phone number',
                              hintText: 'e.g. +998 90 123 45 67',
                            ),
                            validator: ViewingRequestValidators.validatePhone,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            key: const Key('save_profile_phone_button'),
                            onPressed: _savingPhone ? null : _saveProfilePhone,
                            child: const Text('Save phone to profile'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Form(
                key: _viewingFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Your profile phone: $profilePhone',
                      key: const Key('reused_profile_phone_text'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('contact_viewing_name_field'),
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Your name'),
                      validator: ViewingRequestValidators.validateName,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('contact_viewing_time_field'),
                      controller: _timeController,
                      decoration: const InputDecoration(
                        labelText: 'Preferred time',
                        hintText: 'e.g. Saturday after 3 pm',
                      ),
                      validator: ViewingRequestValidators.validatePreferredTime,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('contact_submit_viewing_button'),
                      onPressed: _submittingRequest
                          ? null
                          : () => _submitViewingRequest(listing, profilePhone),
                      child: const Text('Send viewing request'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
