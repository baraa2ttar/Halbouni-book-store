import 'package:equatable/equatable.dart';

/// A snapshot of an ordered line, as stored in `order_items`.
class OrderItemEntity extends Equatable {
  const OrderItemEntity({
    required this.productName,
    required this.quantity,
    required this.price,
    this.productId = '',
  });

  final String productId;
  final String productName;
  final int quantity;
  final double price;

  double get lineTotal => price * quantity;

  /// Nullable-safe for old rows that predate some C1 fields.
  factory OrderItemEntity.fromJson(Map<String, dynamic> json) {
    return OrderItemEntity(
      productId: json['product_id']?.toString() ?? '',
      productName: json['product_name']?.toString() ?? '',
      quantity: _asInt(json['quantity']),
      price: _asDouble(json['price']),
    );
  }

  static int _asInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  List<Object?> get props => [productId, productName, quantity, price];
}
