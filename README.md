# SpareSpot AI 🏍️ — Hybrid Spare Parts Locator

> **#BuildHybridAI 2026** · Firebase AI Logic Hackathon · Best Android App Category  
> Built with [Google Antigravity](https://antigravity.dev) + Firebase AI Logic SDK

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.41+-blue)](https://flutter.dev)
[![Firebase AI Logic](https://img.shields.io/badge/Firebase-AI_Logic_SDK-orange)](https://firebase.google.com/docs/ai-logic)
[![Platform: Android](https://img.shields.io/badge/Platform-Android-green)](https://developer.android.com)

---

## 🚀 What It Does

SpareSpot AI is a Flutter Android app that helps motorcycle spare-parts shopkeepers and mechanics **find the right part in seconds** — whether they're online or completely offline in a basement workshop.

| Feature | How it works |
|---|---|
| 🔍 **Text / Voice Search** | Type or speak in English, Hindi, or Hinglish |
| 📷 **Photo Scan** | Point camera at an unknown part → Gemini Vision identifies it |
| ✨ **AI Auto-Fill** | Type a hint → Gemini fills name, category, bike compatibility |
| ☁️ **Cloud mode** | Firebase AI Logic → Gemini 2.0 Flash for deep OEM reasoning |
| ⚡ **Offline mode** | On-device DeepTai engine runs in ~80 ms with no internet |
| 📦 **QR system** | Scan box QR → see all parts inside instantly |
| 🔄 **Firestore sync** | Real-time cloud inventory sync with offline cache |

---

## ⚡ Firebase AI Logic — Hybrid Inference

This is the **core of the submission**. Every AI call goes through the Firebase AI Logic SDK:

```dart
// lib/services/hybrid_ai_service.dart
import 'package:firebase_ai/firebase_ai.dart';

final model = FirebaseAI.googleAI().generativeModel(
  model: 'gemini-2.0-flash',
  generationConfig: GenerationConfig(responseMimeType: 'application/json'),
);
final response = await model.generateContent([Content.text(prompt)]);
```

**Zero raw REST calls. Zero hardcoded API keys.** Firebase App Check secures every request automatically.

### Hybrid Routing Logic

```
Query ──► DeepTai On-Device ──► confidence ≥ 0.60? ──► Return result ✅
                                        │
                                        └─ < 0.60 ──► Firebase Cloud Escalation
                                                       Gemini 2.0 Flash ☁️
```

| | On-Device ⚡ | Cloud ☁️ |
|---|---|---|
| **Model** | DeepTai local engine (TF-IDF + K-Means) | Gemini 2.0 Flash via Firebase AI Logic |
| **Latency** | ~60–100 ms | ~1–2 s |
| **Internet** | Not required | Required |
| **Cost** | Zero tokens | Firebase free tier |

## System Architecture
![alt text](image.png)

---

## 🗂️ Repository Structure

```
B:\Hybrid Inference\
├── sparespot_ai\                 ← Flutter Android App (main submission)
│   ├── lib\
│   │   ├── main.dart             ← Firebase init + App Check
│   │   ├── firebase_options.dart ← Real Firebase project config
│   │   ├── services\
│   │   │   ├── hybrid_ai_service.dart      ← Firebase AI Logic SDK (8 call sites)
│   │   │   ├── inventory_service.dart      ← SQLite + Firestore sync
│   │   │   ├── firestore_sync_service.dart ← Real-time cloud sync
│   │   │   └── local_inventory_db.dart     ← SQLite offline DB
│   │   ├── screens\
│   │   │   ├── home_screen.dart
│   │   │   ├── search_results_screen.dart
│   │   │   ├── add_edit_part_screen.dart   ← Bulk JSON import
│   │   │   └── settings_screen.dart        ← Inference mode selector
│   │   └── models\
│   │       ├── spare_part.dart
│   │       ├── rack_location.dart
│   │       └── hybrid_inference_result.dart
│   ├── android\app\google-services.json    ← Firebase project config
│   └── pubspec.yaml
│
├── packages\
│   ├── deeptai_edge_adapters\    ← On-device ML (pure Dart)
│   └── deeptai_trustworthy_ai\  ← XAI, guardrails, audit log (pure Dart)
│
├── LICENSE                       ← Apache 2.0
├── README.md                     ← This file
├── ARCHITECTURE.md               ← System design + DFD
├── CONTRIBUTING.md               ← Dev setup guide
├── DEEPTAI_PACKAGES.md           ← DeepTai package deep-dive
└── sample_120_parts.json         ← 120 Indian motorcycle parts for demo
```

---

## 🚀 Quick Start

### Prerequisites
- Flutter 3.10+ · Dart 3.5+
- Android device or emulator (minSdk 23)
- Firebase project with `google-services.json` (included — `sparespot-ai` project)

### Run the App

```powershell
cd "B:\Hybrid Inference\sparespot_ai"
flutter pub get
flutter run
```

### Run Tests

```powershell
flutter analyze   # → No issues found
flutter test      # → 1/1 passed
```

### Load Sample Inventory

1. Open app → tap **+** → **Bulk Import**
2. Paste contents of `sample_120_parts.json`
3. Tap **Import to Local DB**

---

## 🔥 Firebase Products Used

| Product | Usage |
|---|---|
| **Firebase AI Logic** | `FirebaseAI.googleAI().generativeModel()` — text + vision inference |
| **Firebase App Check** | `AndroidDebugProvider` — secures all AI Logic requests |
| **Cloud Firestore** | Real-time inventory sync, offline persistence |
| **Firebase Remote Config** | (configured) — inference threshold tuning |

**Firebase AI Logic SDK** is imported and **actually called at runtime** in `lib/services/hybrid_ai_service.dart` at lines: 122, 131, 142, 1007, 1351, 1553, 1991, 2021.

---

## 📦 DeepTai On-Device Engine

Two pure-Dart packages handle on-device inference — no native libs, no TFLite, runs anywhere:

**`deeptai_edge_adapters`** — ML heads:
- `DeepTaiSimulatedGemmaBackbone` — 64-dim TF-IDF + trigram embedding
- `DeepTaiClassifierHead` — 7-class intent classifier (SGD)
- `DeepTaiRegressorHead` — price estimation (Ridge regression)
- `DeepTaiClusterHead` — K-Means part clustering (k=3)
- RLHF feedback head — thumbs up/down updates priors in real time

**`deeptai_trustworthy_ai`** — Governance layer:
- PII sanitizer, adversarial risk detector, bias mitigator
- Explainable AI with counterfactual ("if this part weren't here, next best is…")
- SHA-256 hash-chained audit log

---

## 🔐 App Check Debug Token

For testing on a new device, register your debug token in Firebase Console:
> Firebase Console → `sparespot-ai` → App Check → sparespot_ai (android) → Manage Debug Tokens

The debug token for the submission device (SM X115) is documented in the submission notes. App Check debug tokens are explicitly permitted by contest rules §6.

---

## 📄 License

Apache License 2.0 — see [LICENSE](LICENSE)

---

*Built for the [#BuildHybridAI 2026 Hackathon](https://firebasehybridaihackathon.devpost.com/) · December 2026*  
*Inspired by a real spare-parts shop problem — my brother's bike servicing centre* 🏍️
