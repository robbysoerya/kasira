import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../history/domain/entities/history_entry.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../entities/cart_item.dart';

abstract interface class CashierRepository {
  Stream<List<HeldCart>> watchHeldCarts();
  Future<void> saveHeldCart(HeldCart cart);
  Future<void> deleteHeldCart(String id);

  Future<Result<ReceiptData>> createCashCheckout({
    required int total,
    required int payment,
    required int change,
    required List<CartItem> items,
  });

  Future<Result<ReceiptData>> createQrisCheckout({
    required int total,
    required List<CartItem> items,
  });

  Future<Result<ReceiptData>> createDebtCheckout({
    required int total,
    required int downPayment,
    required Customer customer,
    required List<CartItem> items,
  });

  Future<List<TransactionRecord>> getTransactionsInRange({
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<HistoryPeriodSummary> getHistoryPeriodSummary({
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<PaginatedResult<HistoryFeedEntry>> getHistoryFeedPage({
    DateTime? startDate,
    DateTime? endDate,
    HistoryFeedFilter filter = HistoryFeedFilter.all,
    int limit = AppConstants.defaultPageSize,
    int offset = 0,
  });

  Stream<void> watchHistoryChanges();

  Future<TransactionRecord?> getTransactionById(int id);
  Future<List<ReceiptLineItem>> getTransactionItems(int transactionId);
  Future<Map<int, List<ReceiptLineItem>>> getTransactionItemsBatch(
    List<int> transactionIds,
  );
  Future<Map<int, String>> getCustomerNamesByTransactionIds(
    List<int> transactionIds,
  );
  Future<String?> getBestSellerSummary(List<int> transactionIds);
  Future<Result<void>> voidTransaction(int transactionId);
}
