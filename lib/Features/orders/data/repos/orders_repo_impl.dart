import 'dart:convert';

import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/errors/order_failure.dart';
import 'package:adv/Features/orders/domain/repos/orders_repo.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:adv/core/utils/syrian_phone.dart';
import 'package:dartz/dartz.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrdersRepoImpl implements OrdersRepo {
  OrdersRepoImpl({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<Either<Failure, OrderEntity>> createOrder({
    required List<CartItemModel> items,
    required String customerName,
    required String customerPhone,
    String? deliveryArea,
    String? deliveryAddress,
    String? notes,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return left(OrderFailure(OrderFailure.notAuthenticated));
    }
    if (items.isEmpty) {
      return left(OrderFailure(OrderFailure.emptyCart));
    }

    final name = customerName.trim();
    final address = (deliveryAddress ?? '').trim();
    final normalizedPhone = normalizeSyrianPhone(customerPhone);
    if (name.isEmpty || address.isEmpty || normalizedPhone == null) {
      return left(OrderFailure(OrderFailure.invalidContact));
    }

    String orderId;
    try {
      // Server-side `place_order` validates stock, snapshots prices, applies
      // the delivery fee, and inserts the order + items atomically.
      final result = await _client.rpc(
        'place_order',
        params: {
          'items': [
            for (final item in items)
              {'product_id': item.id, 'quantity': item.quantity},
          ],
          'order_notes': _nullIfEmpty(notes),
          'customer_name': name,
          'customer_phone': normalizedPhone,
          'delivery_area': _nullIfEmpty(deliveryArea),
          'delivery_address': address,
        },
      );
      orderId = result is String ? result : result?.toString() ?? '';
    } on PostgrestException catch (e) {
      return left(OrderFailure.fromMessage(_rpcErrorMessage(e)));
    } catch (_) {
      return left(OrderFailure(OrderFailure.unknown));
    }

    if (orderId.isEmpty) {
      return left(OrderFailure(OrderFailure.unknown));
    }

    // The order already exists; a failure here must not make the customer
    // place it again. In the normal path the server numbers are returned.
    try {
      final row = await _client
          .from('orders')
          .select('*, order_items(*)')
          .eq('id', orderId)
          .maybeSingle();
      if (row != null) {
        return right(OrderEntity.fromJson(row));
      }
    } catch (_) {
      // Fall through to the minimal entity below.
    }

    return right(
      OrderEntity(
        id: orderId,
        userId: user.id,
        total: 0,
        status: 'pending',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<Either<Failure, int>> getDeliveryFee() async {
    try {
      final value = await _client.rpc('get_delivery_fee');
      if (value is num) return right(value.round());
      return right(int.tryParse(value?.toString() ?? '') ?? 0);
    } catch (_) {
      return left(ServerFailure(AppStrings.deliveryFeeLoadFailed));
    }
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getMyOrders() async {
    try {
      final data = await _client
          .from('orders')
          .select('*, order_items(*)')
          .order('created_at', ascending: false);
      final orders = (data as List)
          .map((row) => OrderEntity.fromJson(
                Map<String, dynamic>.from(row as Map),
              ))
          .toList();
      return right(orders);
    } catch (_) {
      return left(ServerFailure(AppStrings.friendlyError));
    }
  }

  @override
  Future<Either<Failure, OrderEntity>> getOrderById(String id) async {
    try {
      final row = await _client
          .from('orders')
          .select('*, order_items(*)')
          .eq('id', id)
          .maybeSingle();
      if (row == null) {
        return left(ServerFailure(AppStrings.orderNotFound));
      }
      return right(OrderEntity.fromJson(row));
    } catch (_) {
      return left(ServerFailure(AppStrings.friendlyError));
    }
  }

  static String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Postgrest surfaces RPC `raise exception` payloads as a JSON string inside
  /// `message` — unwrap it so the stable code prefix can be parsed.
  static String _rpcErrorMessage(PostgrestException e) {
    final raw = e.message.trim();
    if (raw.isEmpty) return '';
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final message = decoded['message'];
        if (message is String && message.isNotEmpty) return message;
      }
    } catch (_) {
      // Not JSON — use the raw message as-is.
    }
    return raw;
  }
}
