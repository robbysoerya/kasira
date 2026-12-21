import '../../l10n/generated/app_localizations.dart';
import '../error/failures.dart';

extension FailureLocalization on Failure {
  String toLocalizedMessage(AppLocalizations l10n) {
    return switch (this) {
      DatabaseFailure() => l10n.errorDatabase,
      OfflineFailure() => l10n.errorNetworkOffline,
      BluetoothPermissionFailure() => l10n.errorBluetoothPermission,
      BluetoothUnavailableFailure() => l10n.errorBluetoothUnavailable,
      DuplicateNameFailure() => l10n.debtsCustomerNameExists,
      CategoryInUseFailure(:final int productCount) =>
        l10n.categoriesDeleteBlocked(productCount),
      CustomerHasDebtsFailure(:final int debtCount) =>
        l10n.debtsDeleteCustomerBlocked(debtCount),
      ValidationFailure(:final String message) => message,
      AuthFailure(:final String message) => l10n.authSignInFailed(message),
      BackupFailure(:final String message) => l10n.errorGeneric(message),
      PrinterFailure(:final String message) => message,
    };
  }
}
