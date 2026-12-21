# Kasira (`kasira`)

Offline-first Android & Huawei Point of Sale (POS) application built with **Flutter 3.50.3 (FVM)**, **Clean Architecture**, **BLoC**, **encrypted Drift SQLite (`sqlite3mc`)**, **Multi-Cashier LAN Sync**, and **`fluetooth_plus` + `easy_thermal_printer`**.

## Core Features

- **Cashier & Checkout:** Lazy-loaded paginated catalog with searchable category selector, debounced search, camera barcode scanner (`mobile_scanner`), quick in-grid item removal, multi-method checkout (Cash, QRIS with custom store QR image, Debt/Kasbon), and instant receipt dialog with shareable receipt export.
- **Inventory & Categories:** Product and category CRUD with SKU/barcode support, stock tracking, stock movement logs, and paginated listings.
- **Transaction History & Debts (Kasbon):** Date/filterable transaction history, voiding with stock restoration, CSV export, customer debt ledger with partial/full payment recording, and WhatsApp/shareable payment reminders.
- **Multi-Cashier Offline LAN Sync & Print Bridge:**
  - Connect a Host cashier (**Kasir Utama**) and multiple Client cashiers (**Kasir Pembantu**) over local Wi-Fi/hotspot with zero internet required.
  - QR code pairing, mDNS discovery (`bonsoir`), AES-256-GCM transport encryption, Hybrid Logical Clock (HLC) conflict resolution, and **Working-Set First** initial bootstrap (last 30 days of history + all active debts).
  - **Mode Kasir Saja** (read-only catalog guard on Clients) and native Android foreground service (`LanSyncForegroundService`) so the Host stays reachable when locked or minimized.
  - **Shared Bluetooth Thermal Print Bridge:** Clients route ESC/POS print jobs over LAN to the Host's paired Bluetooth thermal printer.
- **Thermal Printing:** Direct Bluetooth ESC/POS receipt printing (`58mm` / `80mm`) via `fluetooth_plus` and `easy_thermal_printer`.
- **Encrypted Backup & Restore:** Full atomic `.json.gz` backup/restore (local file export/import + optional Google Drive `appDataFolder` / Huawei Drive `applicationData`) with 500-row chunked batch inserts and non-dismissible progress UI.

## Architecture & Engineering Standards

- **Toolchain:** Managed via FVM ([.fvmrc](.fvmrc) pinned to Flutter `3.50.3` / Dart `3.14.3`). Uses `package:material_ui/material_ui.dart` (Flutter 3.50 decoupled Material package).
- **Feature-First Clean Architecture:** `data` / `domain` / `presentation` layers wired via `get_it` and `go_router`.
- **State & UI Separation:**
  - Every BLoC is split into 3 files (`*_bloc.dart`, `*_event.dart`, `*_state.dart`) using `part` / `part of`.
  - Pages keep `build()` declarative while controllers, lifecycle hooks, listeners, and sheet/dialog launchers live in `presentation/mixins/*_mixin.dart` (`State` Mixins).
  - Zero `setState` in presentation screens (`BLoC` + `ValueNotifier`).
- **Design System ("Swiss Ink & Cobalt"):**
  - Shared tokens in `lib/core/theme/` (`AppColors`, `AppSpacing`, `AppRadius`, `AppShadows`, `AppTypography`) and primitives in `lib/core/widgets/`.
  - Custom zero-dependency responsive scaling (`AppScreen` / `AppScreenScope`) with per-breakpoint baselines (`smallCompact`, `compact`, `medium`, `expanded`) and extreme OEM font-scale clamping.
  - Native Android 12+ zero-blink splash screen and adaptive/monochrome **Kasira** receipt-monogram launcher icon.
- **Database & Security:** Drift SQLite compiled with `sqlite3mc` encryption (`hooks.user_defines.sqlite3.source: sqlite3mc`), key management via `flutter_secure_storage` with in-memory read-through caching.
- **Type-Safe Native Bridges:** Android host APIs (`LanSyncHostApi`, `HuaweiAuthHostApi`) are generated with **Pigeon** from [pigeons/native_bridges.dart](pigeons/native_bridges.dart) (no raw string-based `MethodChannel` parsing).
- **Performance:** Parallelized cold start with post-frame deferral for 120Hz display mode (`flutter_displaymode`), wakelock, LAN sync, and printer init; zero synchronous file I/O in `build()`; `Isolate.run` offload for gzip backup/restore, Host sync snapshots, and large CSV exports; `RepaintBoundary` & `BlocSelector`.
- **Localization:** 100% English source code; Bahasa Indonesia (`lib/l10n/app_id.arb`) and English (`lib/l10n/app_en.arb`) UI copy kept in sync via `fvm flutter gen-l10n`.

