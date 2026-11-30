import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:dartz/dartz.dart';

abstract interface class OrdersRepo {
  Future<Either<Failure, OrderEntity>> createOrder({
    required List<CartItemModel> items,
    required String customerName,
    required String customerPhone,
    String? deliveryArea,
    String? deliveryAddress,
    String? notes,
  });

  Future<Either<Failure, int>> getDeliveryFee();

  Future<Either<Failure, List<OrderEntity>>> getMyOrders();

  Future<Either<Failure, OrderEntity>> getOrderById(String id);
}
