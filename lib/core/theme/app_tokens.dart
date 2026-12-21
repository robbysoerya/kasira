import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Strict 4/8pt spacing scale used across layouts, sheets, and grouped lists.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Consistent corner radius scale.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double pill = 999;

  static final BorderRadius smAll = BorderRadius.circular(sm);
  static final BorderRadius mdAll = BorderRadius.circular(md);
  static final BorderRadius lgAll = BorderRadius.circular(lg);
  static final BorderRadius xlAll = BorderRadius.circular(xl);
  static final BorderRadius pillAll = BorderRadius.circular(pill);
}

/// Subtle elevation reserved strictly for floating checkout bars & sheets.
abstract final class AppShadows {
  static const List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(
      color: Color(0x220A0A0B),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x0D0A0A0B),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> tile = <BoxShadow>[
    BoxShadow(
      color: Color(0x080A0A0B),
      blurRadius: 6,
      offset: Offset(0, 1),
    ),
  ];
}

/// Swiss typographic hierarchy with tabular numerals on all monetary figures.
abstract final class AppTypography {
  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const TextStyle tabularDigits = TextStyle(
    fontFeatures: tabularFeatures,
  );

  static const TextStyle heroAmount = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.9,
    height: 1.12,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle displayAmount = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.7,
    height: 1.15,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle headline = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  static const TextStyle title = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textSecondary,
  );

  static const TextStyle micro = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  static const TextStyle price = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.2,
    height: 1.25,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle priceLarge = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    height: 1.2,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle mono = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    fontFamily: 'monospace',
    color: AppColors.textSecondary,
  );
}
