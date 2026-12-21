import 'package:material_ui/material_ui.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Clean borderless grouped surface panel eliminating per-item card clutter.
///
/// Renders children inside a single crisp white container separated by subtle
/// hairline dividers, with an optional uppercase eyebrow title above.
class AppGroupedSection extends StatelessWidget {
  const AppGroupedSection({
    required this.children,
    super.key,
    this.title,
    this.dividerIndent = AppSpacing.md,
  });

  final String? title;
  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.xs,
            ),
            child: Text(
              title!.toUpperCase(),
              style: AppTypography.micro,
            ),
          ),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: const BorderSide(color: AppColors.border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: dividerIndent,
                    color: AppColors.divider,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Native drill-down menu row for Settings and grouped detail navigation.
class AppChevronRow extends StatelessWidget {
  const AppChevronRow({
    required this.label,
    required this.onTap,
    super.key,
    this.value,
    this.statusDotColor,
    this.subtitle,
    this.leadingIcon,
    this.leadingIconColor,
    this.isDestructive = false,
    this.showChevron = true,
  });

  final String label;
  final String? value;
  final String? subtitle;
  final IconData? leadingIcon;
  final Color? leadingIconColor;
  final Color? statusDotColor;
  final bool isDestructive;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    final double iconBoxSize = context.r(30).clamp(26.0, 34.0);
    final Widget rowContent = ConstrainedBox(
      constraints: BoxConstraints(minHeight: context.h(52).clamp(48.0, 58.0)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.w(AppSpacing.md).clamp(12.0, 20.0),
          vertical: context.h(13).clamp(10.0, 15.0),
        ),
        child: Row(
          children: <Widget>[
            if (leadingIcon != null) ...<Widget>[
              Container(
                width: iconBoxSize,
                height: iconBoxSize,
                decoration: BoxDecoration(
                  color: isDestructive
                      ? AppColors.dangerSoft
                      : AppColors.surfaceSecondary,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(
                  leadingIcon,
                  size: context.r(17).clamp(15.0, 20.0),
                  color: leadingIconColor ??
                      (isDestructive ? AppColors.danger : AppColors.ink),
                ),
              ),
              SizedBox(width: context.w(12).clamp(10.0, 14.0)),
            ],
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: context.sp(14),
                      fontWeight:
                          isDestructive ? FontWeight.w600 : FontWeight.w500,
                      color: isDestructive
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        fontSize: context.sp(12),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null || statusDotColor != null) ...<Widget>[
              SizedBox(width: context.w(AppSpacing.sm).clamp(8.0, 14.0)),
              Flexible(
                flex: 2,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    if (statusDotColor != null) ...<Widget>[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusDotColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (value != null)
                      Flexible(
                        child: Text(
                          value!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AppTypography.bodyMuted.copyWith(
                            fontSize: context.sp(13),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (showChevron) ...<Widget>[
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textTertiary,
              ),
            ],
          ],
        ),
      ),
    );

    return InkWell(
      onTap: onTap,
      child: enabled ? rowContent : Opacity(opacity: 0.45, child: rowContent),
    );
  }
}
