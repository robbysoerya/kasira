import 'package:material_ui/material_ui.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    super.key,
    this.isDestructive = false,
    this.icon,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final bool isDestructive;
  final IconData? icon;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool isDestructive = false,
    IconData? icon,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        isDestructive: isDestructive,
        icon: icon,
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final Color accentColor =
        isDestructive ? AppColors.danger : AppColors.warning;
    final Color softBg =
        isDestructive ? AppColors.dangerSoft : AppColors.warningSoft;

    return AlertDialog(
      contentPadding: EdgeInsets.fromLTRB(
        context.w(24).clamp(18.0, 26.0),
        context.h(24).clamp(18.0, 26.0),
        context.w(24).clamp(18.0, 26.0),
        16,
      ),
      actionsPadding: EdgeInsets.fromLTRB(
        context.w(24).clamp(18.0, 26.0),
        0,
        context.w(24).clamp(18.0, 26.0),
        20,
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: context.screen.dialogMaxWidth.clamp(280.0, 400.0),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: context.r(44).clamp(38.0, 48.0),
                    height: context.r(44).clamp(38.0, 48.0),
                    decoration: BoxDecoration(
                      color: softBg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      icon,
                      color: accentColor,
                      size: context.r(22).clamp(19.0, 24.0),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(
                title,
                style: AppTypography.headline.copyWith(
                  fontSize: context.sp(18),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                style: AppTypography.bodyMuted.copyWith(
                  fontSize: context.sp(13),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          style: isDestructive
              ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
