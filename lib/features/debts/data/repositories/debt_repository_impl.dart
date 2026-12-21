import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../../lan_sync/data/services/hlc_clock.dart';
import '../../../lan_sync/domain/entities/lan_sync_models.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/debt_repository.dart';

class DebtRepositoryImpl implements DebtRepository {
  DebtRepositoryImpl(this._db);

  final AppDatabase _db;

  Customer _toCustomer(CustomerRow row) {
    return Customer(id: row.id, name: row.name, phone: row.phone);
  }

  DebtPaymentRecord _toPayment(DebtPaymentRow row, {String? customerName}) {
    return DebtPaymentRecord(
      id: row.id,
      debtId: row.debtId,
      amount: row.amount,
      note: row.note,
      createdAt: DateTime.parse(row.createdAt),
      customerName: customerName,
    );
  }

  Debt _toDebt(DebtRow row, List<DebtPaymentRecord> payments) {
    return Debt(
      id: row.id,
      customerId: row.customerId,
      transactionId: row.transactionId,
      amount: row.amount,
      paidAmount: row.paidAmount,
      status: DebtStatus.fromDbString(row.status),
      createdAt: DateTime.parse(row.createdAt),
      payments: payments,
    );
  }

  @override
  Stream<List<Customer>> watchCustomers() {
    return (_db.select(_db.customers)
          ..orderBy(<OrderingTerm Function($CustomersTable)>[
            ($CustomersTable t) => OrderingTerm.asc(t.name),
          ]))
        .watch()
        .map(
          (List<CustomerRow> rows) =>
              rows.map(_toCustomer).toList(growable: false),
        );
  }

  CustomerWithDebtSummary _toCustomerSummary(QueryRow row, DateTime now) {
    final Customer customer = Customer(
      id: row.read<int>('id'),
      name: row.read<String>('name'),
      phone: row.read<String>('phone'),
    );
    final int outstanding = row.read<int>('outstanding');
    final int unpaidCount = row.read<int>('unpaid_count');
    final String? oldestIso = row.readNullable<String>('oldest_created_at');
    DebtAgeSeverity severity = DebtAgeSeverity.safe;
    int oldestDays = 0;
    if (oldestIso != null && outstanding > 0) {
      oldestDays =
          now.difference(DateTime.parse(oldestIso)).inDays.clamp(0, 10000);
      if (oldestDays > 30) {
        severity = DebtAgeSeverity.danger;
      } else if (oldestDays > 7) {
        severity = DebtAgeSeverity.warning;
      }
    }
    return CustomerWithDebtSummary(
      customer: customer,
      outstandingAmount: outstanding,
      severity: severity,
      unpaidDebtCount: unpaidCount,
      oldestUnpaidDays: oldestDays,
    );
  }

