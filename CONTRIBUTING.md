# Contributing to SpareSpot AI

> Welcome to the team! This guide covers environment setup, codebase conventions, 
> how to run everything locally, and how to submit changes.

---

## Table of Contents
1. [Prerequisites](#1-prerequisites)
2. [Repository Layout](#2-repository-layout)
3. [Getting Started (First-time setup)](#3-getting-started)
4. [Running the App](#4-running-the-app)
5. [Running Tests](#5-running-tests)
6. [Codebase Conventions](#6-codebase-conventions)
7. [Adding New Features](#7-adding-new-features)
8. [Working with DeepTai Packages](#8-working-with-deeptai-packages)
9. [Common Errors & Fixes](#9-common-errors--fixes)
10. [Hackathon Checklist](#10-hackathon-checklist)

---

## 1. Prerequisites

| Tool | Version | Install |
|---|---|---|
| Flutter | 3.10+ (tested 3.41.7) | https://flutter.dev/docs/get-started/install |
| Dart | 3.5+ (bundled with Flutter) | — |
| Android SDK | API 23+ (minSdk 23) | Via Android Studio or `sdkmanager` |
| PowerShell | 5.1+ (Windows) | Built-in on Windows 10/11 |
| Git | Any | https://git-scm.com |

**Optional:**
- Gemini API key from https://aistudio.google.com (for cloud features)
- Android device or emulator with Android 8+ (API 26+)

---

## 2. Repository Layout

```
B:\Hybrid Inference\
├── sparespot_ai\                   ← Flutter app (submit this for the hackathon)
│   ├── lib\                        ← All Dart source code
│   │   ├── models\                 ← Data models (SparePart, HybridInferenceResult, etc.)
│   │   ├── services\               ← Business logic (HybridAIService, InventoryService)
│   │   ├── screens\                ← One file per screen
│   │   └── widgets\                ← Reusable UI components
│   ├── test\                       ← Widget tests
│   ├── assets\images\              ← Hero and DeepTai images
│   └── pubspec.yaml
│
├── packages\
│   ├── deeptai_edge_adapters\      ← ML heads package (pure Dart)
│   │   ├── lib\src\
│   │   │   ├── core\               ← TensorMath, embedding backbone
│   │   │   └── heads\             ← ClassifierHead, RegressorHead, ClusterHead, DefaultHead
│   │   └── test\
│   └── deeptai_trustworthy_ai\    ← Governance + XAI package (pure Dart)
│       ├── lib\src\
│       │   ├── governance\        ← PiiSanitizer, DataGovernancePolicy
│       │   ├── risk\              ← RiskDetector
│       │   ├── fairness\          ← BiasMitigator
│       │   ├── xai\               ← ExplainableAi
│       │   └── observability\     ← AuditLogger, TelemetryTracer
│       └── test\
│
├── README.md                       ← (same as sparespot_ai/README.md, root-level copy)
├── ARCHITECTURE.md                 ← System design and DFDs
├── DEEPTAI_PACKAGES.md            ← Package API reference and real-vs-simulated audit
└── CONTRIBUTING.md                 ← This file
```

---

## 3. Getting Started

```powershell
# 1. Navigate to the app
cd "B:\Hybrid Inference\sparespot_ai"

# 2. Install dependencies (also fetches local package deps)
flutter pub get

# 3. Install edge adapters dependencies
cd "..\packages\deeptai_edge_adapters"
dart pub get

# 4. Install trustworthy_ai dependencies
cd "..\deeptai_trustworthy_ai"
dart pub get

# 5. Return to app
cd "..\..\sparespot_ai"
```

---

## 4. Running the App

```powershell
cd "B:\Hybrid Inference\sparespot_ai"

# Check connected devices
flutter devices

# Run on first available device / emulator
flutter run

# Run in release mode (faster, closer to production)
flutter run --release

# Build APK for sideloading
flutter build apk --release
# Output: build\app\outputs\flutter-apk\app-release.apk
```

**First launch:** The app seeds 25 parts across 4 racks into `SharedPreferences`
and trains the intent classifier (happens in `main.dart` → `HybridAIService.init()`).
Expect 1–2 seconds of startup time.

---

## 5. Running Tests

Always run all three test suites before submitting a PR.

```powershell
# ─── App ───────────────────────────────────────────────
cd "B:\Hybrid Inference\sparespot_ai"
flutter analyze          # Static analysis — must show "No issues found"
flutter test             # Widget tests — must show 1/1 passed

# ─── deeptai_edge_adapters ─────────────────────────────
cd "B:\Hybrid Inference\packages\deeptai_edge_adapters"
dart test                # Must show 5/5 passed

# ─── deeptai_trustworthy_ai ────────────────────────────
cd "B:\Hybrid Inference\packages\deeptai_trustworthy_ai"
dart test                # Must show 6/6 passed
```

**All four commands must pass before merging.** If `flutter analyze` reports issues,
fix them — don't suppress with `ignore` comments unless absolutely necessary.

---

## 6. Codebase Conventions

### Dart / Flutter
- **Formatting:** Run `dart format lib\` before committing. The CI will reject unformatted files.
- **Linting:** Follow `flutter_lints` rules. Check `analysis_options.yaml`.
- **Null safety:** All new code must be sound null-safe. No `!` on nullable unless you're
  100% certain it's non-null; prefer `?.` and `?? fallback`.
- **No `&&` in PowerShell scripts** — use `;` to chain commands (the shell is PowerShell, not bash).
- **Avoid `withOpacity()`** — use `withValues(alpha: x)` (Flutter 3.27+ lint rule).

### Naming
| Thing | Convention | Example |
|---|---|---|
| Files | `snake_case.dart` | `hybrid_ai_service.dart` |
| Classes | `PascalCase` | `HybridAIService` |
| Private members | `_camelCase` | `_inventoryEmbeddings` |
| Constants | `kCamelCase` | `kOnDeviceConfidenceThreshold` |
| Screens | Suffix `Screen` | `SearchResultsScreen` |
| Services | Suffix `Service` | `InventoryService` |
| Models | No suffix | `SparePart`, `RackLocation` |
| DeepTai classes | Prefix `DeepTai` | `DeepTaiAuditLogger` |

### Comments
- Use `///` Dartdoc on every public class and method in the two packages.
- Use `//` for inline implementation notes.
- Use `// ─── Section header ─────────────────────` to separate logical sections in long files.
- Emoji section markers in `HybridAIService`: `🛡️`, `🔍`, `📊`, `🚀` are intentional — keep them.

### Architecture Rules
- **DeepTai packages must NOT import Flutter.** They are pure Dart.
  If you add a dependency to either package, verify it has no `flutter` transitive dep.
- **`HybridAIService` is the single AI gateway.** Screens never call DeepTai packages directly.
- **`InventoryService` handles all data persistence.** No `SharedPreferences` calls in screens.
- **All `HybridInferenceResult` mutations happen inside `HybridAIService.searchByQuery()`
  or `searchByImage()`.** Don't create `HybridInferenceResult` objects in screens.

---

## 7. Adding New Features

### Adding a New Screen
1. Create `lib/screens/my_new_screen.dart` as a `StatelessWidget` or `StatefulWidget`.
2. Register the route in `main.dart` (or use `MaterialPageRoute` inline).
3. Add navigation from the appropriate screen.
4. Write at least one widget test in `test/widget_test.dart` for the happy path.

### Adding a New Part Field
1. Add field to `SparePart` class with `copyWith` support.
2. Update `SparePart.toJson()` / `fromJson()`.
3. Update `AddEditPartScreen` form.
4. Update the seed data in `InventoryService._seedData()`.
5. If the field should influence search: update `_buildInventoryEmbeddings()` in `HybridAIService`.

### Adding a New AI Head
1. Implement in `packages/deeptai_edge_adapters/lib/src/heads/`.
2. Export from `lib/deeptai_edge_adapters.dart`.
3. Add at least one unit test in `test/heads_test.dart`.
4. Wire into `HybridAIService` and expose a public API method.
5. Document in `DEEPTAI_PACKAGES.md`.

---

## 8. Working with DeepTai Packages

### Local path dependencies — no pub.dev needed
Both packages are linked via `path:` in `sparespot_ai/pubspec.yaml`.
Any change to a package file is reflected immediately on next `flutter pub get`.

### After editing a package
```powershell
cd "B:\Hybrid Inference\sparespot_ai"
flutter pub get       # Re-resolves local deps
flutter analyze       # Catch any type errors
```

### Adding a dependency to a package
```powershell
cd "B:\Hybrid Inference\packages\deeptai_edge_adapters"
dart pub add some_package
# Then re-run flutter pub get in sparespot_ai
```

> ⚠️ **Never add a Flutter dependency to either package.** They must remain pure Dart
> so they can be published to pub.dev and used in server-side Dart projects.

---

## 9. Common Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `The method 'exportJson' isn't defined` | Stale Dart analyzer cache after package edit | Run `flutter clean && flutter pub get` |
| `'&&' is not recognized` in PowerShell | Bash syntax in PowerShell | Use `;` to chain: `flutter analyze ; flutter test` |
| `minSdkVersion must be >= 23` | `mobile_scanner` requires API 23 | Already set in `android/app/build.gradle` — don't lower it |
| `Undefined name 'SanitizationResult'` | Missing import | Add `import 'package:deeptai_trustworthy_ai/deeptai_trustworthy_ai.dart';` |
| `initialValue` dropdown error | Requires Flutter 3.17+ | Already using 3.41.7 — this is fine |
| App clears training data on restart | Custom intents not persisted | Use `teachIntent()` (it persists) instead of calling `classifierHead.fit()` directly |
| `com.sparespot.ai` org ID rejected | App Signing conflict | Use `com.sherapp` (already set in `pubspec.yaml` and `AndroidManifest.xml`) |

---

## 10. Hackathon Checklist

Before the **November 30, 2026, 2:00 PM PT** submission deadline:

### Code Quality
- [ ] `flutter analyze` → **No issues found**
- [ ] `flutter test` → **1/1 passed**
- [ ] `dart test` (edge_adapters) → **5/5 passed**
- [ ] `dart test` (trustworthy_ai) → **6/6 passed**
- [ ] No hardcoded API keys in source code

### Demo Flow (for judges)
- [ ] Text search: `"Splendor clutch wire"` → shows On-Device result + XAI card
- [ ] Tap XAI card → opens Trust Detail Screen (4 tabs visible)
- [ ] Enable Offline Mode (Settings) → low-confidence banner appears on ambiguous query
- [ ] Disable Offline Mode → ambiguous query triggers Cloud Escalation banner
- [ ] Camera image search → photo → result with analyzed visual features
- [ ] DeepTai Studio → Teach a new phrase → test immediately reflects it
- [ ] Rack Manager → add a new rack → verify part reassignment works
- [ ] QR code → scan a printed sticker → opens correct bin contents

### Submission Materials
- [ ] Devpost submission page complete with screenshots
- [ ] Demo video (≤3 minutes showing all major features)
- [ ] GitHub repo public (or submitted as ZIP) with all 3 directories: `sparespot_ai`, `packages/deeptai_edge_adapters`, `packages/deeptai_trustworthy_ai`
- [ ] README.md accurately describes the Firebase Hybrid AI integration

---

*Questions? Open an issue or ping the team lead.*
