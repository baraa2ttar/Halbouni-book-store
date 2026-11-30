import 'package:equatable/equatable.dart';

import 'order_item_entity.dart';

class OrderEntity extends Equatable {
  const OrderEntity({
    required this.id,
    required this.userId,
    required this.total,
    required this.status,
    required this.createdAt,
    this.customerName,
    this.customerPhone,
    this.deliveryArea,
    this.deliveryAddress,
    this.deliveryFee = 0,
    this.notes,
    this.items = const [],
  });

  final String id;
  final String userId;
  final double total;
  final String status;
  final DateTime createdAt;
  final String? customerName;
  final String? customerPhone;
  final String? deliveryArea;
  final String? deliveryAddress;
  final double deliveryFee;
  final String? notes;
  final List<OrderItemEntity> items;

  /// First 8 characters, uppercase, used as the customer-facing reference.
  String get reference {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return '';
    final short = trimmed.length <= 8 ? trimmed : trimmed.substring(0, 8);
    return short.toUpperCase();
  }

  /// The server's items total. The server owns both `total` and
  /// `delivery_fee`; this is only the difference between them for display.
  double get itemsTotal {
    final value = total - deliveryFee;
    return value < 0 ? 0 : value;
  }

  /// Nullable-safe for old rows that may lack some C1 fields.
  factory OrderEntity.fromJson(Map<String, dynamic> json) {
    final rawItems = json['order_items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((item) => OrderItemEntity.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .toList()
        : <OrderItemEntity>[];

    return OrderEntity(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      total: _asDouble(json['total']),
      status: json['status']?.toString() ?? 'pending',
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
              DateTime.now(),
      customerName: _asString(json['customer_name']),
      customerPhone: _asString(json['customer_phone']),
      deliveryArea: _asString(json['delivery_area']),
      deliveryAddress: _asString(json['delivery_address']),
      deliveryFee: _asDouble(json['delivery_fee']),
      notes: _asString(json['notes']),
      items: items,
    );
  }

  static String? _asString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static double _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        total,
        status,
        createdAt,
        customerName,
        customerPhone,
        deliveryArea,
        deliveryAddress,
        deliveryFee,
        notes,
        items,
      ];
}
