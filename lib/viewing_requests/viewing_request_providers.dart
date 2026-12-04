import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'viewing_request.dart';

class ViewingRequestsNotifier extends Notifier<List<ViewingRequest>> {
  @override
  List<ViewingRequest> build() => const [];

  ViewingRequest add({
    required String listingId,
    required String landlordId,
    required String studentName,
    required String phone,
    required String preferredTime,
  }) {
    final request = ViewingRequest(
      id: 'request-${state.length + 1}',
      listingId: listingId,
      landlordId: landlordId,
      studentName: studentName.trim(),
      phone: phone.trim(),
      preferredTime: preferredTime.trim(),
      createdAt: DateTime.now(),
    );
    state = [request, ...state];
    return request;
  }
}

final viewingRequestsProvider =
    NotifierProvider<ViewingRequestsNotifier, List<ViewingRequest>>(
      ViewingRequestsNotifier.new,
    );
