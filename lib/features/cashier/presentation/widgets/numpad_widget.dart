import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

/// Frameless Apple-Cash / Stripe-Terminal style tactile calculator keypad.
class CashierNumPad extends StatelessWidget {
  const CashierNumPad({
    required this.onKeyPressed,
    required this.onExactCash,
    required this.onReset,
    required this.resetEnabled,
    super.key,
    this.onClearAll,
    this.showActionRow = true,
  });

  final ValueChanged<String> onKeyPressed;
  final VoidCallback onExactCash;
  final VoidCallback onReset;
  final VoidCallback? onClearAll;
  final bool resetEnabled;
  final bool showActionRow;

  static const List<List<String>> _rows = <List<String>>[
    <String>['7', '8', '9'],
    <String>['4', '5', '6'],
    <String>['1', '2', '3'],
    <String>['000', '0', 'BACK'],
  ];

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final List<String> row in _rows) ...<Widget>[
            Row(
              children: <Widget>[
                for (int i = 0; i < row.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: _FramelessKey(
                      keyValue: row[i],
                      onTap: () => onKeyPressed(row[i]),
                      onLongPress: row[i] == 'BACK' && onClearAll != null
                          ? () {
                              HapticFeedback.mediumImpact();
                              onClearAll!();
                            }
                          : null,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
          ],
          if (showActionRow) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      foregroundColor: AppColors.textSecondary,
                    ),
                    onPressed: resetEnabled ? onReset : null,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: Text(
                      context.l10n.commonReset,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      backgroundColor: AppColors.primarySoft,
                      foregroundColor: AppColors.primaryHover,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    onPressed: onExactCash,
                    icon: const Icon(Icons.payments_outlined, size: 17),
                    label: Text(
                      context.l10n.cashierExactCash,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FramelessKey extends StatelessWidget {
  const _FramelessKey({
    required this.keyValue,
    required this.onTap,
    this.onLongPress,
  });

  final String keyValue;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final bool isBackspace = keyValue == 'BACK';
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        splashColor: AppColors.surfaceSecondary,
        highlightColor: AppColors.surfaceSecondary,
        onLongPress: onLongPress,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          alignment: Alignment.center,
          child: isBackspace
              ? const Icon(
                  Icons.backspace_outlined,
                  size: 21,
                  color: AppColors.danger,
                )
              : Text(
                  keyValue,
                  maxLines: 1,
                  style: AppTypography.tabularDigits.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
        ),
      ),
    );
  }
}
