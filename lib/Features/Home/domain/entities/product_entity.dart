import 'package:equatable/equatable.dart';

import 'book_detail_entity.dart';

class ProductEntity extends Equatable {
  final String id;
  final String name;
  final String? description;
  final double price;
  final String imageUrl;
  final String categoryId;
  final String categoryName;
  final bool isFeatured;
  final double? rating;
  final BookDetailEntity? bookDetails;

  /// Available units on hand (from `products.stock_quantity`).
  /// Defaults to 0 when the column is null or missing in the JSON payload.
  final int stockQuantity;

  /// Whether the product is currently sellable (from `products.is_active`).
  /// Defaults to true when the column is missing in the JSON payload.
  final bool isActive;

  const ProductEntity({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.imageUrl,
    required this.categoryId,
    required this.categoryName,
    required this.isFeatured,
    this.rating,
    this.bookDetails,
    this.stockQuantity = 0,
    this.isActive = true,
  });

  /// A product is in stock only when it is active and has at least one unit.
  bool get inStock => isActive && stockQuantity > 0;

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        price,
        imageUrl,
        categoryId,
        categoryName,
        isFeatured,
        rating,
        bookDetails,
        stockQuantity,
        isActive,
      ];
}