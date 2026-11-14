import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../../data/models/cart_item_model.dart';

abstract class CartRepo {
  Future<Either<Failure, List<CartItemModel>>> fetchCartItems();

  Future<Either<Failure, void>> addToCart(CartItemModel item);

  Future<Either<Failure, void>> removeFromCart(String productId);

  Future<Either<Failure, void>> updateQuantity(
    String productId,
    int quantity,
  );

  /// Replaces a cart line in place (used when a revalidation refreshes the
  /// price and/or clamps the quantity).
  Future<Either<Failure, void>> updateItem(CartItemModel item);

  Future<Either<Failure, void>> clearCart();
}
