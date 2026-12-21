import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../constants/app_breakpoints.dart';

/// Per-breakpoint responsive baseline & layout configuration for each
/// [AppScreenSizeClass] (`smallCompact`, `compact`, `medium`, `expanded`).
@immutable
class AppScreenConfig {
  const AppScreenConfig({
    required this.sizeClass,
    required this.designSize,
    required this.minWidthScale,
    required this.maxWidthScale,
    required this.minHeightScale,
    required this.maxHeightScale,
    required this.minTextScale,
    required this.maxTextScale,
    required this.maxSystemTextScale,
    required this.baseHorizontalPadding,
    required this.baseGridMinTileWidth,
    required this.baseDialogMaxWidth,
    required this.baseSheetMaxWidth,
    required this.baseContentMaxWidth,
    required this.baseSplitMasterWidth,
    required this.baseNavigationRailWidth,
  });

  final AppScreenSizeClass sizeClass;
  final Size designSize;
  final double minWidthScale;
  final double maxWidthScale;
  final double minHeightScale;
  final double maxHeightScale;
  final double minTextScale;
  final double maxTextScale;
  final double maxSystemTextScale;
  final double baseHorizontalPadding;
  final double baseGridMinTileWidth;
  final double baseDialogMaxWidth;
  final double baseSheetMaxWidth;
  final double baseContentMaxWidth;
  final double baseSplitMasterWidth;
  final double baseNavigationRailWidth;

  /// Lower accessibility text-scale floor shared across all breakpoints.
  static const double minSystemTextScale = 0.85;

  /// Narrow compact phones (`< 360dp`, e.g. 320×568 or Android Display Size Large).
  static const AppScreenConfig smallCompact = AppScreenConfig(
    sizeClass: AppScreenSizeClass.smallCompact,
    designSize: Size(390, 844),
    minWidthScale: 0.84,
    maxWidthScale: 0.94,
    minHeightScale: 0.84,
    maxHeightScale: 1.00,
    minTextScale: 0.86,
    maxTextScale: 0.95,
    maxSystemTextScale: 1.18,
    baseHorizontalPadding: 14,
    baseGridMinTileWidth: 145,
    baseDialogMaxWidth: 320,
    baseSheetMaxWidth: double.infinity,
    baseContentMaxWidth: double.infinity,
    baseSplitMasterWidth: 0,
    baseNavigationRailWidth: 0,
  );

  /// Standard & large compact phones (`360dp – 599dp`).
  static const AppScreenConfig compact = AppScreenConfig(
    sizeClass: AppScreenSizeClass.compact,
    designSize: Size(390, 844),
    minWidthScale: 0.92,
    maxWidthScale: 1.08,
    minHeightScale: 0.86,
    maxHeightScale: 1.08,
    minTextScale: 0.92,
    maxTextScale: 1.06,
    maxSystemTextScale: 1.25,
    baseHorizontalPadding: 16,
    baseGridMinTileWidth: 155,
    baseDialogMaxWidth: 420,
    baseSheetMaxWidth: double.infinity,
    baseContentMaxWidth: double.infinity,
    baseSplitMasterWidth: 0,
    baseNavigationRailWidth: 0,
  );

  /// Medium devices (`600dp – 839dp`: foldables, 7–8" tablets, landscape phones).
  static const AppScreenConfig medium = AppScreenConfig(
    sizeClass: AppScreenSizeClass.medium,
    designSize: Size(720, 1024),
    minWidthScale: 0.92,
    maxWidthScale: 1.12,
    minHeightScale: 0.86,
    maxHeightScale: 1.10,
    minTextScale: 0.94,
    maxTextScale: 1.10,
    maxSystemTextScale: 1.30,
    baseHorizontalPadding: 20,
    baseGridMinTileWidth: 168,
    baseDialogMaxWidth: 500,
    baseSheetMaxWidth: 560,
    baseContentMaxWidth: 720,
    baseSplitMasterWidth: 320,
    baseNavigationRailWidth: 80,
  );

