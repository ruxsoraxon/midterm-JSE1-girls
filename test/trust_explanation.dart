import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/landlord_profile/trust_explanation.dart';
import 'package:real_landlords_for_students/models/landlord.dart';

void main() {
  group('explainTrust', () {
    test('3 or fewer postings is likely owner', () {
      for (final count in [0, 1, 3]) {
        expect(explainTrust(count).badge, LandlordTrustBadge.likelyOwner);
      }
    });

    test('4 to 19 postings means check carefully', () {
      for (final count in [4, 19]) {
        expect(explainTrust(count).badge, LandlordTrustBadge.checkCarefully);
      }
    });

    test('20 or more postings is likely broker', () {
      for (final count in [20, 50]) {
        expect(explainTrust(count).badge, LandlordTrustBadge.likelyBroker);
      }
    });

    test('reason names the count, singular for one posting', () {
      expect(explainTrust(1).reason, contains('1 active posting.'));
      expect(explainTrust(2).reason, contains('2 active postings.'));
    });

    test('the same input always gives the same explanation', () {
      final first = explainTrust(5);
      final second = explainTrust(5);

      expect(first.reason, second.reason);
      expect(first.advice, second.advice);
    });
  });
}
