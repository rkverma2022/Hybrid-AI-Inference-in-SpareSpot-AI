import 'spare_part.dart';
import 'package:deeptai_trustworthy_ai/deeptai_trustworthy_ai.dart';

enum InferenceSource {
  onDeviceNano, // Instant, offline, zero latency (Gemini Nano / Local Cache logic)
  firebaseCloudFlash, // High precision multimodal vision & deep compatibility reasoning (Cloud Gemini Flash via Firebase AI Logic)
}

enum HybridRoutingReason {
  instantTextMatch,
  offlineFallback,
  voiceIntentParsed,
  multimodalVisionAnalysisRequired,
  deepCompatibilityReasoningRequired,
  lowOnDeviceConfidenceEscalation, // Routed to Cloud because On-Device confidence was below threshold
  forcedByPreferences,
}

class ScoredPartMatch {
  final SparePart part;
  final double confidenceScore; // 0.0 to 1.0 (e.g. 0.94 -> 94%)
  final String matchReason; // Why this part matched (e.g. "Exact OEM code & vehicle compatibility")

  ScoredPartMatch({
    required this.part,
    required this.confidenceScore,
    required this.matchReason,
  });

  int get confidencePercentage => (confidenceScore * 100).round().clamp(0, 100);
}

class HybridInferenceResult {
  final List<ScoredPartMatch> scoredMatches;
  final InferenceSource source;
  final HybridRoutingReason routingReason;
  final int latencyMs;
  final String reasoningExplanation;
  final double confidenceScore; // Overall model confidence (0.0 to 1.0)
  final double? initialOnDeviceConfidence; // Confidence of on-device model before cloud escalation
  final bool isLowConfidenceAlert; // True if offline and model is uncertain
  final String? analyzedVisualFeatures;
  final List<String> suggestedAlternatives;

  /// DeepTai XAI: human-readable explanation for the top match decision (summary string)
  final String? xaiExplanation;

  /// DeepTai XAI: counterfactual note (what would have changed the result)
  final String? xaiCounterfactual;

  /// DeepTai XAI: full structured report with per-token attributions.
  /// Stored here so the detail screen can render attribution bars without re-computing.
  final ExplanationReport? explanationReport;

  /// DeepTai Trustworthy AI: risk assessment result for this query.
  final RiskAssessment? riskAssessment;

  /// DeepTai Trustworthy AI: PII sanitization result for this query.
  final SanitizationResult? sanitizationResult;

  HybridInferenceResult({
    required this.scoredMatches,
    required this.source,
    required this.routingReason,
    required this.latencyMs,
    required this.reasoningExplanation,
    required this.confidenceScore,
    this.initialOnDeviceConfidence,
    this.isLowConfidenceAlert = false,
    this.analyzedVisualFeatures,
    this.suggestedAlternatives = const [],
    this.xaiExplanation,
    this.xaiCounterfactual,
    this.explanationReport,
    this.riskAssessment,
    this.sanitizationResult,
  });

  List<SparePart> get matchedParts => scoredMatches.map((m) => m.part).toList();
  bool get isOnDevice => source == InferenceSource.onDeviceNano;
  String get sourceLabel => isOnDevice ? '⚡ On-Device (Gemini Nano)' : '☁️ Firebase Cloud (Gemini Flash)';
  String get shortSourceLabel => isOnDevice ? 'On-Device Nano' : 'Firebase Flash';
  int get confidencePercentage => (confidenceScore * 100).round().clamp(0, 100);
}
