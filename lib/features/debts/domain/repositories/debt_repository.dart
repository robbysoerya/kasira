import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../entities/customer.dart';

abstract interface class DebtRepository {
  Stream<List<Customer>> watchCustomers();
  Stream<List<CustomerWithDebtSummary>> watchCustomersWithDebtSummary();
  Future<PaginatedResult<CustomerWithDebtSummary>>
      getCustomersWithDebtSummaryPage({
    String searchQuery = '',
    CustomerDebtFilter filter = CustomerDebtFilter.all,
    int limit = AppConstants.defaultPageSize,
    int offset = 0,
  });
  Future<ReceivablesOverview> getReceivablesOverview();
  Stream<void> watchDebtChanges();
  Stream<List<Debt>> watchCustomerDebtsWithPayments(int customerId);
  Stream<int> watchOutstandingDebtCount();
  Future<Result<Customer>> addCustomer({
    required String name,
    String phone = '',
  });
  Future<Result<Customer>> updateCustomer({
    required int id,
    required String name,
    String phone = '',
  });
  Future<Result<void>> deleteCustomer(int id);
  Future<Result<void>> recordSinglePayment({
    required Debt debt,
    required int amount,
    String note = '',
  });
  Future<Result<void>> recordBulkFifoPayment({
    required List<Debt> unpaidDebts,
    required int amount,
    String note = '',
  });
  Future<List<DebtPaymentRecord>> getResolvedPaymentsInRange({
    DateTime? startDate,
    DateTime? endDate,
  });
  Future<int> getDebtPaymentsTotalInRange({
    DateTime? startDate,
    DateTime? endDate,
  });
  Future<int> getRemainingDebtInRange({
    DateTime? startDate,
    DateTime? endDate,
  });
  Future<String?> getCustomerNameByTransactionId(int transactionId);
}
