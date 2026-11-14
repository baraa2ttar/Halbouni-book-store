import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import '../../../../Home/domain/entities/product_entity.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../domain/repos/cart_repo.dart';

part 'cart_state.dart';

class CartCubit extends Cubit<CartState> {
  final CartRepo _cartRepo;

  /// In-memory stock per product id. Hive never stores stock; this is filled
  /// when a product is added and refreshed by [revalidateCart].
  final Map<String, int> _stockByProductId = {};

  CartCubit(this._cartRepo) : super(const CartInitial());

  /// Maximum units allowed on a single cart line. The server accepts 1..20,
  /// and we never allow more than the stock we know about.
  int quantityLimit(String productId) {
    final stock = _stockByProductId[productId];
    if (stock == null) return 20;
    return stock.clamp(0, 20);
  }

  Future<void> loadCart() async {
    emit(const CartLoading());
    final result = await _cartRepo.fetchCartItems();
    result.fold(
      (failure) => emit(CartFailure(failure.message)),
      (items) => emit(
        CartLoaded(
          items,
          stockByProductId: Map.unmodifiable(_stockByProductId),
        ),
      ),
    );
  }

  Future<void> addItem(ProductEntity product) async {
    var currentState = state;
    if (currentState is! CartLoaded) {
      await _ensureLoaded();
      currentState = state;
    }
    if (currentState is! CartLoaded) return;

    _stockByProductId[product.id] = product.stockQuantity;
    if (!product.inStock) return;

    final existingIndex =
        currentState.items.indexWhere((item) => item.id == product.id);
    if (existingIndex != -1) {
      await changeQuantity(product.id, 1);
      return;
    }

    final item = CartItemModel.fromProductEntity(product);
    final result = await _cartRepo.addToCart(item);
    await result.fold(
      (failure) async => emit(CartFailure(failure.message)),
      (_) async => loadCart(),
    );
  }

  Future<void> removeItem(String productId) async {
    final result = await _cartRepo.removeFromCart(productId);
    await result.fold(
      (failure) async => emit(CartFailure(failure.message)),
      (_) async => loadCart(),
    );
  }

  Future<void> changeQuantity(String productId, int delta) async {
    var currentState = state;
    if (currentState is! CartLoaded) {
      await _ensureLoaded();
      currentState = state;
    }
    if (currentState is! CartLoaded) return;

    final existingIndex =
        currentState.items.indexWhere((item) => item.id == productId);
    if (existingIndex == -1) return;

    final existing = currentState.items[existingIndex];
    final newQuantity = existing.quantity + delta;

    if (newQuantity <= 0) {
      await removeItem(productId);
      return;
    }

    // The UI disables "+" at the cap; keep the invariant in the cubit too.
    if (newQuantity > quantityLimit(productId)) return;

    final result = await _cartRepo.updateQuantity(productId, newQuantity);
    await result.fold(
      (failure) async => emit(CartFailure(failure.message)),
      (_) async => loadCart(),
    );
  }

  /// Loads the cart when the cubit hasn't been loaded yet (e.g. addItem /
  /// changeQuantity called before loadCart completed).
  Future<void> _ensureLoaded() async {
    emit(const CartLoading());
    final result = await _cartRepo.fetchCartItems();
    result.fold(
      (failure) => emit(CartFailure(failure.message)),
      (items) => emit(
        CartLoaded(
          items,
          stockByProductId: Map.unmodifiable(_stockByProductId),
        ),
      ),
    );
  }

  Future<void> clearCart() async {
    final result = await _cartRepo.clearCart();
    await result.fold(
      (failure) async => emit(CartFailure(failure.message)),
      (_) async => loadCart(),
    );
  }
}
