/// Canonical responsive window classes aligned with Material 3 + small phones.
enum AppScreenSizeClass {
  /// Narrow compact phones (`< 360dp`, e.g. 320–359dp or Display Size: Large).
  smallCompact,

  /// Standard & large phones (`360dp – 599dp`).
  compact,

  /// Small tablets, unfolded foldables, and landscape phones (`600dp – 839dp`).
  medium,

  /// Full tablets & counter POS screens (`>= 840dp`).
  expanded,
}

abstract final class AppBreakpoints {
  /// Narrow compact phones (e.g. 320dp–359dp or Android "Display Size: Large").
  static const double smallCompact = 360;
  static const double compact = 600;
  static const double expanded = 840;

  static AppScreenSizeClass classify(double width) {
    if (width < smallCompact) return AppScreenSizeClass.smallCompact;
    if (width < compact) return AppScreenSizeClass.compact;
    if (width < expanded) return AppScreenSizeClass.medium;
    return AppScreenSizeClass.expanded;
  }

  static bool isSmallCompact(double width) => width < smallCompact;
  static bool isCompact(double width) => width < compact;
  static bool isMedium(double width) => width >= compact && width < expanded;
  static bool isExpanded(double width) => width >= expanded;
}
