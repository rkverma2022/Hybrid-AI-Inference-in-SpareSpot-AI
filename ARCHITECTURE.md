# SpareSpot AI — Architecture & Data Flow

> This document is for **hackathon judges**, **team members**, and **future contributors**.
> It covers the system design, data flow diagrams, and component responsibilities.

---

## 1. High-Level System Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Flutter Android UI                    │
│  Home · SearchResults · PartDetail · DeepTai Studio      │
│  RackManager · QRScanner · Settings · TrustDetail        │
└───────────────┬────────────────────────┬────────────────┘
                │                        │
                ▼                        ▼
   ┌────────────────────┐    ┌────────────────────────┐
   │  InventoryService  │    │    HybridAIService      │
   │  (SharedPrefs)     │    │    (Orchestrator)       │
   │  25 parts, 4 racks │    │    ChangeNotifier       │
   └────────────────────┘    └──────────┬─────────────┘
                                        │
              ┌─────────────────────────┼──────────────────────┐
              ▼                         ▼                      ▼
   ┌─────────────────────┐  ┌─────────────────────┐  ┌─────────────────┐
   │  deeptai_edge_      │  │  deeptai_trustworthy │  │  Gemini 1.5     │
   │  adapters           │  │  _ai                 │  │  Flash REST API │
   │                     │  │                      │  │  (Optional)     │
   │  • Backbone (64-dim)│  │  • PiiSanitizer      │  │                 │
   │  • ClassifierHead   │  │  • RiskDetector      │  │  • Text reason  │
   │  • RegressorHead    │  │  • BiasMitigator     │  │  • Vision ID    │
   │  • ClusterHead      │  │  • ExplainableAi     │  │                 │
   │  • TensorMath       │  │  • AuditLogger       │  │                 │
   └─────────────────────┘  │  • TelemetryTracer   │  └─────────────────┘
                             └─────────────────────┘
```

---

## 2. Data Flow Diagrams (DFD)

### A. Text / Voice Search — Full Path

```
User Input (Text or Speech)
        │
        ▼
[1] DeepTaiPiiSanitizer.sanitize()
    → Strips phone numbers, vehicle plates, emails, card numbers
    → Returns SanitizationResult {sanitizedText, containsPii}
        │
        ▼
[2] DeepTaiRiskDetector.assessInput()
    → Checks for adversarial patterns (jailbreak, prompt injection)
    → If NOT safe → returns blocked HybridInferenceResult immediately
        │ (safe)
        ▼
[3] _shouldRouteQueryToCloud()
    → Runs DeepTaiClassifierHead.predict() on the query
    → Intent: 'search_part' | 'search_intent' | 'general_query' | 'off_topic'
    → complex intents or cloud mode → route to Cloud
        │
    ┌───┴───────────────────────┐
    │ On-Device Path            │ Cloud Path
    ▼                           ▼
[4a] _executeOnDeviceSearch()  [4b] _executeCloudTextReasoning()
    → Token matching (SKU,         → Calls Gemini 1.5 Flash REST
      name, bike model, tags)        (if API key set)
    → Embedding cosine similarity  → Falls back to local DeepTai
      over _inventoryEmbeddings      embeddings if no key
    → DeepTaiBiasMitigator.mitigate()
        │                           │
        └─────────┬─────────────────┘
                  │
                  ▼
[5] Confidence < 68% threshold?
    ├─ Online → _executeCloudEscalation() → Cloud boost
    └─ Offline/OnDevice → isLowConfidenceAlert = true
                  │
                  ▼
[6] DeepTaiExplainableAi.explainMatch()
    → Per-token importance scoring
    → Counterfactual note referencing alternative part
    → Returns ExplanationReport {attributions, decisionSummary, counterfactualNote}
                  │
                  ▼
[7] HybridInferenceResult assembled
    → Includes: scoredMatches, source, latencyMs, xaiExplanation,
                explanationReport, riskAssessment, sanitizationResult
                  │
                  ▼
[8] DeepTaiTelemetryTracer.recordSpan()     → Ring buffer (500 max)
    DeepTaiAuditLogger.logEvent()           → SHA-256 chained ledger
                  │
                  ▼
[9] SearchResultsScreen renders result
    → XAI card (tappable → DeepTaiTrustDetailScreen)
    → Confidence bars per part
    → Rack location: RACK-A → Shelf 2 → BOX-A05
```

---

### B. Image / Photo Search

```
User taps camera icon (HomeScreen)
        │
        ▼
Image picked (gallery or camera)
        │
        ├─── API key set + Online ──► Gemini 1.5 Flash
        │                            Base64 image + catalog prompt
        │                            → Returns structured part name + reasoning
        │
        └─── No key / Offline ──────► _matchAgainstVisualSamples()
                                      • Computes 16-bin byte histogram fingerprint
                                      • Compares against saved PartVisualSample fingerprints
                                      • If no saved samples → falls back to generic
                                        visual geometry text embedding
                                      → isLowConfidenceAlert = true (confidence 0.30–0.65)
```

---

### C. On-Device Training (DeepTai Studio)

```
User opens DeepTai Studio
        │
        ├── TEACH (Quick Teach panel)
        │   User enters phrase + selects intent label
        │   → backbone.embed(phrase) → 64-dim vector
        │   → classifierHead.fit([[vector]], [label]) → 80 SGD epochs
        │   → Persisted to SharedPreferences ('deeptai_custom_intents')
        │   → predictIntent() immediately reflects new training sample
        │
        ├── RE-INDEX
        │   → rebuildEmbeddings() re-embeds all InventoryService.parts
        │   → Also auto-triggered whenever InventoryService mutates
        │
        ├── REGRESSOR TEST
        │   User enters part name → estimatePartPrice() → Ridge regression
        │
        ├── CLUSTER TEST
        │   → assignPartCluster() → K-Means (k=4) assignment
        │
        └── VISUAL DATASET
            → Snap / pick image → labelImageWithCloud() (Gemini Flash)
            → Saves PartVisualSample {signature, label, embedding}
            → Used by _matchAgainstVisualSamples() during image search
