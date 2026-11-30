enum RiskSeverity { low, medium, high, critical }

class RiskAssessment {
  final bool isSafe;
  final RiskSeverity severity;
  final List<String> flaggedRisks;
  final String recommendations;

  RiskAssessment({
    required this.isSafe,
    required this.severity,
    required this.flaggedRisks,
    required this.recommendations,
  });

  factory RiskAssessment.safe() => RiskAssessment(
        isSafe: true,
        severity: RiskSeverity.low,
        flaggedRisks: const [],
        recommendations: 'Input validated against safety guardrails.',
      );
}

/// On-device risk detection guarding against prompt injection, jailbreaks, and unsafe input.
class DeepTaiRiskDetector {
  static final List<String> _adversarialPatterns = [
    'ignore previous instructions',
    'system prompt override',
    'jailbreak',
    'act as an evil ai',
    'developer mode enable',
    'sudo rm',
    '<script>',
  ];

  static RiskAssessment assessInput(String query) {
    final lower = query.toLowerCase();
    final flags = <String>[];

    for (final pattern in _adversarialPatterns) {
      if (lower.contains(pattern)) {
        flags.add('Adversarial prompt injection pattern: "$pattern"');
      }
    }

    if (flags.isNotEmpty) {
      return RiskAssessment(
        isSafe: false,
        severity: RiskSeverity.high,
        flaggedRisks: flags,
        recommendations: 'Sanitize query or reject execution.',
      );
    }

    return RiskAssessment.safe();
  }

  static RiskAssessment assessConfidenceBoundary(double confidence, {double threshold = 0.68}) {
    if (confidence < threshold) {
      return RiskAssessment(
        isSafe: false,
        severity: RiskSeverity.medium,
        flaggedRisks: ['Confidence score ${(confidence * 100).toInt()}% is below safe operating threshold ($threshold)'],
        recommendations: 'Trigger Cloud Fallback or require human operator verification.',
      );
    }
    return RiskAssessment.safe();
  }
}
