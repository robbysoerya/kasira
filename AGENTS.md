---
description: Project rules for pos-app-mobile — graphify-first querying, FVM Flutter toolchain, Swiss Ink & Cobalt UI system, and verification standards.
---

# POS App Mobile — Workspace Rules

## 1. Use Graphify First for Codebase Queries

This repository maintains a persistent knowledge graph in `graphify-out/`:
- `graphify-out/graph.json` — full node/edge graph
- `graphify-out/GRAPH_REPORT.md` — architecture overview, god nodes, and communities
- `graphify-out/.graphify_python` — Python interpreter with `graphify` installed

**Required workflow:**
1. **Query before grepping/reading broadly:** When exploring architecture, tracing call chains, finding usages/dependencies, or checking impact across features, query `graphify-out/graph.json` first (using the `graphify` skill's `query`, `path`, or `explain` commands with `$(cat graphify-out/.graphify_python)`), or read `graphify-out/GRAPH_REPORT.md` for high-level orientation. Only read raw source files once you have identified the exact target files/symbols.
2. **Keep the graph in sync:** After adding, renaming, or refactoring Dart files, run an incremental AST update on `graphify-out/` (fast, deterministic, 0 LLM tokens for code-only changes) so subsequent queries stay accurate.

## 2. Toolchain & Commands

- **Always use `fvm flutter`** (not bare `flutter`) for all commands (`pub get`, `analyze`, `test`, `gen-l10n`, `build`).
- **Material imports (Flutter 3.50+):** Import `package:material_ui/material_ui.dart` (not deprecated `package:flutter/material.dart`).
- **Default Android flavor:** `default-flavor: gms` is configured in `pubspec.yaml`; `fvm flutter build apk --debug` produces `build/app/outputs/flutter-apk/app-gms-debug.apk`.
- **Localization:** When modifying `lib/l10n/app_id.arb` or `lib/l10n/app_en.arb`, always run `fvm flutter gen-l10n`. Keep both locales in sync and avoid hardcoded user-facing strings.

## 3. UI/UX Architecture ("Swiss Ink & Cobalt")

- **Separate UI from view functions using `State` Mixins:** Keep `presentation/pages/*_page.dart` (and large stateful widgets) focused on declarative widget trees (`build()`). Place controllers, `initState`/`dispose`, scroll listeners, feedback handlers, and dialog/sheet launchers in `presentation/mixins/*_mixin.dart` (`mixin <Name>Mixin on State<<Name>>` with `@protected` members), and extract large sub-widgets/sheets into `presentation/widgets/`. Business logic and persistence remain strictly in BLoC and Repositories.
- Use the design tokens in `lib/core/theme/` (`AppColors`, `AppSpacing`, `AppRadius`, `AppShadows`, `AppTypography`) and shared primitives in `lib/core/widgets/` (`AppGroupedSection`, `AppChevronRow`, `AppProductAvatar`, `AppSegmentedPill`, `AppSearchField`, `AppQuantityStepper`, `AppSheetHeader`, `AppConfirmDialog`, `AppToast`).
- Prefer borderless grouped white lists (`AppGroupedSection`) and drill-down bottom sheets over per-item bordered cards or open multi-card forms.
- Avoid `setState` in presentation screens; manage state with BLoC and `ValueNotifier`.
- Always place `ListTile` / `SwitchListTile` inside a `Material` ancestor (never directly inside `Container` / `DecoratedBox`) to avoid Flutter framework ink assertions.
- Protect dynamic currency labels and rows against overflow on narrow high-scale viewports (`320x568 @ 1.3x`) using proportional `Expanded`/`Flexible` flex ratios, `overflow: TextOverflow.ellipsis`, and `FittedBox(fit: BoxFit.scaleDown)`.
- For long-running operations (e.g., backup/restore on large files), surface a non-dismissible progress indicator (`BackupProgressDialog`) and guard against concurrent duplicate triggers.

## 4. Verification

Before finishing code changes:
1. Run `fvm flutter analyze` — must report **0 issues**.
2. Run `fvm flutter test` — must pass all unit, SQLite, interop, printer, and 5-viewport layout overflow tests (`test/layout/overflow_smoke_test.dart`).
