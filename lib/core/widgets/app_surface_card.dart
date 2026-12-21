import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Clean hairline-bordered surface card used uniformly across the app.
///
/// Supports optional press feedback, active selection highlight, and custom
/// padding/border/background without duplicating [Material]/[InkWell] boilerplate.
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.backgroundColor = AppColors.surface,
    this.borderColor,
    this.borderWidth = 1,
    this.borderRadius = AppRadius.lg,
    this.onTap,
    this.selected = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final Color effectiveBg = selected ? AppColors.primarySoft : backgroundColor;
    final Color effectiveBorder =
        borderColor ?? (selected ? AppColors.primary : AppColors.border);
    final double effectiveWidth = selected ? 1.5 : borderWidth;
    final BorderRadius radius = BorderRadius.circular(borderRadius);

    return Material(
      color: effectiveBg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: effectiveBorder, width: effectiveWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );
  }
}