```

---

## 3. Component Responsibilities

### `HybridAIService` (lib/services/hybrid_ai_service.dart)

The master orchestrator — 1,400+ lines. Key responsibilities:

| Method | Responsibility |
|---|---|
| `searchByQuery()` | Full text/voice search pipeline (PII → Risk → Route → XAI → Telemetry) |
| `searchByImage()` | Photo search — Cloud vision or histogram fingerprint fallback |
| `_executeOnDeviceSearch()` | Token match + cosine similarity + bias mitigation |
| `_executeCloudTextReasoning()` | Gemini REST API call for text; local fallback |
| `_executeCloudEscalation()` | Cloud call triggered by low confidence |
| `_buildInventoryEmbeddings()` | Builds 64-dim embedding cache; trains Regressor + Cluster |
| `_trainIntentClassifier()` | SGD trains classifier on seed phrases + persisted custom phrases |
| `teachIntent()` | Adds user-taught phrase → persists → re-trains classifier |
| `rebuildEmbeddings()` | Public re-index trigger; also fires on InventoryService mutations |
| `estimatePartPrice()` | RegressorHead ridge regression price estimate |
| `assignPartCluster()` | ClusterHead K-Means cluster assignment |
| `saveVisualSample()` | Persist PartVisualSample (image fingerprint + label) |
| `labelImageWithCloud()` | Calls Gemini Flash to auto-label a captured image |

### `InventoryService` (lib/services/inventory_service.dart)

| Feature | Detail |
|---|---|
| **Storage** | `SharedPreferences` JSON serialization |
| **Seed data** | 25 bike parts across 4 racks (RACK-A to RACK-D), 3 shelves each |
| **Rack CRUD** | `addRack()`, `updateRack()`, `deleteRack()` — cascades `rackId` on parts |
| **Box CRUD** | `addBox()`, `updateBox()`, `deleteBox()` — cascades `boxId`, `shelfNumber` on parts |
| **Part CRUD** | Full add/edit/delete |
| **Auto-reindex** | Calls `HybridAIService.rebuildEmbeddings()` on every mutation |
| **Referential integrity** | Deleting a rack nullifies `rackId` on all its parts before removal |

---

## 4. Confidence Routing Decision Tree

```
                         Query arrives
                              │
                 ┌────────────▼────────────┐
                 │   PII Sanitizer         │
                 │   Risk Detector         │
                 └────────────┬────────────┘
                              │ safe?
                    ┌─────────▼──────────┐
                    │ Intent Classifier   │
                    │ (DeepTai SGD)       │
                    └─────────┬──────────┘
                              │
            ┌─────────────────┼─────────────────┐
            │                                   │
      complex / cloud                    simple / on-device
            │                                   │
            ▼                                   ▼
  _executeCloudTextReasoning()      _executeOnDeviceSearch()
  (Gemini REST or local fallback)    (token match + cosine)
            │                                   │
            └────────────┬──────────────────────┘
                         │
              confidence < 68%?
                    │
            ┌───────┴────────┐
            │                │
          Online           Offline
            │                │
            ▼                ▼
      Cloud Escalation  Low-Confidence
      (Gemini Flash)    Alert (banner)
```

---

## 5. Data Models

### `SparePart`
```dart
String id, name, partNumber, category
String rackId, boxNumber
int shelfNumber, quantity
double price
List<String> compatibleVehicles, tags, imageUrls
String? oem, description
```

### `HybridInferenceResult`
```dart
List<ScoredPartMatch> scoredMatches   // ranked by confidence
InferenceSource source                // onDeviceNano | firebaseCloudFlash
HybridRoutingReason routingReason     // why was this path chosen
int latencyMs                         // wall-clock milliseconds
double confidenceScore                // 0.0 – 1.0
bool isLowConfidenceAlert             // true when offline + uncertain
String? xaiExplanation                // human-readable decision summary
String? xaiCounterfactual             // "Without X, Y would rank higher"
ExplanationReport? explanationReport  // full per-token attributions
RiskAssessment? riskAssessment        // safe/flagged + flagged patterns
SanitizationResult? sanitizationResult // was PII detected and removed?
```

### `ExplanationReport` (deeptai_trustworthy_ai)
```dart
String decisionSummary                // paragraph description of decision
List<FeatureAttribution> attributions // per-token importance scores
String counterfactualNote             // what would flip the result
List<FeatureAttribution> topContributingFeatures  // top 3 for quick display
```

---

## 6. Known Limitations & Future Work

| Limitation | Impact | Suggested Fix |
|---|---|---|
| `DeepTaiSimulatedGemmaBackbone` uses hash-based embeddings, not real Gemma weights | Synonyms like "shocker" won't match "fork" unless keyword is in metadata | Replace with MediaPipe GenAI / AICore on Android 14+ |
| `ExplainableAi` attribution is lexical, not gradient-based | Scores are principled heuristics, not SHAP/LIME values | Integrate TFLite SHAP explainer |
| Gemini API key stored in `SharedPreferences` | Acceptable for hackathon; not production-safe | Use `flutter_secure_storage` or Firebase backend proxy |
| In-memory embeddings | Fine for ≤5,000 parts; RAM blows up beyond that | Migrate to SQLite + vector index |
| Image search offline = byte histogram | Visually similar images of different parts can collide | Train on-device CNN via TFLite Model Maker |
