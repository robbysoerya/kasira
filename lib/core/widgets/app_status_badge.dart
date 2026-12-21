import 'package:material_ui/material_ui.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

enum AppBadgeTone { neutral, primary, success, warning, danger, info }

/// Unified tonal pill badge replacing ad-hoc status chips across screens.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    required this.label,
    super.key,
    this.tone = AppBadgeTone.neutral,
    this.icon,
    this.showDot = false,
    this.compact = false,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;
  final bool showDot;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (tone) {
      AppBadgeTone.neutral => (
          AppColors.surfaceSecondary,
          AppColors.textSecondary,
        ),
      AppBadgeTone.primary => (AppColors.primarySoft, AppColors.primary),
      AppBadgeTone.success => (AppColors.successSoft, AppColors.success),
      AppBadgeTone.warning => (AppColors.warningSoft, AppColors.warning),
      AppBadgeTone.danger => (AppColors.dangerSoft, AppColors.danger),
      AppBadgeTone.info => (AppColors.qrisSoft, AppColors.qris),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.w(compact ? 8 : 10).clamp(6.0, 12.0),
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: fg),
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...<Widget>[
            Icon(
              icon,
              size: context.r(compact ? 12 : 14).clamp(11.0, 16.0),
              color: fg,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: context.sp(compact ? 11 : 12),
                fontWeight: FontWeight.w700,
                height: 1.15,
                fontFeatures: AppTypography.tabularFeatures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
