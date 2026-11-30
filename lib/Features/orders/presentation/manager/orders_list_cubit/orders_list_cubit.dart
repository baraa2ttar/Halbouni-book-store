import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/repos/orders_repo.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'orders_list_state.dart';

class OrdersListCubit extends Cubit<OrdersListState> {
  OrdersListCubit(this._ordersRepo) : super(const OrdersListInitial());

  final OrdersRepo _ordersRepo;

  Future<void> loadOrders({bool showLoading = true}) async {
    if (showLoading) emit(const OrdersListLoading());

    final result = await _ordersRepo.getMyOrders();
    result.fold(
      (failure) => emit(OrdersListFailure(failure.message)),
      (orders) => orders.isEmpty
          ? emit(const OrdersListEmpty())
          : emit(OrdersListLoaded(orders)),
    );
  }

  /// Pull-to-refresh keeps the current list on screen while fetching.
  Future<void> refresh() => loadOrders(showLoading: false);
}
