# SpareSpot AI 🏍️ — Flutter App

> Part of the [SpareSpot AI monorepo](../README.md) · #BuildHybridAI 2026 Hackathon

This is the Flutter Android application. The root-level [README.md](../README.md) has the full project overview.

---

## Quick Start

```powershell
cd "B:\Hybrid Inference\sparespot_ai"
flutter pub get
flutter run
```

**Requirements:** Flutter 3.10+ · Dart 3.5+ · Android minSdk 23

---

## Firebase AI Logic — Key Files

| File | What it does |
|---|---|
| `lib/main.dart` | Firebase.initializeApp + App Check activation |
| `lib/firebase_options.dart` | Firebase project credentials (sparespot-ai) |
| `lib/services/hybrid_ai_service.dart` | **All AI calls** — `FirebaseAI.googleAI().generativeModel('gemini-2.0-flash')` |
| `lib/services/firestore_sync_service.dart` | Real-time Firestore inventory sync |
| `android/app/google-services.json` | Firebase Android config |

---

## Inference Modes (Settings ⚙️)

| Mode | Behaviour |
|---|---|
| **Auto Hybrid** | On-device first → cloud if confidence < 60% |
| **Prefer Cloud** | Cloud first, on-device fallback |
| **Only Cloud** | Firebase AI Logic only — returns error if offline |
| **Only On-Device** | Local DeepTai engine only — always works offline |

---

## Run Tests

```powershell
flutter analyze   # → No issues found
flutter test      # → 1/1 passed
```

---

## Load Sample Data

1. Open app → tap **+** → **Bulk Import**
2. Paste contents of `../sample_120_parts.json`
3. Tap **Import to Local DB**

---

## App Check Debug Token

For testing on a new device, register your debug token:  
**Firebase Console → sparespot-ai → App Check → sparespot_ai (android) → Manage Debug Tokens**

Debug tokens are explicitly permitted by contest rules §6.

---

*Apache 2.0 — see [LICENSE](../LICENSE)*
