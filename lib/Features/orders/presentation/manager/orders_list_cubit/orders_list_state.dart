part of 'orders_list_cubit.dart';

sealed class OrdersListState extends Equatable {
  const OrdersListState();

  @override
  List<Object?> get props => [];
}

final class OrdersListInitial extends OrdersListState {
  const OrdersListInitial();
}

final class OrdersListLoading extends OrdersListState {
  const OrdersListLoading();
}

final class OrdersListLoaded extends OrdersListState {
  const OrdersListLoaded(this.orders);

  final List<OrderEntity> orders;

  @override
  List<Object?> get props => [orders];
}

final class OrdersListEmpty extends OrdersListState {
  const OrdersListEmpty();
}

final class OrdersListFailure extends OrdersListState {
  const OrdersListFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
