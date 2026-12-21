import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/kasira_brand_mark.dart';
import 'navigation_badge_cubit.dart';

/// Adaptive navigation chrome:
/// - Compact (Phone < 600dp): Custom minimal Swiss 5-tab bar (no clunky blobs)
/// - Medium / Expanded (Tablet >= 600dp): 6-item left [NavigationRail]
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  /// Maps 5-item phone bar indices to the 6-branch shell indices:
  /// 0: Cashier, 1: Products(+Categories), 2->3: History, 3->4: Debts, 4->5: Settings
  int _branchToPhoneIndex(int branchIndex) {
    return switch (branchIndex) {
      0 => 0,
      1 || 2 => 1,
      3 => 2,
      4 => 3,
      _ => 4,
    };
  }

  int _phoneToBranchIndex(int phoneIndex) {
    return switch (phoneIndex) {
      0 => 0,
      1 => 1,
      2 => 3,
      3 => 4,
      _ => 5,
    };
  }

  void _goBranch(int branchIndex) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  Widget _badgeIcon(
    IconData icon, {
    required bool showDot,
    Color color = AppColors.danger,
  }) {
    if (!showDot) return Icon(icon);
    return Badge(
      smallSize: 7,
      backgroundColor: color,
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final NavigationBadgeState badges =
        context.watch<NavigationBadgeCubit>().state;
    final bool hasDebts = badges.unpaidDebtCount > 0;
    final bool hasLowStock = badges.lowStockCount > 0;
    final bool needsBackup = badges.needsBackup;

    if (context.isCompact) {
      final int currentPhoneIndex =
          _branchToPhoneIndex(navigationShell.currentIndex);

      return Scaffold(
        backgroundColor: AppColors.background,
        body: navigationShell,
        bottomNavigationBar: _SwissBottomTabBar(
          selectedIndex: currentPhoneIndex,
          onSelected: (int phoneIndex) =>
              _goBranch(_phoneToBranchIndex(phoneIndex)),
          items: <_TabItemData>[
            _TabItemData(
              icon: Icons.point_of_sale_outlined,
              activeIcon: Icons.point_of_sale_rounded,
              label: context.l10n.navCashier,
            ),
            _TabItemData(
              icon: Icons.inventory_2_outlined,
              activeIcon: Icons.inventory_2_rounded,
              label: context.l10n.navProducts,
              showDot: hasLowStock,
              dotColor: AppColors.warning,
            ),
            _TabItemData(
              icon: Icons.receipt_long_outlined,
              activeIcon: Icons.receipt_long_rounded,
              label: context.l10n.navHistory,
            ),
            _TabItemData(
              icon: Icons.account_balance_wallet_outlined,
              activeIcon: Icons.account_balance_wallet_rounded,
              label: context.l10n.navDebts,
              showDot: hasDebts,
            ),
            _TabItemData(
              icon: Icons.settings_outlined,
              activeIcon: Icons.settings_rounded,
              label: context.l10n.navSettings,
              showDot: needsBackup,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: <Widget>[
          SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        selectedIndex: navigationShell.currentIndex,
                        onDestinationSelected: _goBranch,
                        labelType: NavigationRailLabelType.all,
                        minWidth: context.screen.navigationRailWidth,
                        groupAlignment: -0.95,
                        leading: Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.md,
                            bottom: AppSpacing.sm,
                          ),
                          child: Column(
                            children: <Widget>[
                              KasiraBrandMark(
                                size: context.r(42).clamp(38.0, 48.0),
                                borderRadius: AppRadius.md,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'KASIRA',
                                style: AppTypography.micro.copyWith(
                                  color: AppColors.ink,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        destinations: <NavigationRailDestination>[
                          NavigationRailDestination(
                            icon: const Icon(Icons.point_of_sale_outlined),
                            selectedIcon:
                                const Icon(Icons.point_of_sale_rounded),
                            label: Text(context.l10n.navCashier),
                          ),
                          NavigationRailDestination(
                            icon: _badgeIcon(
                              Icons.inventory_2_outlined,
                              showDot: hasLowStock,
                              color: AppColors.warning,
                            ),
                            selectedIcon: _badgeIcon(
                              Icons.inventory_2_rounded,
                              showDot: hasLowStock,
                              color: AppColors.warning,
                            ),
                            label: Text(context.l10n.navProducts),
                          ),
                          NavigationRailDestination(
                            icon: const Icon(Icons.label_outline_rounded),
                            selectedIcon: const Icon(Icons.label_rounded),
                            label: Text(context.l10n.navCategories),
                          ),
                          NavigationRailDestination(
                            icon: const Icon(Icons.receipt_long_outlined),
                            selectedIcon:
                                const Icon(Icons.receipt_long_rounded),
                            label: Text(context.l10n.navHistory),
                          ),
                          NavigationRailDestination(
                            icon: _badgeIcon(
                              Icons.account_balance_wallet_outlined,
                              showDot: hasDebts,
                            ),
                            selectedIcon: _badgeIcon(
                              Icons.account_balance_wallet_rounded,
                              showDot: hasDebts,
                            ),
                            label: Text(context.l10n.navDebts),
                          ),
                          NavigationRailDestination(
                            icon: _badgeIcon(
                              Icons.settings_outlined,
                              showDot: needsBackup,
                            ),
                            selectedIcon: _badgeIcon(
                              Icons.settings_rounded,
                              showDot: needsBackup,
                            ),
                            label: Text(context.l10n.navSettings),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}

class _TabItemData {
  const _TabItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.showDot = false,
    this.dotColor = AppColors.danger,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool showDot;
  final Color dotColor;
}

class _SwissBottomTabBar extends StatelessWidget {
  const _SwissBottomTabBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<_TabItemData> items;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: <Widget>[
                for (int i = 0; i < items.length; i++)
                  Expanded(
                    child: _SwissTabButton(
                      item: items[i],
                      selected: i == selectedIndex,
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwissTabButton extends StatelessWidget {
  const _SwissTabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _TabItemData item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? AppColors.ink : AppColors.textSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Icon(
                  selected ? item.activeIcon : item.icon,
                  size: context.r(22).clamp(20.0, 24.0),
                  color: color,
                ),
                if (item.showDot)
                  Positioned(
                    right: -3,
                    top: -2,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: item.dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: context.sp(10.5),
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: color,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
