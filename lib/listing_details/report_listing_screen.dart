import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/landlord_feedback_repository.dart';

class ReportListingScreen extends ConsumerStatefulWidget {
  const ReportListingScreen({super.key, required this.listingId});

  final String listingId;

  @override
  ConsumerState<ReportListingScreen> createState() =>
      _ReportListingScreenState();
}

class _ReportListingScreenState extends ConsumerState<ReportListingScreen> {
  static const _reasons = [
    'Suspicious or misleading information',
    'Listing appears unavailable',
    'Unsafe or inappropriate content',
    'Possible scam',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _detailsController = TextEditingController();
  String? _reason;
  bool _submitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final session = ref.read(authSessionProvider);
    final reason = _reason;
    if (session == null || reason == null) return;

    setState(() => _submitting = true);
    try {
      final existing = await ref
          .read(landlordFeedbackRepositoryProvider)
          .getMyReports(session: session);
      if (existing.any((report) => report.listingId == widget.listingId)) {
        throw const LandlordFeedbackException(
          'You have already reported this listing.',
        );
      }
      await ref
          .read(landlordFeedbackRepositoryProvider)
          .submitReport(
            session: session,
            listingId: widget.listingId,
            reason: reason,
            details: _detailsController.text,
          );
      ref.invalidate(myListingReportsProvider);
      if (mounted) setState(() => _submitted = true);
    } on LandlordFeedbackException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not submit the report. Check your connection and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    final myReports = ref.watch(myListingReportsProvider);
    ListingReport? existingReport;
    if (myReports is AsyncData<List<ListingReport>>) {
      for (final report in myReports.value) {
        if (report.listingId == widget.listingId) {
          existingReport = report;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Report listing')),
      body: SafeArea(
        top: false,
        child: session == null
            ? _ReportAccessMessage(
                message: 'Sign in as a student to report this listing.',
                action: () => context.pushNamed('sign-in'),
              )
            : session.role != UserRole.student || !session.roleSelected
            ? const _ReportAccessMessage(
                message: 'Only signed-in students can report listings.',
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Reports are private. Only you can see your reports and '
                    'their moderation status.',
                    key: Key('report_private_notice'),
                  ),
                  if (_submitted) ...[
                    const SizedBox(height: 12),
                    const Card(
                      key: Key('report_confirmation'),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Report submitted. Current status: Pending.',
                        ),
                      ),
                    ),
                  ],
                  if (existingReport != null) ...[
                    const SizedBox(height: 12),
                    Card(
                      key: const Key('existing_report_notice'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'You already reported this listing. '
                          'Current status: ${existingReport.status}.',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<String>(
                          key: const Key('report_reason_field'),
                          initialValue: _reason,
                          decoration: const InputDecoration(
                            labelText: 'Reason',
                          ),
                          items: _reasons
                              .map(
                                (reason) => DropdownMenuItem(
                                  value: reason,
                                  child: Text(reason),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (value) => setState(() => _reason = value),
                          validator: (value) =>
                              value == null ? 'Choose a reason.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('report_details_field'),
                          controller: _detailsController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Additional details (optional)',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const Key('submit_listing_report_button'),
                          onPressed: _submitting || existingReport != null
                              ? null
                              : _submit,
                          child: Text(
                            existingReport == null
                                ? 'Submit private report'
                                : 'Already reported',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'My reports',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  _MyReports(reports: myReports),
                ],
              ),
      ),
    );
  }
}

class _MyReports extends StatelessWidget {
  const _MyReports({required this.reports});

  final AsyncValue<List<ListingReport>> reports;

  @override
  Widget build(BuildContext context) => reports.when(
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (error, stackTrace) => const Text('Could not load your reports.'),
    data: (items) => items.isEmpty
        ? const Text('You have not submitted any reports.')
        : Column(
            children: [
              for (final report in items)
                Card(
                  key: Key('my_report_${report.id}'),
                  child: ListTile(
                    title: Text(report.reason),
                    subtitle: Text('Status: ${report.status}'),
                  ),
                ),
            ],
          ),
  );
}

class _ReportAccessMessage extends StatelessWidget {
  const _ReportAccessMessage({required this.message, this.action});

  final String message;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('report_sign_in_button'),
              onPressed: action,
              child: const Text('Sign in'),
            ),
          ],
        ],
      ),
    ),
  );
}