  @override
  Stream<List<CustomerWithDebtSummary>> watchCustomersWithDebtSummary() {
    // Recompute whenever customers or debts tables change.
    return _db.customSelect(
      '''
      SELECT
        c.id,
        c.name,
        c.phone,
        COALESCE(SUM(CASE WHEN d.status NOT IN ('paid', 'lunas') THEN d.amount - d.paid_amount ELSE 0 END), 0) AS outstanding,
        COUNT(CASE WHEN d.status NOT IN ('paid', 'lunas') AND d.amount > d.paid_amount THEN 1 END) AS unpaid_count,
        MIN(CASE WHEN d.status NOT IN ('paid', 'lunas') THEN d.created_at ELSE NULL END) AS oldest_created_at
      FROM customers c
      LEFT JOIN debts d ON d.customer_id = c.id
      GROUP BY c.id, c.name, c.phone
      ORDER BY outstanding DESC, c.name ASC, c.id ASC
      ''',
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
        _db.customers,
        _db.debts,
      },
    ).watch().map((List<QueryRow> rows) {
      final DateTime now = DateTime.now();
      return rows
          .map((QueryRow row) => _toCustomerSummary(row, now))
          .toList(growable: false);
    });
  }

  @override
  Future<PaginatedResult<CustomerWithDebtSummary>>
      getCustomersWithDebtSummaryPage({
    String searchQuery = '',
    CustomerDebtFilter filter = CustomerDebtFilter.all,
    int limit = AppConstants.defaultPageSize,
    int offset = 0,
  }) async {
    final String trimmed = searchQuery.trim().toLowerCase();
    final List<Variable<Object>> variables = <Variable<Object>>[];
    String whereClause = '';
    if (trimmed.isNotEmpty) {
      final String pattern = '%$trimmed%';
      whereClause = 'WHERE LOWER(c.name) LIKE ? OR LOWER(c.phone) LIKE ?';
      variables
        ..add(Variable.withString(pattern))
        ..add(Variable.withString(pattern));
    }
    final String havingClause = switch (filter) {
      CustomerDebtFilter.active => 'HAVING outstanding > 0',
      CustomerDebtFilter.paid => 'HAVING outstanding = 0',
      CustomerDebtFilter.all => '',
    };
    variables
      ..add(Variable.withInt(limit + 1))
      ..add(Variable.withInt(offset));

    final List<QueryRow> rows = await _db.customSelect(
      '''
      SELECT
        c.id,
        c.name,
        c.phone,
        COALESCE(SUM(CASE WHEN d.status NOT IN ('paid', 'lunas') THEN d.amount - d.paid_amount ELSE 0 END), 0) AS outstanding,
        COUNT(CASE WHEN d.status NOT IN ('paid', 'lunas') AND d.amount > d.paid_amount THEN 1 END) AS unpaid_count,
        MIN(CASE WHEN d.status NOT IN ('paid', 'lunas') THEN d.created_at ELSE NULL END) AS oldest_created_at
      FROM customers c
      LEFT JOIN debts d ON d.customer_id = c.id
      $whereClause
      GROUP BY c.id, c.name, c.phone
      $havingClause
      ORDER BY outstanding DESC, c.name ASC, c.id ASC
      LIMIT ? OFFSET ?
      ''',
      variables: variables,
    ).get();

    final bool hasMore = rows.length > limit;
    final DateTime now = DateTime.now();
    final List<CustomerWithDebtSummary> items = rows
        .take(limit)
        .map((QueryRow row) => _toCustomerSummary(row, now))
        .toList(growable: false);

    return PaginatedResult<CustomerWithDebtSummary>(
      items: items,
      hasMore: hasMore,
    );
  }

  @override
  Future<ReceivablesOverview> getReceivablesOverview() async {
    final QueryRow row = await _db.customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN amount > paid_amount THEN amount - paid_amount ELSE 0 END), 0) AS total_receivables,
        COUNT(DISTINCT CASE WHEN amount > paid_amount THEN customer_id ELSE NULL END) AS active_customers
      FROM debts
      WHERE status NOT IN ('paid', 'lunas')
      ''',
    ).getSingle();

    return ReceivablesOverview(
      totalReceivables: row.read<int>('total_receivables'),
      activeCustomerCount: row.read<int>('active_customers'),
    );
  }

  @override
  Stream<void> watchDebtChanges() {
    return _db
        .tableUpdates(
          TableUpdateQuery.onAllTables(
            <TableInfo<Table, dynamic>>[
              _db.customers,
              _db.debts,
              _db.debtPayments,
            ],
          ),
        )
        .map((_) {});
  }

  @override
  Stream<List<Debt>> watchCustomerDebtsWithPayments(int customerId) {
    return _db
        .customSelect(
          'SELECT id FROM debts WHERE customer_id = ?',
          variables: <Variable<Object>>[Variable.withInt(customerId)],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.debts,
            _db.debtPayments,
          },
        )
        .watch()
        .asyncMap((_) async {
      final List<DebtRow> debtRows = await (_db.select(_db.debts)
            ..where(($DebtsTable t) => t.customerId.equals(customerId))
            ..orderBy(<OrderingTerm Function($DebtsTable)>[
              ($DebtsTable t) => OrderingTerm.desc(t.createdAt),
            ]))
          .get();

      if (debtRows.isEmpty) return const <Debt>[];

      final List<int> debtIds =
          debtRows.map((DebtRow d) => d.id).toList(growable: false);
      final List<DebtPaymentRow> paymentRows =
          await (_db.select(_db.debtPayments)
                ..where(($DebtPaymentsTable t) => t.debtId.isIn(debtIds))
                ..orderBy(<OrderingTerm Function($DebtPaymentsTable)>[
                  ($DebtPaymentsTable t) => OrderingTerm.asc(t.createdAt),
                ]))
              .get();

      final Map<int, List<DebtPaymentRecord>> paymentMap =
          <int, List<DebtPaymentRecord>>{};
      for (final DebtPaymentRow p in paymentRows) {
        paymentMap.putIfAbsent(p.debtId, () => <DebtPaymentRecord>[]).add(
              _toPayment(p),
            );
      }

      return debtRows
          .map(
            (DebtRow d) =>
                _toDebt(d, paymentMap[d.id] ?? const <DebtPaymentRecord>[]),
          )
          .toList(growable: false);
    });
  }

  @override
  Stream<int> watchOutstandingDebtCount() {
    final Expression<int> countExp = _db.debts.id.count();
    final JoinedSelectStatement<$DebtsTable, DebtRow> query =
        _db.selectOnly(_db.debts)
          ..addColumns(<Expression<Object>>[countExp])
          ..where(
            _db.debts.status.isNotIn(const <String>['paid', 'lunas']),
          );
    return query.watchSingle().map((TypedResult row) => row.read(countExp) ?? 0);
  }

  @override
  Future<Result<Customer>> addCustomer({
    required String name,
    String phone = '',
  }) async {
    final String cleanName = name.trim();
    final String cleanPhone = phone.trim();
    if (cleanName.isEmpty) {
      return const ErrorResult<Customer>(
        ValidationFailure('Customer name is required'),
      );
    }

    try {
      final List<CustomerRow> existing = await _db.select(_db.customers).get();
      final bool duplicate = existing.any(
        (CustomerRow c) => c.name.toLowerCase() == cleanName.toLowerCase(),
      );
      if (duplicate) {
        return const ErrorResult<Customer>(DuplicateNameFailure());
      }

      final String syncId = SyncIdGenerator.newId();
      final String hlc = _db.nextHlc();
      late int id;
      await _db.transaction(() async {
        id = await _db.into(_db.customers).insert(
              CustomersCompanion.insert(
                name: cleanName,
                phone: Value<String>(cleanPhone),
                syncId: Value<String>(syncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );
        await _db.recordLocalSyncOp(
          opType: SyncOpType.customerUpsert,
          entitySyncId: syncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'syncId': syncId,
            'name': cleanName,
            'phone': cleanPhone,
          },
        );
      });
      return Success<Customer>(
        Customer(id: id, name: cleanName, phone: cleanPhone),
      );
    } on Object catch (error) {
      return ErrorResult<Customer>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<Customer>> updateCustomer({
    required int id,
    required String name,
    String phone = '',
  }) async {
    final String cleanName = name.trim();
    final String cleanPhone = phone.trim();
    if (cleanName.isEmpty) {
      return const ErrorResult<Customer>(
        ValidationFailure('Customer name is required'),
      );
    }

    try {
      final List<CustomerRow> existing = await _db.select(_db.customers).get();
      final bool duplicate = existing.any(
        (CustomerRow c) =>
            c.id != id && c.name.toLowerCase() == cleanName.toLowerCase(),
      );
      if (duplicate) {
        return const ErrorResult<Customer>(DuplicateNameFailure());
      }

      await _db.transaction(() async {
        final CustomerRow? current = await (_db.select(_db.customers)
              ..where(($CustomersTable t) => t.id.equals(id)))
            .getSingleOrNull();
        if (current == null) return;
        final String syncId =
            current.syncId.isNotEmpty ? current.syncId : SyncIdGenerator.newId();
        final String hlc = _db.nextHlc();

        await (_db.update(_db.customers)
              ..where(($CustomersTable t) => t.id.equals(id)))
            .write(
          CustomersCompanion(
            name: Value<String>(cleanName),
            phone: Value<String>(cleanPhone),
            syncId: Value<String>(syncId),
            hlc: Value<String>(hlc),
            originDeviceId: Value<String>(_db.localDeviceId),
          ),
        );
        await _db.recordLocalSyncOp(
          opType: SyncOpType.customerUpsert,
          entitySyncId: syncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'syncId': syncId,
            'name': cleanName,
            'phone': cleanPhone,
          },
        );
      });
      return Success<Customer>(
        Customer(id: id, name: cleanName, phone: cleanPhone),
      );
    } on Object catch (error) {
      return ErrorResult<Customer>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> deleteCustomer(int id) async {
    try {
      late Result<void> outcome;
      await _db.transaction(() async {
        final Expression<int> countExp = _db.debts.id.count();
        final JoinedSelectStatement<$DebtsTable, DebtRow> query =
            _db.selectOnly(_db.debts)
              ..addColumns(<Expression<Object>>[countExp])
              ..where(_db.debts.customerId.equals(id));
        final int debtCount =
            (await query.getSingle()).read(countExp) ?? 0;

        if (debtCount > 0) {
          outcome = ErrorResult<void>(CustomerHasDebtsFailure(debtCount));
          return;
        }

        final CustomerRow? existing = await (_db.select(_db.customers)
              ..where(($CustomersTable t) => t.id.equals(id)))
            .getSingleOrNull();
        await (_db.delete(_db.customers)
              ..where(($CustomersTable t) => t.id.equals(id)))
            .go();
        if (existing != null && existing.syncId.isNotEmpty) {
          await _db.recordLocalSyncOp(
            opType: SyncOpType.customerDelete,
            entitySyncId: existing.syncId,
            payload: <String, dynamic>{'syncId': existing.syncId},
          );
        }
        outcome = const Success<void>(null);
      });
      return outcome;
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> recordSinglePayment({
    required Debt debt,
    required int amount,
    String note = '',
  }) async {
    if (amount <= 0 || amount > debt.remainingAmount) {
      return const ErrorResult<void>(
        ValidationFailure('Invalid payment amount'),
      );
    }

    try {
      final String nowIso = DateTime.now().toUtc().toIso8601String();
      final String cleanNote =
          note.trim().isEmpty ? 'Bayar Cicilan' : note.trim();
      final String paymentSyncId = SyncIdGenerator.newId();
      final String hlc = _db.nextHlc();
      final int nextPaid = debt.paidAmount + amount;
      final DebtStatus nextStatus =
          nextPaid >= debt.amount ? DebtStatus.paid : DebtStatus.partial;

      await _db.transaction(() async {
        final DebtRow? debtRow = await (_db.select(_db.debts)
              ..where(($DebtsTable t) => t.id.equals(debt.id)))
            .getSingleOrNull();
        await _db.into(_db.debtPayments).insert(
              DebtPaymentsCompanion.insert(
                debtId: debt.id,
                amount: amount,
                note: Value<String>(cleanNote),
                createdAt: nowIso,
                syncId: Value<String>(paymentSyncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );
        await (_db.update(_db.debts)
              ..where(($DebtsTable t) => t.id.equals(debt.id)))
            .write(
          DebtsCompanion(
            paidAmount: Value<int>(nextPaid),
            status: Value<String>(nextStatus.name),
          ),
        );
        if (debtRow != null && debtRow.syncId.isNotEmpty) {
          await _db.recordLocalSyncOp(
            opType: SyncOpType.debtPayment,
            entitySyncId: paymentSyncId,
            hlc: hlc,
            payload: <String, dynamic>{
              'paymentSyncId': paymentSyncId,
              'debtSyncId': debtRow.syncId,
              'amount': amount,
              'note': cleanNote,
              'createdAt': nowIso,
            },
          );
        }
      });
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> recordBulkFifoPayment({
    required List<Debt> unpaidDebts,
    required int amount,
    String note = '',
  }) async {
    final int totalRemaining = unpaidDebts.fold<int>(
      0,
      (int sum, Debt d) => sum + d.remainingAmount,
    );
    if (amount <= 0 || amount > totalRemaining) {
      return const ErrorResult<void>(
        ValidationFailure('Invalid bulk payment amount'),
      );
    }

    try {
      final String nowIso = DateTime.now().toUtc().toIso8601String();
      final List<Debt> oldestFirst = List<Debt>.of(unpaidDebts)
        ..sort((Debt a, Debt b) => a.createdAt.compareTo(b.createdAt));

      await _db.transaction(() async {
        int remainingPayment = amount;
        for (final Debt debt in oldestFirst) {
          if (remainingPayment <= 0) break;
          final int owed = debt.amount - debt.paidAmount;
          if (owed <= 0) continue;

          final int applied = math.min(owed, remainingPayment);
          final String cleanNote =
              note.trim().isEmpty ? 'Bayar Piutang' : note.trim();
          final String paymentSyncId = SyncIdGenerator.newId();
          final String hlc = _db.nextHlc();
          final DebtRow? debtRow = await (_db.select(_db.debts)
                ..where(($DebtsTable t) => t.id.equals(debt.id)))
              .getSingleOrNull();

          await _db.into(_db.debtPayments).insert(
                DebtPaymentsCompanion.insert(
                  debtId: debt.id,
                  amount: applied,
                  note: Value<String>(cleanNote),
                  createdAt: nowIso,
                  syncId: Value<String>(paymentSyncId),
                  hlc: Value<String>(hlc),
                  originDeviceId: Value<String>(_db.localDeviceId),
                ),
              );

          final int nextPaid = debt.paidAmount + applied;
          final DebtStatus nextStatus =
              nextPaid >= debt.amount ? DebtStatus.paid : DebtStatus.partial;

          await (_db.update(_db.debts)
                ..where(($DebtsTable t) => t.id.equals(debt.id)))
              .write(
            DebtsCompanion(
              paidAmount: Value<int>(nextPaid),
              status: Value<String>(nextStatus.name),
            ),
          );

          if (debtRow != null && debtRow.syncId.isNotEmpty) {
            await _db.recordLocalSyncOp(
              opType: SyncOpType.debtPayment,
              entitySyncId: paymentSyncId,
              hlc: hlc,
              payload: <String, dynamic>{
                'paymentSyncId': paymentSyncId,
                'debtSyncId': debtRow.syncId,
                'amount': applied,
                'note': cleanNote,
                'createdAt': nowIso,
              },
            );
          }

          remainingPayment -= applied;
        }
      });
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  (String?, String?) _utcDateBounds(DateTime? startDate, DateTime? endDate) {
    final String? startIso = startDate == null
        ? null
        : DateTime(startDate.year, startDate.month, startDate.day)
            .toUtc()
            .toIso8601String();
    final String? endExclusiveIso = endDate == null
        ? null
        : DateTime(endDate.year, endDate.month, endDate.day + 1)
            .toUtc()
            .toIso8601String();
    return (startIso, endExclusiveIso);
  }

  String _dateWhereClause(
    String column,
    String? startIso,
    String? endExclusiveIso,
    List<Variable<Object>> variables,
  ) {
    final List<String> clauses = <String>[];
    if (startIso != null) {
      clauses.add('$column >= ?');
      variables.add(Variable.withString(startIso));
    }
    if (endExclusiveIso != null) {
      clauses.add('$column < ?');
      variables.add(Variable.withString(endExclusiveIso));
    }
    return clauses.isEmpty ? '1 = 1' : clauses.join(' AND ');
  }

  @override
  Future<List<DebtPaymentRecord>> getResolvedPaymentsInRange({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final (String? startIso, String? endExclusiveIso) =
        _utcDateBounds(startDate, endDate);
    final List<Variable<Object>> variables = <Variable<Object>>[];
    final String where =
        _dateWhereClause('dp.created_at', startIso, endExclusiveIso, variables);

    final List<QueryRow> rows = await _db.customSelect(
      '''
      SELECT
        dp.id,
        dp.debt_id,
        dp.amount,
        dp.note,
        dp.created_at,
        COALESCE(c.name, 'Pelanggan') AS customer_name
      FROM debt_payments dp
      LEFT JOIN debts d ON d.id = dp.debt_id
      LEFT JOIN customers c ON c.id = d.customer_id
      WHERE $where
      ORDER BY dp.created_at DESC, dp.id DESC
      ''',
      variables: variables,
    ).get();

    return rows
        .map(
          (QueryRow row) => DebtPaymentRecord(
            id: row.read<int>('id'),
            debtId: row.read<int>('debt_id'),
            amount: row.read<int>('amount'),
            note: row.read<String>('note'),
            createdAt: DateTime.parse(row.read<String>('created_at')),
            customerName: row.read<String>('customer_name'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<int> getDebtPaymentsTotalInRange({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final (String? startIso, String? endExclusiveIso) =
        _utcDateBounds(startDate, endDate);
    final List<Variable<Object>> variables = <Variable<Object>>[];
    final String where =
        _dateWhereClause('created_at', startIso, endExclusiveIso, variables);

    final QueryRow row = await _db.customSelect(
      'SELECT COALESCE(SUM(amount), 0) AS total_paid FROM debt_payments WHERE $where',
      variables: variables,
    ).getSingle();
    return row.read<int>('total_paid');
  }

  @override
  Future<int> getRemainingDebtInRange({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final (String? startIso, String? endExclusiveIso) =
        _utcDateBounds(startDate, endDate);
    final List<Variable<Object>> variables = <Variable<Object>>[];
    final String where =
        _dateWhereClause('created_at', startIso, endExclusiveIso, variables);

    final QueryRow row = await _db.customSelect(
      '''
      SELECT COALESCE(
        SUM(CASE WHEN amount > paid_amount THEN amount - paid_amount ELSE 0 END),
        0
      ) AS total_remaining
      FROM debts
      WHERE $where
      ''',
      variables: variables,
    ).getSingle();
    return row.read<int>('total_remaining');
  }

  @override
  Future<String?> getCustomerNameByTransactionId(int transactionId) async {
    final DebtRow? debt = await (_db.select(_db.debts)
          ..where(($DebtsTable t) => t.transactionId.equals(transactionId)))
        .getSingleOrNull();
    if (debt == null) return null;
    final CustomerRow? customer = await (_db.select(_db.customers)
          ..where(($CustomersTable t) => t.id.equals(debt.customerId)))
        .getSingleOrNull();
    return customer?.name;
  }
}