## Project Structure

```text
lib/
├── core/
│   ├── config/          # Flavor & environment config
│   ├── constants/       # App-wide constants
│   ├── database/        # Encrypted Drift schema, DAOs & migrations
│   ├── di/              # get_it service locator registration
│   ├── error/           # Failures & exception mapping
│   ├── export/          # Off-thread CSV exporter
│   ├── extensions/      # BuildContext responsive & l10n helpers
│   ├── formatting/      # Cached currency & date formatters
│   ├── network/         # Connectivity checks
│   ├── pagination/      # Cursor/offset pagination primitives
│   ├── platform/        # Generated Pigeon host API bindings
│   ├── responsive/      # AppScreen & AppBreakpoints system
│   ├── security/        # Secure storage & crypto utilities
│   ├── sharing/         # File & receipt sharing helpers
│   ├── theme/           # Swiss Ink & Cobalt design tokens
│   └── widgets/         # Shared UI primitives & KasiraBrandMark
├── features/
│   ├── auth/            # Offline session + GMS/HMS sign-in
│   ├── backup/          # Local & Cloud .json.gz backup/restore
│   ├── cashier/         # Catalog, cart, checkout, receipt & scanner
│   ├── categories/      # Category management
│   ├── debts/           # Customer Kasbon ledger & payments
│   ├── history/         # Sales history, voiding & CSV export
│   ├── lan_sync/        # Host/Client LAN sync & shared print bridge
│   ├── printer/         # Bluetooth ESC/POS printer management
│   ├── products/        # Product catalog & stock management
│   └── settings/        # Store profile, QRIS, theme/locale & sync config
└── l10n/                # app_id.arb, app_en.arb & generated delegates
```

## Getting Started & Commands

```bash
# 1. Setup FVM, dependencies & localization
fvm use 3.50.3
fvm flutter pub get
fvm flutter gen-l10n

# (When editing Drift tables/DAOs) Regenerate database code
fvm dart run build_runner build --delete-conflicting-outputs

# (When editing pigeons/native_bridges.dart) Regenerate Dart & Kotlin bindings
fvm dart run pigeon --input pigeons/native_bridges.dart

# 2. Verify code quality & test suite (unit, SQLite, LAN sync, printer & 6-viewport overflow tests)
fvm flutter analyze
fvm flutter test
```

### Run & Build by Flavor

`default-flavor: gms` is configured in [pubspec.yaml](pubspec.yaml) (`fvm flutter build apk --debug` builds the `gms` flavor automatically).

```bash
# Run GMS flavor (Google Sign-In + Google Drive appDataFolder)
fvm flutter run --flavor gms -t lib/main_gms.dart \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com

# Run HMS flavor (Huawei ID + Huawei Drive applicationData)
fvm flutter run --flavor hms -t lib/main_hms.dart \
  --dart-define=HUAWEI_APP_ID=YOUR_HUAWEI_APP_ID

# Build obfuscated release artifacts
fvm flutter build appbundle --release --flavor gms -t lib/main_gms.dart \
  --obfuscate --split-debug-info=build/symbols/gms \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com

fvm flutter build apk --release --split-per-abi --flavor hms -t lib/main_hms.dart \
  --obfuscate --split-debug-info=build/symbols/hms \
  --dart-define=HUAWEI_APP_ID=YOUR_HUAWEI_APP_ID
```

## Cloud Provider Setup Notes

1. **Google (`gms` — `com.robbysoerya.kasira`):** Register debug/release SHA-1 fingerprints in Google Cloud Console, enable **Google Drive API**, and pass your OAuth **Web Client ID** via `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
2. **Huawei (`hms` — `com.robbysoerya.kasira.huawei`):** Place `agconnect-services.json` (git-ignored) under `android/app/src/hms/`, register SHA-256 in AppGallery Connect with **Account Kit** and **Drive Kit** enabled, and pass `--dart-define=HUAWEI_APP_ID=...`.
3. **Release Signing:** Configure `android/key.properties` and your release keystore (both git-ignored) before publishing to Play Store or AppGallery.

## Codebase Knowledge Graph

This repository tracks `graphify-out/graph.json` and `graphify-out/GRAPH_REPORT.md` for fast architectural queries and impact analysis (see [AGENTS.md](AGENTS.md) for workspace conventions).
