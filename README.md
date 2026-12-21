# POS App Mobile (`pos_app_mobile`)

Offline-first Android & Huawei Point of Sale app built with **Flutter 3.47.9 (FVM)**, **Clean Architecture**, **BLoC**, **encrypted Drift SQLite (`sqlite3mc`)**, and **`fluetooth_plus` + `easy_thermal_printer`**.

## Key Architecture Rules
- **SDK:** Managed via FVM (`.fvmrc` pinned to `3.47.9` / Dart `3.13.7`).
- **Language:** 100% English source code; Bahasa Indonesia UI copy localized via `lib/l10n/app_id.arb`.
- **State Governance:** BLoC/Cubit for all domain/page state; zero `setState` in any `*_page.dart` file.
- **Offline-First:** All POS, catalog, inventory, history, debts, and printing workflows run 100% offline. Online connectivity is used only for Google/Huawei sign-in and Cloud Drive backup/restore.
- **Performance:** 120Hz display mode unlock (`flutter_displaymode`), Impeller, Drift background isolate, `Isolate.run` for `.json.gz` & CSV/Excel parsing, `RepaintBoundary` & `BlocSelector`.

## Commands

```bash
# Setup FVM & dependencies
fvm use 3.47.9
fvm flutter pub get
fvm flutter gen-l10n

# Run static analysis & tests
fvm flutter analyze
fvm flutter test

# Run GMS flavor (Google Login + Google Drive appDataFolder)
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
1. **Google (`gms`):** Register debug/release SHA-1 fingerprints in Google Cloud Console, enable **Google Drive API**, and pass your OAuth **Web Client ID** via `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
2. **Huawei (`hms`):** Place `agconnect-services.json` under `android/app/src/hms/`, register SHA-256 in AppGallery Connect with **Account Kit** and **Drive Kit** enabled, and wire the `com.huawei.hms:hwid` handler inside `MainActivity.kt`.
