import 'package:material_ui/material_ui.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Overflow-safe key-value financial summary row with tabular numerals.
class AppSummaryRow extends StatelessWidget {
  const AppSummaryRow({
    required this.label,
    required this.value,
    super.key,
    this.isEmphasized = false,
    this.labelColor,
    this.valueColor,
    this.valueFontSize,
  });

  final String label;
  final String value;
  final bool isEmphasized;
  final Color? labelColor;
  final Color? valueColor;
  final double? valueFontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: context.sp(isEmphasized ? 14.5 : 13.5),
              fontWeight: isEmphasized ? FontWeight.w700 : FontWeight.w500,
              color: labelColor ??
                  (isEmphasized
                      ? AppColors.textPrimary
                      : AppColors.textSecondary),
            ),
          ),
        ),
        SizedBox(width: context.w(AppSpacing.sm).clamp(8.0, 14.0)),
        Flexible(
          flex: 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              maxLines: 1,
              textAlign: TextAlign.end,
              style: AppTypography.tabularDigits.copyWith(
                fontSize: context.sp(valueFontSize ?? (isEmphasized ? 16 : 14)),
                fontWeight: isEmphasized ? FontWeight.w800 : FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
