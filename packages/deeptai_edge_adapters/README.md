# deeptai_edge_adapters

Lightweight, pure-Dart on-device ML inference heads and embedding adapters with **zero Flutter dependencies**.

Built as part of **SpareSpot AI** for the **#BuildHybridAI (Firebase Hybrid AI Hackathon)**, designed to be reusable in any Dart or Flutter application.

---

## Features & Reality Check

| Component | Status | Description |
|---|---|---|
| `TensorMath` | Real | Dot product, L2 norm, cosine similarity, Euclidean distance, softmax, matrix-vector multiplication. |
| `DeepTaiSimulatedGemmaBackbone` | Simulated | Deterministic UTF-8 byte + character trigram hashing into a normalized 64-dim vector. **Not real Gemma weights** — swap with MediaPipe GenAI / AICore in production. |
| `DeepTaiClassifierHead` | Real | Multi-class linear softmax classifier trained on-device via Stochastic Gradient Descent (SGD). |
| `DeepTaiRegressorHead` | Real | Linear regression trained on-device with L2 regularization (Ridge). |
| `DeepTaiClusterHead` | Real | Unsupervised K-Means clustering with farthest-seed initialization. |
| `DeepTaiDefaultHead` | Real | Prompt formatter for Gemma/Gemini instruction-following tasks. |

---

## Installation

Add as a local path dependency in `pubspec.yaml`:

```yaml
dependencies:
  deeptai_edge_adapters:
    path: ../packages/deeptai_edge_adapters
```

---

## Quick Usage

```dart
import 'package:deeptai_edge_adapters/deeptai_edge_adapters.dart';

Future<void> main() async {
  // 1. Generate 64-dim normalized embeddings
  final backbone = DeepTaiSimulatedGemmaBackbone(embeddingDimension: 64);
  final e1 = await backbone.embed('Splendor clutch wire');
  final e2 = await backbone.embed('Pulsar brake pad');

  // 2. Train & predict with Classifier Head
  final classifier = DeepTaiClassifierHead(
    classes: ['search_part', 'general_query'],
    inputDimension: 64,
  );
  classifier.fit(
    embeddings: [e1, e2],
    labels: ['search_part', 'search_part'],
    epochs: 50,
  );
  final pred = classifier.predict(e1);
  print('${pred.predictedClass} (${pred.confidencePercentage}%)');

  // 3. Train & predict with Regressor Head
  final regressor = DeepTaiRegressorHead(inputDimension: 64);
  regressor.fit(embeddings: [e1, e2], targets: [180.0, 260.0]);
  print('Estimated price: ${regressor.predict(e1)}');

  // 4. Cluster embeddings with Cluster Head
  final cluster = DeepTaiClusterHead(k: 2, inputDimension: 64);
  cluster.fit([e1, e2]);
  print('Cluster ID: ${cluster.predict(e1).clusterId}');
}
```

---

## Running Tests

```powershell
dart test
```
