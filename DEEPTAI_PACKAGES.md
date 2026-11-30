# DeepTai Packages — Deep Dive

> Reference for contributors, hackathon judges, and anyone evaluating the AI layer.
> This document answers: **"Is it real or simulated?"** for every component.

---

## Overview

SpareSpot AI ships with two reusable pure-Dart packages.
They have **zero Flutter dependency** — they can be used in any Dart or Flutter project.

```
packages/
├── deeptai_edge_adapters/      ← On-device ML heads + embedding backbone
└── deeptai_trustworthy_ai/    ← Governance, XAI, safety, observability
```

Both packages are local path dependencies (no pub.dev publishing required for hackathon).

---

## Package 1: `deeptai_edge_adapters`

> **Purpose:** Lightweight, pure-Dart ML inference heads that run entirely on-device.
> No native libraries, no ONNX runtime, no TFLite — just Dart math.

### Installation (local path)
```yaml
# pubspec.yaml
dependencies:
  deeptai_edge_adapters:
    path: ../packages/deeptai_edge_adapters
```

### Import
```dart
import 'package:deeptai_edge_adapters/deeptai_edge_adapters.dart';
```

---

### `TensorMath` ✅ REAL

Pure Dart linear algebra utilities. All implementations are genuine.

```dart
TensorMath.dot(a, b)                        // dot product of two vectors
TensorMath.magnitude(v)                     // L2 norm
TensorMath.normalize(v)                     // unit vector
TensorMath.cosineSimilarity(a, b)           // range: -1.0 to 1.0
TensorMath.euclideanDistance(a, b)          // L2 distance
TensorMath.softmax(logits)                  // sum-to-1 probability distribution
TensorMath.matrixVectorMul(matrix, vector)  // Ax = b
```

**Used by:** All heads internally for weight × input multiplications.

---

### `DeepTaiSimulatedGemmaBackbone` ⚠️ SIMULATED

> **Honest label:** This is a **hash-based text encoder**, NOT real Gemma weights.

```dart
final backbone = DeepTaiSimulatedGemmaBackbone();
final vector = backbone.embed("clutch wire Splendor");
// Returns: List<double> of length 64, L2-normalized to unit sphere
```

**How it works:**
1. UTF-8 encode the input string
2. Accumulate byte values into 32 buckets (position-modded)
3. Build 32 character-trigram hash slots
4. Concatenate → 64-dim vector → L2 normalize

**What this means for users:**
- ✅ Semantically similar *keywords* (same words, different order) → similar vectors
- ❌ Semantic synonyms ("shocker" vs "fork") → very different vectors (no semantic understanding)
- ✅ Exact or near-exact matches → very high cosine similarity

**Production replacement:** Android 14+ `AICore` / `MediaPipe GenAI` / `LiteRT` with actual Gemma weights.

---

### `DeepTaiClassifierHead` ✅ REAL

4-class intent classifier trained with mini-batch SGD + L2 regularization.

```dart
final head = DeepTaiClassifierHead(inputDim: 64, numClasses: 4);

// Train
head.fit(embeddings, labels, epochs: 80, learningRate: 0.01);

// Predict
final pred = head.predict(queryEmbedding);
// pred.predictedClass  → 'search_part' | 'search_intent' | 'general_query' | 'off_topic'
// pred.confidence      → 0.0 – 1.0
// pred.classProbabilities → Map<String, double>
```

**Training data:** 24 bilingual (Hinglish + English) seed phrases loaded at startup,
extended by any phrases taught via `teachIntent()` in `HybridAIService`.

**What is real:** SGD weight updates, softmax output, L2 penalty, convergence.

---

### `DeepTaiRegressorHead` ✅ REAL

Ridge regression for price estimation.

```dart
final reg = DeepTaiRegressorHead(inputDim: 64);

// Train on inventory (part embedding → actual price)
reg.fit(partEmbeddings, priceTargets, lambda: 0.01);

// Estimate
final estimatedPrice = reg.predict(queryEmbedding); // Returns double (₹)
```

**Used in:** `HybridAIService.estimatePartPrice()`, shown in DeepTai Studio.

---

### `DeepTaiClusterHead` ✅ REAL

K-Means clustering with farthest-first centroid initialization.

```dart
final cluster = DeepTaiClusterHead(k: 4);

// Train on inventory embeddings
cluster.fit(partEmbeddings, maxIterations: 100);

// Assign
final clusterIndex = cluster.predict(queryEmbedding); // Returns int 0..3
```

**Used in:** `HybridAIService.assignPartCluster()`, DeepTai Studio cluster test.
Potential future feature: group visually/semantically similar parts for shelf reorganization.

