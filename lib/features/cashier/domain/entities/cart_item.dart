import 'package:equatable/equatable.dart';

import '../../../printer/domain/entities/printer_device.dart';

class CartItem extends Equatable {
  const CartItem({
    required this.cartItemId,
    required this.productId,
    required this.name,
    required this.price,
    required this.qty,
    this.categoryId,
    this.maxStock,
    this.isCustom = false,
  });

  final String cartItemId;
  final String productId;
  final String name;
  final int price;
  final int qty;
  final int? categoryId;

  /// Null means unlimited stock (trackStock == false or custom item).
  final int? maxStock;
  final bool isCustom;

  int get subtotal => price * qty;

  CartItem copyWith({
    int? qty,
    int? price,
  }) {
    return CartItem(
      cartItemId: cartItemId,
      productId: productId,
      name: name,
      price: price ?? this.price,
      qty: qty ?? this.qty,
      categoryId: categoryId,
      maxStock: maxStock,
      isCustom: isCustom,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'cartItemId': cartItemId,
      'productId': productId,
      'name': name,
      'price': price,
      'qty': qty,
      'categoryId': categoryId,
      'maxStock': maxStock,
      'isCustom': isCustom,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      cartItemId: (json['cartItemId'] as String?) ?? '',
      productId: '${json['productId'] ?? ''}',
      name: (json['name'] as String?) ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      qty: (json['qty'] as num?)?.toInt() ?? 1,
      categoryId: (json['categoryId'] as num?)?.toInt(),
      maxStock: (json['maxStock'] as num?)?.toInt(),
      isCustom: (json['isCustom'] as bool?) ?? false,
    );
  }

  ReceiptLineItem toReceiptLineItem() {
    return ReceiptLineItem(
      productId: productId,
      name: name,
      price: price,
      qty: qty,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        cartItemId,
        productId,
        name,
        price,
        qty,
        categoryId,
        maxStock,
        isCustom,
      ];
}

class HeldCart extends Equatable {
  const HeldCart({
    required this.id,
    required this.note,
    required this.isWholesale,
    required this.items,
    required this.createdAt,
  });

  final String id;
  final String note;
  final bool isWholesale;
  final List<CartItem> items;
  final DateTime createdAt;

  int get total => items.fold<int>(0, (int sum, CartItem i) => sum + i.subtotal);

  @override
  List<Object?> get props => <Object?>[id, note, isWholesale, items, createdAt];
}

class TransactionRecord extends Equatable {
  const TransactionRecord({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.payment,
    required this.change,
    required this.itemCount,
    required this.paymentType,
    this.customerName,
  });

  final int id;
  final DateTime createdAt;
  final int total;
  final int payment;
  final int change;
  final int itemCount;
  final PaymentMethodType paymentType;
  final String? customerName;

  @override
  List<Object?> get props => <Object?>[
        id,
        createdAt,
        total,
        payment,
        change,
        itemCount,
        paymentType,
        customerName,
      ];
}
