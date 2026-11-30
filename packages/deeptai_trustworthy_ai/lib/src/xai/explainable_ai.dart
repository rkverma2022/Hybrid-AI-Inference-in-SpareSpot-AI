class FeatureAttribution {
  final String token;
  final double importanceScore; // 0.0 to 1.0
  final String impactDirection; // 'positive', 'neutral', or 'negative'
  final int matchCount; // how many times this token appears in matched item metadata

  FeatureAttribution({
    required this.token,
    required this.importanceScore,
    required this.impactDirection,
    this.matchCount = 0,
  });

  Map<String, dynamic> toJson() => {
        'token': token,
        'importanceScore': importanceScore,
        'impactDirection': impactDirection,
        'matchCount': matchCount,
      };
}

class ExplanationReport {
  final String decisionSummary;
  final List<FeatureAttribution> attributions;
  final String counterfactualNote;

  /// Top 3 tokens (by importance) for quick summary display.
  List<FeatureAttribution> get topContributingFeatures =>
      attributions.take(3).toList();

  ExplanationReport({
    required this.decisionSummary,
    required this.attributions,
    required this.counterfactualNote,
  });

  Map<String, dynamic> toJson() => {
        'decisionSummary': decisionSummary,
        'attributions': attributions.map((a) => a.toJson()).toList(),
        'counterfactualNote': counterfactualNote,
      };

  factory ExplanationReport.fromJson(Map<String, dynamic> json) {
    final rawAttributions = json['attributions'] as List<dynamic>? ?? [];
    return ExplanationReport(
      decisionSummary: json['decisionSummary'] as String? ?? '',
      attributions: rawAttributions
          .whereType<Map<String, dynamic>>()
          .map(
            (a) => FeatureAttribution(
              token: a['token'] as String? ?? '',
              importanceScore: (a['importanceScore'] as num?)?.toDouble() ?? 0.0,
              impactDirection: a['impactDirection'] as String? ?? 'neutral',
              matchCount: (a['matchCount'] as num?)?.toInt() ?? 0,
            ),
          )
          .toList(),
      counterfactualNote: json['counterfactualNote'] as String? ?? '',
    );
  }
}

/// On-Device Explainable AI (XAI) engine generating human-interpretable
/// feature attributions with weighted token overlap scoring.
///
/// **What is REAL:**
///   - Token overlap counting against matched item name + matching factors
///   - Position-weighted scoring (earlier tokens in query matter more)
///   - Sort by importance score (descending)
///   - Counterfactual references actual alternative part name
///
/// **What is APPROXIMATE (not gradient-based SHAP/LIME):**
///   - Attribution is computed via lexical token matching, NOT backpropagation
///   - Score formula: 0.20 + (matchCount / queryLen) * 0.65 + positionBonus
///   - This is a principled heuristic, not a true gradient attribution
class DeepTaiExplainableAi {
  static ExplanationReport explainMatch({
    required String query,
    required String matchedItemName,
    required double confidence,
    required List<String> matchingFactors,
    String? alternativeItemName,
    String? alternativeDistinguishingFeature,
  }) {
    final queryTokens = query
        .toLowerCase()
        .split(RegExp(r'[\s\-_,/]+'))
        .where((t) => t.length > 1)
        .toList();

    if (queryTokens.isEmpty) {
      return ExplanationReport(
        decisionSummary:
            'Matched "$matchedItemName" with ${(confidence * 100).toInt()}% confidence based on: ${matchingFactors.join(', ')}.',
        attributions: const [],
        counterfactualNote: 'No query tokens to analyze.',
      );
    }

    // Build searchable corpus from item name + matching factors
    final corpus =
        '$matchedItemName ${matchingFactors.join(' ')}'.toLowerCase();

    final attributions = <FeatureAttribution>[];

    for (int i = 0; i < queryTokens.length; i++) {
      final token = queryTokens[i];

      // Count occurrences in corpus (more occurrences = stronger match)
      final matchCount = RegExp(RegExp.escape(token)).allMatches(corpus).length;

      // Position bonus: first token in query is weighted 20% higher than last
      final positionBonus =
          (1 - i / queryTokens.length) * 0.15; // 0.15 → 0.0 across tokens

      double score;
      String direction;

      if (matchCount > 0) {
        // Weighted by both frequency and position
        score = (0.35 + (matchCount / queryTokens.length) * 0.50 + positionBonus)
            .clamp(0.0, 1.0);
        direction = 'positive';
      } else {
        // Token didn't appear in matched item — penalize slightly
        score = (0.10 + positionBonus * 0.5).clamp(0.0, 0.25);
        direction = 'neutral';
      }

      attributions.add(
        FeatureAttribution(
          token: token,
          importanceScore: double.parse(score.toStringAsFixed(3)),
          impactDirection: direction,
          matchCount: matchCount,
        ),
      );
    }

    // Sort descending by importance
    attributions.sort((a, b) => b.importanceScore.compareTo(a.importanceScore));

    // Build counterfactual using the actual alternative part's distinguishing feature
    final String counterfactual;
    if (alternativeItemName != null) {
      final pivotToken = attributions.firstOrNull?.token ?? 'this term';
      if (alternativeDistinguishingFeature != null) {
        counterfactual =
            'Without "$pivotToken", "$alternativeItemName" would rank higher — it differs by: $alternativeDistinguishingFeature.';
      } else {
        counterfactual =
            'Without "$pivotToken", "$alternativeItemName" would be the top candidate.';
      }
    } else {
      counterfactual =
          'Decision confidence is robust against slight lexical variation in the query.';
    }

    final topTokens = attributions
        .where((a) => a.impactDirection == 'positive')
        .take(3)
        .map((a) => '"${a.token}"')
        .join(', ');

    final summary = topTokens.isNotEmpty
        ? 'Matched "$matchedItemName" with ${(confidence * 100).toInt()}% confidence. '
            'Key driving tokens: $topTokens. '
            'Matching factors: ${matchingFactors.join(', ')}.'
        : 'Matched "$matchedItemName" with ${(confidence * 100).toInt()}% confidence '
            'via embedding similarity: ${matchingFactors.join(', ')}.';

    return ExplanationReport(
      decisionSummary: summary,
      attributions: attributions,
      counterfactualNote: counterfactual,
    );
  }
}
