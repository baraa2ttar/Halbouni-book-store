import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/repos/orders_repo.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'order_detail_state.dart';

class OrderDetailCubit extends Cubit<OrderDetailState> {
  OrderDetailCubit(this._ordersRepo) : super(const OrderDetailInitial());

  final OrdersRepo _ordersRepo;
  String? _orderId;

  Future<void> loadOrder(String id) {
    _orderId = id;
    return _load(showLoading: true);
  }

  /// Pull-to-refresh keeps the current order on screen while fetching.
  Future<void> refresh() => _load(showLoading: false);

  /// Retry after an error reloads the same order with a loading state.
  Future<void> retry() => _load(showLoading: true);

  Future<void> _load({required bool showLoading}) async {
    final id = _orderId;
    if (id == null) return;
    if (showLoading) emit(const OrderDetailLoading());

    final result = await _ordersRepo.getOrderById(id);
    result.fold(
      (failure) => emit(OrderDetailFailure(failure.message)),
      (order) => emit(OrderDetailLoaded(order)),
    );
  }
}