  /// Expanded devices (`>= 840dp`: 10–13" tablets & landscape POS counters).
  static const AppScreenConfig expanded = AppScreenConfig(
    sizeClass: AppScreenSizeClass.expanded,
    designSize: Size(1024, 768),
    minWidthScale: 0.92,
    maxWidthScale: 1.16,
    minHeightScale: 0.86,
    maxHeightScale: 1.14,
    minTextScale: 0.95,
    maxTextScale: 1.14,
    maxSystemTextScale: 1.35,
    baseHorizontalPadding: 24,
    baseGridMinTileWidth: 176,
    baseDialogMaxWidth: 540,
    baseSheetMaxWidth: 600,
    baseContentMaxWidth: 820,
    baseSplitMasterWidth: 360,
    baseNavigationRailWidth: 86,
  );

  /// Resolves the canonical [AppScreenConfig] for any logical screen width.
  static AppScreenConfig forWidth(double width) {
    return switch (AppBreakpoints.classify(width)) {
      AppScreenSizeClass.smallCompact => smallCompact,
      AppScreenSizeClass.compact => compact,
      AppScreenSizeClass.medium => medium,
      AppScreenSizeClass.expanded => expanded,
    };
  }
}

/// Zero-dependency, reactive responsive sizing engine (inspired by
/// `flutter_screenutil`, without mutable global static state).
///
/// Every [AppScreenSizeClass] (`smallCompact`, `compact`, `medium`, `expanded`)
/// resolves its own [AppScreenConfig] baseline so sizing stays consistent
/// across phones, foldables, and full POS tablets alike.
@immutable
class AppScreenData {
  const AppScreenData({
    required this.size,
    required this.config,
    required this.textScaleFactor,
    required this.scaleWidth,
    required this.scaleHeight,
    required this.scaleText,
  });

  factory AppScreenData.fromMediaQuery(MediaQueryData media) {
    final Size size = media.size;
    final AppScreenConfig config = AppScreenConfig.forWidth(size.width);

    final double rawW = size.width / config.designSize.width;
    final double rawH = size.height / config.designSize.height;

    final double scaleW =
        rawW.clamp(config.minWidthScale, config.maxWidthScale);
    final double scaleH =
        rawH.clamp(config.minHeightScale, config.maxHeightScale);

    // minTextAdapt behavior: prevents narrow widths or short landscape heights
    // from inflating text beyond what fits cleanly in each breakpoint.
    final double scaleT =
        math.min(scaleW, scaleH).clamp(config.minTextScale, config.maxTextScale);

    final double rawSystemScale = media.textScaler.scale(14) / 14;

    return AppScreenData(
      size: size,
      config: config,
      textScaleFactor: rawSystemScale,
      scaleWidth: scaleW,
      scaleHeight: scaleH,
      scaleText: scaleT,
    );
  }

  final Size size;
  final AppScreenConfig config;
  final double textScaleFactor;
  final double scaleWidth;
  final double scaleHeight;
  final double scaleText;

  AppScreenSizeClass get sizeClass => config.sizeClass;
  double get width => size.width;
  double get height => size.height;

  bool get isSmallCompact => sizeClass == AppScreenSizeClass.smallCompact;
  bool get isCompact => AppBreakpoints.isCompact(width);
  bool get isMedium => sizeClass == AppScreenSizeClass.medium;
  bool get isExpanded => sizeClass == AppScreenSizeClass.expanded;

  /// Width-proportional dimension within the active breakpoint's baseline (`.w`).
  double w(num value) => value * scaleWidth;

  /// Height-proportional dimension within the active breakpoint's baseline (`.h`).
  double h(num value) => value * scaleHeight;

  /// Uniform min-axis dimension for square icons, avatars, and radii (`.r`).
  double r(num value) => value * math.min(scaleWidth, scaleHeight);

  /// Proportionally adapted font size within the active breakpoint (`.sp`).
  double sp(num value) => value * scaleText;

  /// Selects a value tailored to the active [AppScreenSizeClass], cascading
  /// cleanly from more specific classes down to [compact].
  T responsiveValue<T>({
    required T compact,
    T? smallCompact,
    T? medium,
    T? expanded,
  }) {
    return switch (sizeClass) {
      AppScreenSizeClass.smallCompact => smallCompact ?? compact,
      AppScreenSizeClass.compact => compact,
      AppScreenSizeClass.medium => medium ?? compact,
      AppScreenSizeClass.expanded => expanded ?? medium ?? compact,
    };
  }

  /// Clamped system [TextScaler] ceiling tailored to the active [config].
  TextScaler clampedTextScaler(TextScaler raw) {
    return raw.clamp(
      minScaleFactor: AppScreenConfig.minSystemTextScale,
      maxScaleFactor: config.maxSystemTextScale,
    );
  }

