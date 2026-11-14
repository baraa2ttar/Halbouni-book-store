import 'package:equatable/equatable.dart';

/// Summary of what [CartCubit.revalidateCart] changed in the cart.
class CartValidationResult extends Equatable {
  const CartValidationResult({
    this.removedNames = const [],
    this.priceChangedNames = const [],
    this.stockReducedNames = const [],
  });

  /// Products removed because they disappeared, became inactive, or sold out.
  final List<String> removedNames;

  /// Products whose line price was refreshed from the server.
  final List<String> priceChangedNames;

  /// Products whose quantity was clamped to the available stock.
  final List<String> stockReducedNames;

  bool get anyChanges =>
      removedNames.isNotEmpty ||
      priceChangedNames.isNotEmpty ||
      stockReducedNames.isNotEmpty;

  @override
  List<Object?> get props => [
        removedNames,
        priceChangedNames,
        stockReducedNames,
      ];
}
