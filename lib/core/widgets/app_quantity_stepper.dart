import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Soft-fill tactile pill stepper (`−` [qty] `+`) with crisp white step discs.
class AppQuantityStepper extends StatelessWidget {
  const AppQuantityStepper({
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
    super.key,
    this.onValueTap,
    this.valueColor,
    this.compact = false,
    this.canIncrement = true,
    this.showDeleteAtOne = false,
  });

  final int value;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback? onValueTap;
  final Color? valueColor;
  final bool compact;
  final bool canIncrement;
  final bool showDeleteAtOne;

  @override
  Widget build(BuildContext context) {
    final double buttonSize =
        context.r(compact ? 28 : 32).clamp(24.0, 36.0);
    final bool isDeleteDecrement = showDeleteAtOne && value <= 1;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _StepButton(
            icon: isDeleteDecrement
                ? Icons.delete_outline_rounded
                : Icons.remove_rounded,
            iconColor: isDeleteDecrement ? AppColors.danger : AppColors.ink,
            size: buttonSize,
            onTap: onDecrement,
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onValueTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onValueTap!();
                  },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: context.w(compact ? 26 : 30).clamp(22.0, 34.0),
                minHeight: buttonSize,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Center(
                  child: Text(
                    '$value',
                    textAlign: TextAlign.center,
                    style: AppTypography.tabularDigits.copyWith(
                      fontSize: context.sp(compact ? 13 : 14),
                      fontWeight: FontWeight.w800,
                      color: valueColor ?? AppColors.textPrimary,
                      decoration: onValueTap != null
                          ? TextDecoration.underline
                          : TextDecoration.none,
                      decorationStyle: TextDecorationStyle.dotted,
                      decorationColor: AppColors.borderStrong,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            iconColor: canIncrement ? AppColors.ink : AppColors.textTertiary,
            size: buttonSize,
            onTap: canIncrement ? onIncrement : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.iconColor,
    required this.size,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Material(
      color: enabled
          ? AppColors.surface
          : AppColors.surface.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap!();
              }
            : null,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: 16,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}