---

### `DeepTaiDefaultHead`

Formats prompts for Gemma/Gemini text generation tasks.

```dart
final prompt = DeepTaiDefaultHead.formatPrompt(
  systemInstruction: "You are a bike parts expert...",
  userInput: "Find clutch wire for Splendor",
);
```

---

## Package 2: `deeptai_trustworthy_ai`

> **Purpose:** Responsible AI layer — safety, fairness, transparency, and observability.
> Runs entirely on-device. No external API calls.

### Installation
```yaml
dependencies:
  deeptai_trustworthy_ai:
    path: ../packages/deeptai_trustworthy_ai
```

### Import
```dart
import 'package:deeptai_trustworthy_ai/deeptai_trustworthy_ai.dart';
```

---

### `DeepTaiPiiSanitizer` ✅ REAL

Genuinely redacts sensitive identifiers from text before it enters any model.

```dart
final result = DeepTaiPiiSanitizer.sanitize("My plate is MH12AB1234, call 9876543210");
// result.sanitizedText    → "My plate is [REDACTED_VEHICLE_NO], call [REDACTED_PHONE]"
// result.containsPii      → true
// result.redactedPiiTypes → ['VehiclePlate', 'PhoneNumber']
```

**Patterns covered:**
| Type | Example |
|---|---|
| Indian mobile number | `9876543210`, `+91-98765-43210` |
| Vehicle registration plate | `MH12AB1234`, `DL 01 CA 0001` |
| Email address | `user@example.com` |
| Payment card | `4111 1111 1111 1111` |

---

### `DeepTaiRiskDetector` ✅ REAL

Blocks adversarial prompt injection and jailbreak patterns.

```dart
// Before inference
final risk = DeepTaiRiskDetector.assessInput(query);
if (!risk.isSafe) { /* block query */ }

// After inference
final boundaryRisk = DeepTaiRiskDetector.assessConfidenceBoundary(0.45);
// boundaryRisk.isSafe → false (below 0.68 threshold)
```

**Adversarial patterns blocked:**
- `"ignore previous instructions"`, `"system prompt override"`
- `"jailbreak"`, `"act as an evil ai"`, `"developer mode enable"`
- `"sudo rm"`, `"<script>"` (HTML injection)

**`RiskAssessment` fields:**
```dart
bool isSafe
RiskSeverity severity  // low | medium | high | critical
List<String> flaggedRisks
String recommendations
```

---

### `DeepTaiBiasMitigator` ✅ REAL

Prevents expensive parts from unfairly dominating search results when confidence scores are nearly identical.

```dart
final reranked = DeepTaiBiasMitigator.mitigate(scoredMatches);
// If two parts score within 5% of each other → lower-priced part ranks higher
```

**Algorithm:**
1. Sort by confidence (descending)
2. For each adjacent pair where `|score_i - score_{i+1}| < 0.05`:
   - Swap if `price_i > price_{i+1}` (surface the cheaper option first)
3. Return reranked list

---

### `DeepTaiExplainableAi` ✅ REAL (Approximate — not SHAP/LIME)

Generates human-interpretable token attribution for every search decision.

```dart
final report = DeepTaiExplainableAi.explainMatch(
  query: "clutch wire splendor",
  matchedItemName: "Clutch Wire Hero Splendor",
  confidence: 0.87,
  matchingFactors: ["Exact name match + bike model token"],
  alternativeItemName: "Brake Cable",
  alternativeDistinguishingFeature: "Brake system component, different mechanism",
);

report.decisionSummary       // → "Matched 'Clutch Wire Hero Splendor' with 87% confidence. Key driving tokens: 'clutch', 'wire', 'splendor'..."
report.attributions          // → [FeatureAttribution(token:'clutch', score:0.85, direction:'positive', matchCount:1), ...]
report.counterfactualNote    // → "Without 'clutch', 'Brake Cable' would rank higher — it differs by: Brake system component..."
report.topContributingFeatures  // → top 3 attributions by importance score
```

**Scoring formula (per token):**
```
if token in matchedItemName or matchingFactors:
    score = 0.35 + (matchCount / queryLen) × 0.50 + positionBonus
    positionBonus = (1 - tokenIndex / queryLen) × 0.15
    direction = 'positive'
else:
    score = 0.10 + positionBonus × 0.5   (max ~0.25)
    direction = 'neutral'
```

> **Honest limitation:** This is weighted lexical matching — not backpropagation, SHAP, or LIME.
> Attribution scores reflect *how much each token appears in the matched item's metadata*,
> not the gradient of the neural network's decision function. It is principled and useful,
> but should not be compared directly to model-internal SHAP values.

