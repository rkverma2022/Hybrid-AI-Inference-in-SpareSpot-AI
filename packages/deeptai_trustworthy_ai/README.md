# deeptai_trustworthy_ai

On-device Responsible AI, Governance, Explainability (XAI), and Observability toolkit in pure Dart with **zero Flutter dependencies**.

Built as part of **SpareSpot AI** for the **#BuildHybridAI (Firebase Hybrid AI Hackathon)**, designed to be reusable in any Dart or Flutter application.

---

## Features & Reality Check

| Component | Status | Description |
|---|---|---|
| `DeepTaiPiiSanitizer` | Real | Regex-based redaction for phone numbers, vehicle registration plates, email addresses, and payment card numbers. |
| `DeepTaiDataGovernancePolicy` | Real | Rule engine controlling whether sanitized/unsanitized inputs are permitted for cloud transit. |
| `DeepTaiRiskDetector` | Real | Blocks known adversarial prompt-injection/jailbreak patterns and flags low-confidence predictions. |
| `DeepTaiBiasMitigator` | Real | Re-ranks candidates by lower price when confidence scores are within a 5% tie margin. |
| `DeepTaiExplainableAi` | Real (Approximate) | Weighted lexical token-overlap + position attribution and counterfactual notes. **Heuristic, not gradient-based SHAP/LIME.** |
| `DeepTaiAuditLogger` | Real | SHA-256 hash-chained, tamper-evident audit ledger with `verifyChainIntegrity()`, `exportJson()`, and `importJson()`. |
| `DeepTaiTelemetryTracer` | Real | Bounded ring-buffer (500 spans) tracking operation latency and inference source, with JSON export/import. |

---

## Installation

Add as a local path dependency in `pubspec.yaml`:

```yaml
dependencies:
  deeptai_trustworthy_ai:
    path: ../packages/deeptai_trustworthy_ai
```

---

## Quick Usage

```dart
import 'package:deeptai_trustworthy_ai/deeptai_trustworthy_ai.dart';

void main() {
  // 1. Sanitize PII before inference
  final pii = DeepTaiPiiSanitizer.sanitize('Call 9876543210 for MH12AB1234');
  print(pii.sanitizedText); // Call [REDACTED_PHONE] for [REDACTED_VEHICLE_NO]

  // 2. Check for adversarial input
  final risk = DeepTaiRiskDetector.assessInput(pii.sanitizedText);
  if (!risk.isSafe) return;

  // 3. Generate Explainable AI report
  final report = DeepTaiExplainableAi.explainMatch(
    query: 'splendor clutch wire',
    matchedItemName: 'Clutch Wire Hero Splendor',
    confidence: 0.91,
    matchingFactors: ['Exact name & bike model'],
    alternativeItemName: 'Brake Cable',
    alternativeDistinguishingFeature: 'Brake system component',
  );
  print(report.decisionSummary);
  print(report.counterfactualNote);

  // 4. Record Telemetry & Audit Log
  DeepTaiTelemetryTracer.recordSpan(
    operationName: 'searchByQuery',
    inferenceSource: 'OnDeviceNano',
    latencyMs: 28,
  );
  DeepTaiAuditLogger.logEvent(
    action: 'INFERENCE_DECISION',
    actor: 'OnDeviceNano',
    details: {'confidence': 91},
  );
  print('Audit chain intact: ${DeepTaiAuditLogger.verifyChainIntegrity()}');
}
```

---

## Running Tests

```powershell
dart test
```
