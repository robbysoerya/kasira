import 'package:equatable/equatable.dart';

/// Immutable page wrapper returned by SQLite `LIMIT / OFFSET` queries.
///
/// Repositories query `limit + 1` rows and compute [hasMore] accurately without
/// issuing a separate `COUNT(*)` query.
class PaginatedResult<T> extends Equatable {
  const PaginatedResult({
    required this.items,
    required this.hasMore,
  });

  final List<T> items;
  final bool hasMore;

  @override
  List<Object?> get props => <Object?>[items, hasMore];
}
