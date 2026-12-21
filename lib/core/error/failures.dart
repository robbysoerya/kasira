import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure([super.message = 'Local database error']);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class DuplicateNameFailure extends Failure {
  const DuplicateNameFailure([super.message = 'Duplicate name']);
}

final class CategoryInUseFailure extends Failure {
  const CategoryInUseFailure(this.productCount)
      : super('Category is in use by products');

  final int productCount;

  @override
  List<Object?> get props => <Object?>[productCount];
}

final class CustomerHasDebtsFailure extends Failure {
  const CustomerHasDebtsFailure(this.debtCount)
      : super('Customer still has debt records');

  final int debtCount;

  @override
  List<Object?> get props => <Object?>[debtCount];
}

final class OfflineFailure extends Failure {
  const OfflineFailure([super.message = 'No internet connection']);
}

final class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

final class BackupFailure extends Failure {
  const BackupFailure(super.message);
}

final class PrinterFailure extends Failure {
  const PrinterFailure(super.message);
}

final class BluetoothPermissionFailure extends Failure {
  const BluetoothPermissionFailure([
    super.message = 'Bluetooth permission denied',
  ]);
}

final class BluetoothUnavailableFailure extends Failure {
  const BluetoothUnavailableFailure([
    super.message = 'Bluetooth is unavailable or off',
  ]);
}
