part of 'cart_cubit.dart';

@immutable
sealed class CartState extends Equatable {
  const CartState();

  @override
  List<Object?> get props => const [];
}

final class CartInitial extends CartState {
  const CartInitial();
}

final class CartLoading extends CartState {
  const CartLoading();
}

final class CartLoaded extends CartState {
  final List<CartItemModel> items;

  /// Last known stock per product id. Unknown products are absent and use the
  /// server's per-line maximum of 20.
  final Map<String, int> stockByProductId;

  const CartLoaded(
    this.items, {
    this.stockByProductId = const {},
  });

  @override
  List<Object?> get props => [items, stockByProductId];
}

final class CartFailure extends CartState {
  final String message;

  const CartFailure(this.message);

  @override
  List<Object?> get props => [message];
}
