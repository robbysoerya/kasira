import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../constants/app_breakpoints.dart';
import '../responsive/app_screen.dart';

extension BuildContextExtensions on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Reactive responsive screen configuration for the active breakpoint
  /// (`smallCompact`, `compact`, `medium`, or `expanded`).
  AppScreenData get screen => AppScreenScope.of(this);
  AppScreenConfig get screenConfig => screen.config;
  AppScreenSizeClass get sizeClass => screen.sizeClass;

  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;
  bool get isSmallCompact => AppBreakpoints.isSmallCompact(screenWidth);
  bool get isCompact => AppBreakpoints.isCompact(screenWidth);
  bool get isMedium => AppBreakpoints.isMedium(screenWidth);
  bool get isExpanded => AppBreakpoints.isExpanded(screenWidth);

  /// Width-proportional dimension within the active breakpoint (like `.w`).
  double w(num value) => screen.w(value);

  /// Height-proportional dimension within the active breakpoint (like `.h`).
  double h(num value) => screen.h(value);

  /// Uniform min-axis dimension for icons, avatars, and radii (like `.r`).
  double r(num value) => screen.r(value);

  /// Proportionally adapted font size within the active breakpoint (like `.sp`).
  double sp(num value) => screen.sp(value);

  /// Picks a value for the active breakpoint class, cascading to [compact].
  T responsive<T>({
    required T compact,
    T? smallCompact,
    T? medium,
    T? expanded,
  }) =>
      screen.responsiveValue<T>(
        compact: compact,
        smallCompact: smallCompact,
        medium: medium,
        expanded: expanded,
      );
}
