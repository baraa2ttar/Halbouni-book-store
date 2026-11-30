import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/presentation/manager/order_detail_cubit/order_detail_cubit.dart';
import 'package:adv/Features/orders/presentation/manager/orders_list_cubit/orders_list_cubit.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_repos.dart';

OrderEntity _order({String id = 'order-1'}) => OrderEntity(
  id: id,
  userId: 'user-1',
  total: 70,
  status: 'pending',
  createdAt: DateTime(2026, 1, 1),
  customerName: 'Ali',
  customerPhone: '0912345678',
  deliveryAddress: 'Street 1',
  deliveryFee: 20,
);

void main() {
  group('OrdersListCubit', () {
    test('loads the customer orders after a loading state', () async {
      final orders = [_order(), _order(id: 'order-2')];
      final cubit = OrdersListCubit(FakeOrdersRepo(orders: orders));

      final future = cubit.loadOrders();
      expect(cubit.state, isA<OrdersListLoading>());

      await future;

      final state = cubit.state;
      expect(state, isA<OrdersListLoaded>());
      expect((state as OrdersListLoaded).orders, orders);
      await cubit.close();
    });

    test('emits an empty state when there are no orders', () async {
      final cubit = OrdersListCubit(FakeOrdersRepo());

      await cubit.loadOrders();

      expect(cubit.state, isA<OrdersListEmpty>());
      await cubit.close();
    });

    test('surfaces a friendly failure message', () async {
      final cubit = OrdersListCubit(
        FakeOrdersRepo(ordersFailure: ServerFailure(AppStrings.friendlyError)),
      );

      await cubit.loadOrders();

      final state = cubit.state;
      expect(state, isA<OrdersListFailure>());
      expect((state as OrdersListFailure).message, AppStrings.friendlyError);
      await cubit.close();
    });

    test('refresh reloads without dropping the loaded list first', () async {
      final orders = [_order()];
      final cubit = OrdersListCubit(FakeOrdersRepo(orders: orders));
      await cubit.loadOrders();
      expect(cubit.state, isA<OrdersListLoaded>());

      final future = cubit.refresh();
      expect(cubit.state, isA<OrdersListLoaded>());

      await future;
      expect(cubit.state, isA<OrdersListLoaded>());
      await cubit.close();
    });
  });

  group('OrderDetailCubit', () {
    test('loads one order by id', () async {
      final order = _order();
      final repo = FakeOrdersRepo(orderById: order);
      final cubit = OrderDetailCubit(repo);

      final future = cubit.loadOrder(order.id);
      expect(cubit.state, isA<OrderDetailLoading>());

      await future;

      final state = cubit.state;
      expect(state, isA<OrderDetailLoaded>());
      expect((state as OrderDetailLoaded).order, order);
      expect(repo.getOrderByIdCallCount, 1);
      await cubit.close();
    });

    test('surfaces a friendly failure message', () async {
      final cubit = OrderDetailCubit(
        FakeOrdersRepo(
          orderByIdFailure: ServerFailure(AppStrings.orderNotFound),
        ),
      );

      await cubit.loadOrder('missing');

      final state = cubit.state;
      expect(state, isA<OrderDetailFailure>());
      expect((state as OrderDetailFailure).message, AppStrings.orderNotFound);
      await cubit.close();
    });

    test('refresh keeps the loaded order on screen while fetching', () async {
      final order = _order();
      final cubit = OrderDetailCubit(FakeOrdersRepo(orderById: order));
      await cubit.loadOrder(order.id);
      expect(cubit.state, isA<OrderDetailLoaded>());

      final future = cubit.refresh();
      expect(cubit.state, isA<OrderDetailLoaded>());

      await future;
      expect(cubit.state, isA<OrderDetailLoaded>());
      await cubit.close();
    });

    test('retry reloads the same order after a failure', () async {
      final order = _order();
      final repo = FakeOrdersRepo(
        orderByIdFailure: ServerFailure(AppStrings.orderNotFound),
      );
      final cubit = OrderDetailCubit(repo);
      await cubit.loadOrder(order.id);
      expect(cubit.state, isA<OrderDetailFailure>());

      repo.orderByIdFailure = null;
      repo.orderById = order;
      await cubit.retry();

      expect(cubit.state, isA<OrderDetailLoaded>());
      expect(repo.getOrderByIdCallCount, 2);
      await cubit.close();
    });
  });
}
