# PhotoGrade

**PhotoGrade** is a 100% offline-first Flutter Android application for grading multiple-choice exams (`A–D` and `A–E`, `1–100` items) using the smartphone camera or imported photos.

- **Status:** Active Android build (Phases 1–4 implemented and verified locally: `flutter analyze` passes with 0 issues, all 87 automated tests pass, Release APK built at `97.19 MB`; iOS App Store distribution is intentionally deprioritized).
- **Problem Solved:** Lets teachers scan printed bubble sheets, custom bordered school sheets, calibrated grids, or handwritten answer lists offline on Android without paid subscriptions, sheet lock-in, or uploading student records to the cloud.
- **Documentation:** [docs/USER_MANUAL.md](docs/USER_MANUAL.md) · [docs/PhotoGrade_User_Manual.pdf](docs/PhotoGrade_User_Manual.pdf)

---

## Key Capabilities

- **100% Offline & Private:** Student rosters, answer keys, scanned images, SQLite v3 gradebooks, and exported reports remain strictly on-device.
- **5-Format Offline Answer Key Importer:** Parse keys from `.docx`, `.pdf` (text), `.csv`, `.xlsx`, and `.md`, or edit manually with custom per-item point weights.
- **4 Scanning Modes:**
  - **School Bordered Sheet:** Multi-pass adaptive thresholding and bordered-column detection (e.g., `2×20`, `3×20`, `5×20`) with `90°`/`180°`/`270°` auto-orientation, persistent background-isolate `LiveFrameAnalyzer` preview lock-on (framing, flatness, sharpness, lighting gates), closed-form homography mapping, row curvature tracking, and self-calibrating shading thresholds.
  - **PhotoGrade Printable OMR:** Built-in A4 PDF templates (`20`, `50`, or `100` items; `A–D` or `A–E`) generated in an isolate with 4-corner fiducials.
  - **Custom Calibrated Grid:** Aspect-locked corner calibration with drag handles and convex-quad validation for borderless sheets.
  - **Free-Sheet Handwritten (OCR):** Offline Google ML Kit Latin text recognition with reusable batch sessions (`HandwrittenOcrScanner`).
- **Erasure & Cross-Out Policies:** Strict (`0` allowed), limited (`N` allowed per sheet), or unlimited (still flagged for teacher review).
- **Analytics & Offline Exports:** Class score distributions, KPI summaries, distractor/item analysis, and offline export to `.xlsx`, `.csv`, and `.pdf`.

---

## Stack & Architecture

- **Framework & State:** Flutter / Dart, Riverpod, GoRouter, Material 3 + `shadcn_flutter`, `fl_chart`, `flutter_animate`
- **On-Device Storage & Vision:** `sqflite` (schema v3), `camera`, `image_picker`, `image`, `google_mlkit_text_recognition`, `pdf`, `syncfusion_flutter_pdf`, `excel`, `csv`
- **Quick Guide Video Tooling:** Remotion (`video_guide/`) for rendering the 9:16 portrait walkthrough

```text
lib/
├── main.dart                     # App entrypoint
├── app.dart                      # GoRouter routes & navigation shell
├── core/
│   ├── database/                 # SQLite v3 schema, migrations & repositories
│   ├── errors/                   # Typed domain & scan failure types
│   ├── io/                       # Offline file/storage helpers
│   ├── models/                   # Entities & enums (AnswerChoice A–E, SheetMode, etc.)
│   ├── navigation/               # Bottom shell & route configuration
│   ├── providers.dart            # Riverpod providers
│   ├── theme/                    # App theme tokens
│   ├── utils/                    # Formatting & general helpers
│   └── widgets/                  # Shared dialogs, status views & badges
└── features/
    ├── answer_key/               # 5-format parsers, validator & Answer Key Editor UI
    ├── classes/                  # Classes, student rosters & CSV/XLSX importer
    ├── exams/                    # Exam configuration form
    ├── exports/                  # Offline Excel (.xlsx), CSV & PDF exporters
    ├── grading/                  # Scoring engine, submission review & analytics
    ├── omr_templates/            # Shared OMR spec & isolate PDF generator
    └── scanner/
        ├── application/          # CameraStreamController & ScanBatchService
        ├── bordered/             # Box detector, grid aligner, photometry, classifier & live preview
        ├── calibrated/           # Calibrated grid scanner & calibration screen
        ├── free_sheet/           # Reusable ML Kit handwritten OCR scanner
        ├── models/               # Shared Point2D, OmrScanResult & exceptions
        ├── omr/                  # Printable OMR scanner & closed-form homography
        ├── presentation/         # Scanner camera & batch scan UI screens
        └── shared/               # LuminanceImage, IntegralImage, ConnectedComponents & scorer
docs/                             # Markdown & PDF user manuals
video_guide/                      # Remotion source & scripts for quick-start video
```

---

## Setup & Commands

### Prerequisites
- Flutter SDK + Android SDK

### Run Locally
```bash
# Install packages
flutter pub get

# Static analysis
flutter analyze --no-pub

# Run full test suite (87 unit, parser, SQLite, export, widget & real-sheet tests)
flutter test --reporter expanded

# Build Android Release APK
flutter build apk --release
```

*(Windows note: If your local project path contains an apostrophe `'`, map a temporary drive with `subst P: "C:\path\to\PhotoGrade"` and run `flutter test --reporter expanded` inside `P:\`, while running `flutter analyze --no-pub` and `flutter build apk --release` directly in the workspace folder.)*
