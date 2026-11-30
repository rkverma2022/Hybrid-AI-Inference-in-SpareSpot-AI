/// On-device fairness and bias mitigation ensuring equitable part recommendations.
class DeepTaiBiasMitigator {
  /// Checks whether high-margin items are unfairly favored when equally compatible lower-cost options exist.
  static List<T> balanceRecommendations<T>({
    required List<T> candidates,
    required double Function(T item) priceSelector,
    required double Function(T item) scoreSelector,
  }) {
    if (candidates.length <= 1) return candidates;

    // Rerank so that budget-friendly OEM parts are not suppressed if match quality is comparable
    final sorted = List<T>.from(candidates);
    sorted.sort((a, b) {
      final scoreA = scoreSelector(a);
      final scoreB = scoreSelector(b);

      // If scores are within 5% of each other, prioritize utility / value rather than pushing expensive variants
      if ((scoreA - scoreB).abs() < 0.05) {
        return priceSelector(a).compareTo(priceSelector(b));
      }
      return scoreB.compareTo(scoreA);
    });

    return sorted;
  }
}