---

### `DeepTaiAuditLogger` ✅ REAL

SHA-256 hash-chained tamper-evident on-device audit ledger.

```dart
// Log an event (called automatically by HybridAIService)
DeepTaiAuditLogger.logEvent(
  action: 'HYBRID_INFERENCE_DECISION',
  actor: '⚡ On-Device (Gemini Nano)',
  details: {'confidence': 87, 'latencyMs': 32, 'matchedCount': 3},
);

// Verify integrity
final intact = DeepTaiAuditLogger.verifyChainIntegrity(); // → true

// Export / import (for persistence)
final json = DeepTaiAuditLogger.exportJson();
DeepTaiAuditLogger.importJson(json);

// Read
DeepTaiAuditLogger.ledger  // → List<AuditLogEntry> (unmodifiable)
```

**Chain construction per entry:**
```
payloadHash  = SHA-256(jsonEncode(details))
blockContent = "${index}|${action}|${actor}|${payloadHash}|${previousHash}|${timestamp}"
currentHash  = SHA-256(blockContent)
```

Each entry's `currentHash` becomes the next entry's `previousHash`.
`verifyChainIntegrity()` replays the full chain and returns `false` if any link is broken.

---

### `DeepTaiTelemetryTracer` ✅ REAL

Ring-buffer latency tracer — records every inference operation.

```dart
DeepTaiTelemetryTracer.recordSpan(
  operationName: 'searchByQuery',
  inferenceSource: 'OnDeviceNano',
  latencyMs: 32,
  metadata: {'query': 'clutch wire', 'confidence': 87, 'piiRedacted': false},
);

// Analytics
DeepTaiTelemetryTracer.averageLatencyMs  // → double
DeepTaiTelemetryTracer.traces            // → List<TelemetryTraceSpan> (last 500)

// Persist
final json = DeepTaiTelemetryTracer.exportJson();
DeepTaiTelemetryTracer.importJson(json);
```

**Ring buffer:** Capped at 500 entries. Oldest evicted when full. Persisted to `SharedPreferences` on every search.

---

## Real vs Simulated — Summary Table

| Component | Package | Status | Why |
|---|---|---|---|
| `TensorMath` | edge_adapters | ✅ **Real** | Pure Dart linear algebra |
| `DeepTaiClassifierHead` | edge_adapters | ✅ **Real** | True SGD training + softmax |
| `DeepTaiRegressorHead` | edge_adapters | ✅ **Real** | True ridge regression |
| `DeepTaiClusterHead` | edge_adapters | ✅ **Real** | True K-Means |
| `DeepTaiSimulatedGemmaBackbone` | edge_adapters | ⚠️ **Simulated** | Hash-based, not real Gemma weights |
| `DeepTaiPiiSanitizer` | trustworthy_ai | ✅ **Real** | True regex redaction |
| `DeepTaiRiskDetector` | trustworthy_ai | ✅ **Real** | True pattern matching |
| `DeepTaiBiasMitigator` | trustworthy_ai | ✅ **Real** | True reranking logic |
| `DeepTaiExplainableAi` | trustworthy_ai | ✅ **Real** (approximate) | Weighted lexical attribution — not SHAP/LIME |
| `DeepTaiAuditLogger` | trustworthy_ai | ✅ **Real** | True SHA-256 chaining |
| `DeepTaiTelemetryTracer` | trustworthy_ai | ✅ **Real** | True ring-buffer |

---

## Running Tests

```powershell
# deeptai_edge_adapters — 5 tests
cd "B:\Hybrid Inference\packages\deeptai_edge_adapters"
dart test
# Expected: 5/5 passed

# deeptai_trustworthy_ai — 6 tests
cd "B:\Hybrid Inference\packages\deeptai_trustworthy_ai"
dart test
# Expected: 6/6 passed
```

---

## Extending the Packages

### Add a new training phrase to the classifier
```dart
// In your app:
await HybridAIService.instance.teachIntent(
  phrase: "sprocket chain kit",
  intent: "search_part",
);
// Persisted to SharedPreferences + classifier immediately updated
```

### Add a visual sample for image search
```dart
await HybridAIService.instance.saveVisualSample(
  imageBytes: imageBytes,
  label: "Chain Sprocket Kit",
);
// Saved fingerprint used by _matchAgainstVisualSamples()
```

### Use audit log in your own screen
```dart
final entries = DeepTaiAuditLogger.ledger;
final intact  = DeepTaiAuditLogger.verifyChainIntegrity();
```
