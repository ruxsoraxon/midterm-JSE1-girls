import '../models/landlord.dart';

/// A plain-language explanation of a landlord's trust badge.
///
/// The text depends only on the number of active postings and the fixed
/// thresholds in [LandlordTrustBadge.fromPostingCount]. It is a rule-based
/// indicator, not an AI judgment.
class TrustExplanation {
  final LandlordTrustBadge badge;
  final int activePostingCount;
  final String reason;
  final String advice;

  const TrustExplanation({
    required this.badge,
    required this.activePostingCount,
    required this.reason,
    required this.advice,
  });
}

/// Builds the explanation for a landlord with [activePostingCount] postings.
TrustExplanation explainTrust(int activePostingCount) {
  final badge = LandlordTrustBadge.fromPostingCount(activePostingCount);
  final postings = activePostingCount == 1
      ? '1 active posting'
      : '$activePostingCount active postings';

  return switch (badge) {
    LandlordTrustBadge.likelyOwner => TrustExplanation(
        badge: badge,
        activePostingCount: activePostingCount,
        reason: 'This landlord has $postings. People who rent out their own '
            'home usually list 3 places or fewer.',
        advice: 'Ask to meet the landlord and see the lease before paying.',
      ),
    LandlordTrustBadge.checkCarefully => TrustExplanation(
        badge: badge,
        activePostingCount: activePostingCount,
        reason: 'This landlord has $postings. Between 4 and 19 postings is '
            'more than most owners list, so the account may manage rooms '
            'for others.',
        advice: 'Ask who owns the room and ask for the contract in writing.',
      ),
    LandlordTrustBadge.likelyBroker => TrustExplanation(
        badge: badge,
        activePostingCount: activePostingCount,
        reason: 'This landlord has $postings. 20 or more postings usually '
            'means a broker or agency, not an owner.',
        advice: 'Ask about broker fees before you agree to anything.',
      ),
  };
}