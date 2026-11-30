part of 'checkout_cubit.dart';

sealed class CheckoutState extends Equatable {
  const CheckoutState({this.profile});

  /// Loaded at most once when checkout opens; null when unavailable.
  final ProfileEntity? profile;

  @override
  List<Object?> get props => [profile];
}

final class CheckoutInitial extends CheckoutState {
  const CheckoutInitial({super.profile});
}

/// Loading the delivery fee (and, on first open, the profile).
final class CheckoutLoading extends CheckoutState {
  const CheckoutLoading({super.profile});
}

final class CheckoutReady extends CheckoutState {
  const CheckoutReady({
    required this.deliveryFee,
    super.profile,
  });

  final int deliveryFee;

  @override
  List<Object?> get props => [profile, deliveryFee];
}

final class CheckoutFeeFailure extends CheckoutState {
  const CheckoutFeeFailure(this.message, {super.profile});

  final String message;

  @override
  List<Object?> get props => [profile, message];
}

final class CheckoutSubmitting extends CheckoutState {
  const CheckoutSubmitting({
    required this.deliveryFee,
    super.profile,
  });

  final int deliveryFee;

  @override
  List<Object?> get props => [profile, deliveryFee];
}

final class CheckoutSuccess extends CheckoutState {
  const CheckoutSuccess(this.order, {this.warning, super.profile});

  final OrderEntity order;

  /// Set when the order was placed but the local cart could not be cleared.
  final String? warning;

  @override
  List<Object?> get props => [profile, order, warning];
}

final class CheckoutFailure extends CheckoutState {
  const CheckoutFailure(
    this.failure, {
    this.deliveryFee,
    super.profile,
  });

  final OrderFailure failure;
  final int? deliveryFee;

  @override
  List<Object?> get props => [profile, failure, deliveryFee];
}
