import 'package:equatable/equatable.dart';

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.wholesalePrice,
    required this.stock,
    required this.lowStockThreshold,
    required this.trackStock,
    this.categoryId,
    this.barcode,
  });

  final int id;
  final String name;
  final int? categoryId;
  final int price;
  final int wholesalePrice;
  final int stock;
  final int lowStockThreshold;
  final String? barcode;
  final bool trackStock;

  bool get isOutOfStock => trackStock && stock <= 0;
  bool get isLowStock => trackStock && stock <= lowStockThreshold;

  int effectivePrice({required bool isWholesale}) {
    if (isWholesale && wholesalePrice > 0) {
      return wholesalePrice;
    }
    return price;
  }

  Product copyWith({
    int? id,
    String? name,
    int? categoryId,
    bool clearCategoryId = false,
    int? price,
    int? wholesalePrice,
    int? stock,
    int? lowStockThreshold,
    String? barcode,
    bool clearBarcode = false,
    bool? trackStock,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      price: price ?? this.price,
      wholesalePrice: wholesalePrice ?? this.wholesalePrice,
      stock: stock ?? this.stock,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
      trackStock: trackStock ?? this.trackStock,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        categoryId,
        price,
        wholesalePrice,
        stock,
        lowStockThreshold,
        barcode,
        trackStock,
      ];
}

class ProductInput extends Equatable {
  const ProductInput({
    required this.name,
    required this.price,
    required this.wholesalePrice,
    required this.stock,
    required this.lowStockThreshold,
    required this.trackStock,
    this.categoryId,
    this.barcode,
  });

  final String name;
  final int? categoryId;
  final int price;
  final int wholesalePrice;
  final int stock;
  final int lowStockThreshold;
  final String? barcode;
  final bool trackStock;

  @override
  List<Object?> get props => <Object?>[
        name,
        categoryId,
        price,
        wholesalePrice,
        stock,
        lowStockThreshold,
        barcode,
        trackStock,
      ];
}
