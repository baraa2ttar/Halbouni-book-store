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

  /// Changes found by the latest revalidation that the customer has not
  /// acknowledged yet.
  final CartValidationResult? pendingValidation;

  /// Whether the latest revalidation succeeded. Starts false, so Place Order
  /// stays disabled until the cart has been checked at least once.
  final bool hasValidated;

  final bool isRevalidating;

  /// Friendly message when revalidation failed (fail closed).
  final String? validationError;

  const CartLoaded(
    this.items, {
    this.stockByProductId = const {},
    this.pendingValidation,
    this.hasValidated = false,
    this.isRevalidating = false,
    this.validationError,
  });

  /// Place Order / Checkout is allowed only after a successful revalidation
  /// and after the customer has reviewed any changes.
  bool get canPlaceOrder =>
      hasValidated &&
      !isRevalidating &&
      validationError == null &&
      pendingValidation?.anyChanges != true;

  CartLoaded copyWith({
    List<CartItemModel>? items,
    Map<String, int>? stockByProductId,
    CartValidationResult? pendingValidation,
    bool clearPendingValidation = false,
    bool? hasValidated,
    bool? isRevalidating,
    String? validationError,
    bool clearValidationError = false,
  }) {
    return CartLoaded(
      items ?? this.items,
      stockByProductId: stockByProductId ?? this.stockByProductId,
      pendingValidation: clearPendingValidation
          ? null
          : (pendingValidation ?? this.pendingValidation),
      hasValidated: hasValidated ?? this.hasValidated,
      isRevalidating: isRevalidating ?? this.isRevalidating,
      validationError: clearValidationError
          ? null
          : (validationError ?? this.validationError),
    );
  }

  @override
  List<Object?> get props => [
        items,
        stockByProductId,
        pendingValidation,
        hasValidated,
        isRevalidating,
        validationError,
      ];
}

final class CartFailure extends CartState {
  final String message;

  const CartFailure(this.message);

  @override
  List<Object?> get props => [message];
}
