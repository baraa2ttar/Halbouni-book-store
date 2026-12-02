import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import '../../../../Home/domain/entities/product_entity.dart';
import '../../../../Home/domain/repos/home_repo.dart';
import '../../../../../core/constant/app_strings.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../domain/entities/cart_validation_result.dart';
import '../../../domain/repos/cart_repo.dart';

part 'cart_state.dart';

class CartCubit extends Cubit<CartState> {
  final CartRepo _cartRepo;
  final HomeRepo _homeRepo;

  /// In-memory stock per product id. Hive never stores stock; this is filled
  /// when a product is added and refreshed by [revalidateCart].
  final Map<String, int> _stockByProductId = {};

  bool _revalidationInProgress = false;

  CartCubit(this._cartRepo, this._homeRepo) : super(const CartInitial());

  /// Clears in-memory user data (stock cache and validation flags) when the
  /// account is deleted. The Hive box itself is cleared by [CartRepo].
  void reset() {
    _stockByProductId.clear();
    _revalidationInProgress = false;
    emit(const CartInitial());
  }

  /// Maximum units allowed on a single cart line. The server accepts 1..20,
  /// and we never allow more than the stock we know about.
  int quantityLimit(String productId) {
    final stock = _stockByProductId[productId];
    if (stock == null) return 20;
    return stock.clamp(0, 20);
  }

  Future<void> loadCart() async {
    final previous = state is CartLoaded ? state as CartLoaded : null;
    emit(const CartLoading());
    final result = await _cartRepo.fetchCartItems();
    await result.fold(
      (failure) async => emit(CartFailure(failure.message)),
      (items) async => emit(
        CartLoaded(
          items,
          stockByProductId: Map.unmodifiable(_stockByProductId),
          pendingValidation: previous?.pendingValidation,
          hasValidated: previous?.hasValidated ?? false,
          validationError: previous?.validationError,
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

  /// Fetches the cart's products in one query and reconciles every line.
  ///
  /// Fails closed: if the fetch fails, the cart is kept but marked unvalidated
  /// with a friendly error, so the customer cannot place an order until a
  /// later revalidation succeeds.
  Future<void> revalidateCart() async {
    if (_revalidationInProgress) return;

    var currentState = state;
    if (currentState is! CartLoaded) {
      await _ensureLoaded();
      currentState = state;
    }
    if (currentState is! CartLoaded) return;

    final ids = currentState.items.map((item) => item.id).toList();
    if (ids.isEmpty) {
      _stockByProductId.clear();
      emit(
        currentState.copyWith(
          stockByProductId: const {},
          hasValidated: true,
          isRevalidating: false,
          clearPendingValidation: true,
          clearValidationError: true,
        ),
      );
      return;
    }

    _revalidationInProgress = true;
    _stockByProductId.removeWhere((id, _) => !ids.contains(id));

    try {
      emit(
        currentState.copyWith(
          stockByProductId: Map.unmodifiable(_stockByProductId),
          isRevalidating: true,
          clearValidationError: true,
        ),
      );

      final result = await _homeRepo.fetchProductsByIds(ids);
      List<ProductEntity>? products;
      result.fold(
        (_) {},
        (fetched) {
          products = fetched;
        },
      );

      if (products == null) {
        emit(
          currentState.copyWith(
            stockByProductId: Map.unmodifiable(_stockByProductId),
            isRevalidating: false,
            hasValidated: false,
            validationError: AppStrings.cartValidationFailed,
          ),
        );
        return;
      }

      final byId = {for (final product in products!) product.id: product};
      final updatedItems = <CartItemModel>[];
      final removedNames = <String>[];
      final priceChangedNames = <String>[];
      final stockReducedNames = <String>[];
      var writeFailed = false;

      for (final item in currentState.items) {
        final product = byId[item.id];

        if (product == null || !product.isActive || product.stockQuantity <= 0) {
          removedNames.add(item.name);
          _stockByProductId.remove(item.id);
          final removeResult = await _cartRepo.removeFromCart(item.id);
          if (removeResult.isLeft()) writeFailed = true;
          continue;
        }

        _stockByProductId[item.id] = product.stockQuantity;

        var updated = item;
        final priceChanged = updated.price != product.price;
        if (priceChanged) {
          updated = updated.copyWith(price: product.price);
        }

        final limit = product.stockQuantity.clamp(0, 20);
        final stockReduced = updated.quantity > limit;
        if (stockReduced) {
          updated = updated.copyWith(quantity: limit);
        }

        if (priceChanged || stockReduced) {
          final updateResult = await _cartRepo.updateItem(updated);
          if (updateResult.isLeft()) writeFailed = true;
        }

        updatedItems.add(updated);
        if (priceChanged) priceChangedNames.add(item.name);
        if (stockReduced) stockReducedNames.add(item.name);
      }

      if (writeFailed) {
        emit(
          currentState.copyWith(
            stockByProductId: Map.unmodifiable(_stockByProductId),
            isRevalidating: false,
            hasValidated: false,
            validationError: AppStrings.cartValidationFailed,
          ),
        );
        return;
      }

      final validation = CartValidationResult(
        removedNames: removedNames,
        priceChangedNames: priceChangedNames,
        stockReducedNames: stockReducedNames,
      );

      emit(
        CartLoaded(
          updatedItems,
          stockByProductId: Map.unmodifiable(_stockByProductId),
          pendingValidation: validation.anyChanges ? validation : null,
          hasValidated: true,
        ),
      );
    } finally {
      _revalidationInProgress = false;
    }
  }

  /// Clears the "review your changes" gate after the customer taps
  /// "I've reviewed".
  void acknowledgeValidation() {
    final currentState = state;
    if (currentState is! CartLoaded ||
        currentState.pendingValidation == null) {
      return;
    }
    emit(currentState.copyWith(clearPendingValidation: true));
  }

  /// Loads the cart when the cubit hasn't been loaded yet (e.g. addItem /
  /// changeQuantity called before loadCart completed).
  Future<void> _ensureLoaded() async {
    emit(const CartLoading());
    final result = await _cartRepo.fetchCartItems();
    await result.fold(
      (failure) async => emit(CartFailure(failure.message)),
      (items) async => emit(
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
