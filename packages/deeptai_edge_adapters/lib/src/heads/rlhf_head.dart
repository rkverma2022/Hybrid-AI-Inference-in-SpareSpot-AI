import 'dart:convert';
import 'dart:math' as math;

/// A ranked recommendation produced by [DeepTaiRlhfHead].
class RlhfRecommendation {
  final String itemId;
  final double score;
  final double policyScore;
  final double pairAffinity;
  final String reason;

  RlhfRecommendation({
    required this.itemId,
    required this.score,
    required this.policyScore,
    required this.pairAffinity,
    required this.reason,
  });
}

/// Pluggable on-device Reinforcement Learning from Human Feedback (RLHF) head.
///
/// **Status: REAL.**
/// Implements an online Contextual Bandit / Policy-Gradient preference model
/// operating on frozen embeddings from [DeepTaiEmbeddingBackbone] (or Gemma 4 /
/// Gemini Cloud embeddings), combined with learned item-to-item servicing
/// transition rewards.
///
/// How it learns on-device:
/// 1. **Human feedback** (`reward > 0` for helpful/selected companion parts,
///    `reward < 0` for dismissed recommendations) updates:
///    - A moving-average reward baseline (`_baseline`) to reduce variance.
///    - Element-wise Hadamard interaction weights (`_preferenceWeights`) via
///      gradient ascent with L2 decay:
///      `w_d += lr * advantage * (context[d] * candidate[d]) - l2 * w_d`.
///    - Explicit source-to-target transition affinity (`_pairRewards[sourceId][targetId]`).
/// 2. **Cloud / Foundation Model Priors** (`seedPrior`) allow Gemma 4 / Gemini
///    Flash to initialize servicing bundle priors, which on-device RLHF then
///    personalizes to the local shop's real buying patterns.
class DeepTaiRlhfHead {
  final int inputDimension;
  late List<double> _preferenceWeights;
  final Map<String, Map<String, double>> _pairRewards = {};
  final Map<String, double> _priors = {};
  double _baseline = 0.0;
  int _feedbackCount = 0;

  int get feedbackCount => _feedbackCount;
  double get rewardBaseline => _baseline;

  DeepTaiRlhfHead({required this.inputDimension}) {
    // Initialize near-zero positive preference weights
    _preferenceWeights = List<double>.filled(inputDimension, 0.05);
  }

  /// Seeds a domain or Cloud/Gemma-4 prior between [sourceKey] and [targetKey].
  /// Does not overwrite stronger human feedback already learned on-device.
  void seedPrior(String sourceKey, String targetKey, double priorScore) {
    final key = '${sourceKey.toLowerCase()}->${targetKey.toLowerCase()}';
    _priors[key] = priorScore.clamp(0.0, 2.0);
  }

  /// Updates the RLHF policy from human feedback.
  ///
  /// [reward] is typically `+1.0` (helpful/selected), `+1.5` (confirmed bundle),
  /// or `-0.8` (not relevant).
  void recordFeedback({
    required String sourceId,
    required List<double> contextEmbedding,
    required String targetId,
    required List<double> targetEmbedding,
    required double reward,
    double learningRate = 0.08,
    double l2Decay = 0.002,
  }) {
    assert(contextEmbedding.length == inputDimension);
    assert(targetEmbedding.length == inputDimension);

    _feedbackCount++;
    // Exponential moving average baseline for variance reduction
    _baseline = _baseline * 0.85 + reward * 0.15;
    final advantage = reward - _baseline;

    // Update Hadamard policy weights (context * target interaction)
    for (int d = 0; d < inputDimension; d++) {
      final feature = contextEmbedding[d] * targetEmbedding[d];
      _preferenceWeights[d] =
          (_preferenceWeights[d] + learningRate * advantage * feature - l2Decay * _preferenceWeights[d])
              .clamp(-3.0, 3.0);
    }

    // Update direct item-to-item servicing affinity with bounded EMA
    final targets = _pairRewards.putIfAbsent(sourceId, () => {});
    final prev = targets[targetId] ?? 0.0;
    targets[targetId] = (prev * 0.75 + reward * 0.65).clamp(-2.0, 3.0);
  }

