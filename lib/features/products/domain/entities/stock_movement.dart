import 'package:equatable/equatable.dart';

/// Filter pills for the Products inventory list.
enum ProductStockFilter { all, lowStock, outOfStock }

/// Mode selector inside the Restock / Stock Opname sheet.
enum StockAdjustmentMode { restock, deduct, setExact }

/// Normalized stock movement categories stored in `stock_movements.reason`.
enum StockMovementKind {
  sale,
  restock,
  deduct,
  opname,
  voidRestore,
  manual,
}

/// Encodes and decodes `stock_movements.reason` without requiring a DB schema
/// migration, staying 100% compatible with legacy `'sale'`/`'manual'`/`'adjust'`
/// rows and Web POS v1 backups.
abstract final class StockMovementReasonCodec {
  static String tokenFor(StockMovementKind kind) {
    return switch (kind) {
      StockMovementKind.sale => 'sale',
      StockMovementKind.restock => 'restock',
      StockMovementKind.deduct => 'deduct',
      StockMovementKind.opname => 'opname',
      StockMovementKind.voidRestore => 'void',
      StockMovementKind.manual => 'manual',
    };
  }

  static String encode(StockMovementKind kind, {String note = ''}) {
    final String token = tokenFor(kind);
    final String trimmed = note.trim();
    if (trimmed.isEmpty) return token;
    return '$token: $trimmed';
  }

  static ({StockMovementKind kind, String note}) decode(String rawReason) {
    final String trimmed = rawReason.trim();
    if (trimmed.isEmpty) {
      return (kind: StockMovementKind.manual, note: '');
    }

    final int sepIndex = trimmed.indexOf(':');
    final String head =
        (sepIndex >= 0 ? trimmed.substring(0, sepIndex) : trimmed)
            .trim()
            .toLowerCase();
    final String tail =
        sepIndex >= 0 ? trimmed.substring(sepIndex + 1).trim() : '';

    final StockMovementKind? parsed = switch (head) {
      'sale' => StockMovementKind.sale,
      'restock' => StockMovementKind.restock,
      'deduct' => StockMovementKind.deduct,
      'opname' => StockMovementKind.opname,
      'void' => StockMovementKind.voidRestore,
      'manual' || 'adjust' => StockMovementKind.manual,
      _ => null,
    };

    if (parsed != null) {
      return (kind: parsed, note: tail);
    }

    return (kind: StockMovementKind.manual, note: trimmed);
  }
}

class StockMovementRecord extends Equatable {
  const StockMovementRecord({
    required this.id,
    required this.productId,
    required this.delta,
    required this.rawReason,
    required this.kind,
    required this.note,
    required this.createdAt,
    this.transactionId,
  });

  final int id;
  final int productId;
  final int delta;
  final String rawReason;
  final StockMovementKind kind;
  final String note;
  final DateTime createdAt;
  final int? transactionId;

  @override
  List<Object?> get props => <Object?>[
        id,
        productId,
        delta,
        rawReason,
        kind,
        note,
        createdAt,
        transactionId,
      ];
}

class StockHealthSummary extends Equatable {
  const StockHealthSummary({
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
  });

  final int lowStockCount;
  final int outOfStockCount;

  @override
  List<Object?> get props => <Object?>[lowStockCount, outOfStockCount];
}
