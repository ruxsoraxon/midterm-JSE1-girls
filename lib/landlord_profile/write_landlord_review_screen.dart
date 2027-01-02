import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/landlord_feedback_repository.dart';

class WriteLandlordReviewScreen extends ConsumerStatefulWidget {
  const WriteLandlordReviewScreen({super.key, required this.landlordId});

  final String landlordId;

  @override
  ConsumerState<WriteLandlordReviewScreen> createState() =>
      _WriteLandlordReviewScreenState();
}

class _WriteLandlordReviewScreenState
    extends ConsumerState<WriteLandlordReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _textController = TextEditingController();
  int? _rating;
  bool _submitting = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final session = ref.read(authSessionProvider);
    final rating = _rating;
    if (session == null || rating == null) return;

    setState(() => _submitting = true);
    try {
      await ref
          .read(landlordFeedbackRepositoryProvider)
          .submitReview(
            session: session,
            landlordId: widget.landlordId,
            rating: rating,
            text: _textController.text,
          );
      ref.invalidate(landlordReviewsProvider(widget.landlordId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your review has been submitted.')),
      );
      context.goNamed(
        'landlord-reviews',
        pathParameters: {'id': widget.landlordId},
      );
    } on LandlordFeedbackException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not submit the review. Check your connection and try again.',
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

    return Scaffold(
      appBar: AppBar(title: const Text('Write a review')),
      body: SafeArea(
        top: false,
        child: session == null
            ? _AccessMessage(
                message: 'Sign in as a student to write a review.',
                action: () => context.pushNamed('sign-in'),
              )
            : session.role != UserRole.student || !session.roleSelected
            ? const _AccessMessage(
                message: 'Only signed-in students can write reviews.',
              )
            : session.userId == widget.landlordId
            ? const _AccessMessage(
                message: 'You cannot review your own landlord account.',
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Your feedback does not verify a rental or completed '
                      'viewing.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    const Text('Your rating'),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        5,
                        (index) => IconButton(
                          key: Key('review_star_${index + 1}'),
                          tooltip: '${index + 1} stars',
                          onPressed: () => setState(() => _rating = index + 1),
                          icon: Icon(
                            (_rating ?? 0) > index
                                ? Icons.star
                                : Icons.star_border,
                          ),
                        ),
                      ),
                    ),
                    if (_rating == null)
                      const Text(
                        'Choose a rating from 1 to 5.',
                        key: Key('review_rating_error'),
                        style: TextStyle(color: Colors.red),
                      ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('landlord_review_text_field'),
                      controller: _textController,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Your review',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Review text is required.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('submit_landlord_review_button'),
                      onPressed: _submitting
                          ? null
                          : () {
                              if (_rating == null) setState(() {});
                              _submit();
                            },
                      child: const Text('Submit review'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _AccessMessage extends StatelessWidget {
  const _AccessMessage({required this.message, this.action});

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
              key: const Key('review_sign_in_button'),
              onPressed: action,
              child: const Text('Sign in'),
            ),
          ],
        ],
      ),
    ),
  );
}
