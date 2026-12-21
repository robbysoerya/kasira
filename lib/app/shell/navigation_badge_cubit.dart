import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/debts/domain/repositories/debt_repository.dart';
import '../../features/products/domain/repositories/product_repository.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';

class NavigationBadgeState extends Equatable {
  const NavigationBadgeState({
    this.unpaidDebtCount = 0,
    this.lowStockCount = 0,
    this.needsBackup = false,
  });

  final int unpaidDebtCount;
  final int lowStockCount;
  final bool needsBackup;

  NavigationBadgeState copyWith({
    int? unpaidDebtCount,
    int? lowStockCount,
    bool? needsBackup,
  }) {
    return NavigationBadgeState(
      unpaidDebtCount: unpaidDebtCount ?? this.unpaidDebtCount,
      lowStockCount: lowStockCount ?? this.lowStockCount,
      needsBackup: needsBackup ?? this.needsBackup,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        unpaidDebtCount,
        lowStockCount,
        needsBackup,
      ];
}

class NavigationBadgeCubit extends Cubit<NavigationBadgeState> {
  NavigationBadgeCubit({
    required DebtRepository debtRepository,
    required ProductRepository productRepository,
    required SettingsRepository settingsRepository,
  }) : super(const NavigationBadgeState()) {
    _debtSub = debtRepository.watchOutstandingDebtCount().listen(
          (int count) => emit(state.copyWith(unpaidDebtCount: count)),
        );
    _lowStockSub = productRepository.watchLowStockCount().listen(
          (int count) => emit(state.copyWith(lowStockCount: count)),
        );
    _backupSub = settingsRepository.watchNeedsBackupReminder().listen(
          (bool needs) => emit(state.copyWith(needsBackup: needs)),
        );
  }

  StreamSubscription<int>? _debtSub;
  StreamSubscription<int>? _lowStockSub;
  StreamSubscription<bool>? _backupSub;

  @override
  Future<void> close() async {
    await _debtSub?.cancel();
    await _lowStockSub?.cancel();
    await _backupSub?.cancel();
    return super.close();
  }
}
