part of 'order_detail_cubit.dart';

sealed class OrderDetailState extends Equatable {
  const OrderDetailState();

  @override
  List<Object?> get props => [];
}

final class OrderDetailInitial extends OrderDetailState {
  const OrderDetailInitial();
}

final class OrderDetailLoading extends OrderDetailState {
  const OrderDetailLoading();
}

final class OrderDetailLoaded extends OrderDetailState {
  const OrderDetailLoaded(this.order);

  final OrderEntity order;

  @override
  List<Object?> get props => [order];
}

final class OrderDetailFailure extends OrderDetailState {
  const OrderDetailFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