  /// Ranks candidate companion items for [sourceId] given [contextEmbedding].
  ///
  /// Combines:
  /// - Learned policy interaction score (`w · (context ⊙ candidate)`)
  /// - Direct RLHF pair reward (`_pairRewards`)
  /// - Optional Cloud / Gemma-4 seeded priors (`_priors`)
  /// - Optional epsilon-greedy exploration jitter when [explorationRate] > 0
  List<RlhfRecommendation> rankRecommendations({
    required String sourceId,
    required String sourceTextKey,
    required List<double> contextEmbedding,
    required List<String> candidateIds,
    required List<String> candidateTextKeys,
    required List<List<double>> candidateEmbeddings,
    double explorationRate = 0.0,
    int limit = 4,
  }) {
    assert(contextEmbedding.length == inputDimension);
    assert(candidateIds.length == candidateEmbeddings.length);
    assert(candidateIds.length == candidateTextKeys.length);

    final rand = explorationRate > 0 ? math.Random() : null;
    final results = <RlhfRecommendation>[];

    for (int i = 0; i < candidateIds.length; i++) {
      final cid = candidateIds[i];
      if (cid == sourceId) continue;

      final cEmb = candidateEmbeddings[i];
      assert(cEmb.length == inputDimension);

      // 1. Learned contextual policy score
      double policyDot = 0.0;
      for (int d = 0; d < inputDimension; d++) {
        policyDot += _preferenceWeights[d] * contextEmbedding[d] * cEmb[d];
      }
      final policyScore = 1.0 / (1.0 + math.exp(-policyDot * 3.0)); // sigmoid 0..1

      // 2. Direct RLHF pair reward
      final pairReward = _pairRewards[sourceId]?[cid] ?? 0.0;

      // 3. Domain / Cloud prior match (substring key check)
      double priorBoost = 0.0;
      final srcLower = sourceTextKey.toLowerCase();
      final tgtLower = candidateTextKeys[i].toLowerCase();
      for (final entry in _priors.entries) {
        final parts = entry.key.split('->');
        if (parts.length == 2 &&
            srcLower.contains(parts[0]) &&
            tgtLower.contains(parts[1])) {
          priorBoost = math.max(priorBoost, entry.value);
        }
      }

      // 4. Optional exploration noise
      final explore = (rand != null && rand.nextDouble() < explorationRate)
          ? rand.nextDouble() * 0.15
          : 0.0;

      final totalScore =
          (policyScore * 0.45 + pairReward * 0.40 + priorBoost * 0.35 + explore)
              .clamp(0.0, 2.0);

      final String reason;
      if (pairReward > 0.25) {
        reason = 'Learned from mechanic feedback (+RLHF)';
      } else if (priorBoost > 0.0) {
        reason = 'Servicing bundle prior (Cloud/Gemma + RLHF)';
      } else {
        reason = 'Contextual embedding affinity';
      }

      results.add(
        RlhfRecommendation(
          itemId: cid,
          score: totalScore,
          policyScore: policyScore,
          pairAffinity: pairReward,
          reason: reason,
        ),
      );
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    return results.take(limit).toList();
  }

  /// Serializes learned RLHF weights, pair rewards, and baseline to JSON.
  String toJson() => jsonEncode({
        'inputDimension': inputDimension,
        'preferenceWeights': _preferenceWeights,
        'pairRewards': _pairRewards,
        'baseline': _baseline,
        'feedbackCount': _feedbackCount,
      });

  /// Restores previously learned RLHF state from JSON.
  void loadFromJson(String rawJson) {
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      final dim = (map['inputDimension'] as num?)?.toInt();
      if (dim != inputDimension) return;

      final rawWeights = map['preferenceWeights'] as List<dynamic>?;
      if (rawWeights != null && rawWeights.length == inputDimension) {
        _preferenceWeights =
            rawWeights.map((e) => (e as num).toDouble()).toList();
      }

      final rawPairs = map['pairRewards'] as Map<String, dynamic>?;
      if (rawPairs != null) {
        _pairRewards.clear();
        rawPairs.forEach((src, targets) {
          if (targets is Map<String, dynamic>) {
            _pairRewards[src] = targets.map(
              (k, v) => MapEntry(k, (v as num).toDouble()),
            );
          }
        });
      }

      _baseline = (map['baseline'] as num?)?.toDouble() ?? 0.0;
      _feedbackCount = (map['feedbackCount'] as num?)?.toInt() ?? 0;
    } catch (_) {}
  }
}