  /// Scaled horizontal screen margin for the active breakpoint.
  double get horizontalPadding =>
      w(config.baseHorizontalPadding).clamp(12.0, 28.0);

  /// Scaled minimum catalog grid tile width for the active breakpoint.
  double get gridMinTileWidth => w(config.baseGridMinTileWidth);

  /// Scaled maximum dialog width for the active breakpoint.
  double get dialogMaxWidth =>
      math.min(w(config.baseDialogMaxWidth), width - (horizontalPadding * 2));

  /// Scaled maximum bottom-sheet width (unconstrained on phones, centered cap
  /// on medium/expanded tablets).
  double get sheetMaxWidth => config.baseSheetMaxWidth.isFinite
      ? math.min(w(config.baseSheetMaxWidth), width - (horizontalPadding * 2))
      : double.infinity;

  /// Scaled max content width for single-column pages (e.g. Settings).
  double get contentMaxWidth => config.baseContentMaxWidth.isFinite
      ? w(config.baseContentMaxWidth)
      : double.infinity;

  /// Scaled master pane width for split-pane tablet views (e.g. Debts).
  double get splitMasterWidth => config.baseSplitMasterWidth > 0
      ? w(config.baseSplitMasterWidth).clamp(280.0, 420.0)
      : width;

  /// Scaled tablet [NavigationRail] width.
  double get navigationRailWidth => config.baseNavigationRailWidth > 0
      ? w(config.baseNavigationRailWidth).clamp(76.0, 98.0)
      : 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppScreenData &&
          size == other.size &&
          config.sizeClass == other.config.sizeClass &&
          textScaleFactor == other.textScaleFactor &&
          scaleWidth == other.scaleWidth &&
          scaleHeight == other.scaleHeight &&
          scaleText == other.scaleText;

  @override
  int get hashCode => Object.hash(
        size,
        config.sizeClass,
        textScaleFactor,
        scaleWidth,
        scaleHeight,
        scaleText,
      );
}

/// Reactive [InheritedWidget] that supplies [AppScreenData] to the widget tree
/// and normalizes extreme OS text-scale factors per breakpoint.
class AppScreenScope extends StatelessWidget {
  const AppScreenScope({
    required this.child,
    this.clampSystemTextScale = true,
    super.key,
  });

  final Widget child;
  final bool clampSystemTextScale;

  /// Reads the nearest [AppScreenData], or computes it directly from
  /// [MediaQuery] when rendered in an isolated widget test without
  /// [AppScreenScope].
  static AppScreenData of(BuildContext context) {
    final _AppScreenInherited? inherited =
        context.dependOnInheritedWidgetOfExactType<_AppScreenInherited>();
    if (inherited != null) {
      return inherited.data;
    }
    return AppScreenData.fromMediaQuery(MediaQuery.of(context));
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final AppScreenData initial = AppScreenData.fromMediaQuery(media);

    if (!clampSystemTextScale) {
      return _AppScreenInherited(data: initial, child: child);
    }

    final TextScaler normalizedScaler =
        initial.clampedTextScaler(media.textScaler);
    final MediaQueryData normalizedMedia = media.copyWith(
      textScaler: normalizedScaler,
    );
    final AppScreenData normalizedData =
        AppScreenData.fromMediaQuery(normalizedMedia);

    Widget scopedChild = _AppScreenInherited(
      data: normalizedData,
      child: child,
    );

    if (normalizedData.sheetMaxWidth.isFinite) {
      final ThemeData? maybeTheme =
          context.findAncestorWidgetOfExactType<Theme>()?.data;
      if (maybeTheme != null) {
        scopedChild = Theme(
          data: maybeTheme.copyWith(
            bottomSheetTheme: maybeTheme.bottomSheetTheme.copyWith(
              constraints: BoxConstraints(
                maxWidth: normalizedData.sheetMaxWidth,
              ),
            ),
          ),
          child: scopedChild,
        );
      }
    }

    return MediaQuery(
      data: normalizedMedia,
      child: scopedChild,
    );
  }
}

class _AppScreenInherited extends InheritedWidget {
  const _AppScreenInherited({
    required this.data,
    required super.child,
  });

  final AppScreenData data;

  @override
  bool updateShouldNotify(_AppScreenInherited oldWidget) =>
      data != oldWidget.data;
}
