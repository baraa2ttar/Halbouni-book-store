import 'dart:async';

import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/errors/order_failure.dart';
import 'package:adv/Features/orders/presentation/manager/checkout_cubit/checkout_cubit.dart';
import 'package:adv/Features/profile/domain/entities/profile_entity.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_repos.dart';

String _longText(int length) => List.filled(length, 'a').join();

CartItemModel _item(String id, {int quantity = 1}) => CartItemModel(
  id: id,
  name: 'Book $id',
  price: 10,
  imageUrl: '',
  quantity: quantity,
);

OrderEntity _order({String id = 'order-123456789'}) => OrderEntity(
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
  group('CheckoutCubit success path', () {
    test(
      'clears the cart, saves contact, and keeps server order numbers',
      () async {
        final order = _order();
        final cartRepo = FakeCartRepo([_item('p1', quantity: 2)]);
        final profileRepo = FakeProfileRepo(
          profile: const ProfileEntity(
            id: 'user-1',
            email: 'customer@example.com',
          ),
        );
        final ordersRepo = FakeOrdersRepo(
          deliveryFee: 20,
          createResult: right(order),
        );
        final cubit = CheckoutCubit(ordersRepo, cartRepo, profileRepo);

        await cubit.initialize();
        expect(cubit.state, isA<CheckoutReady>());
        expect((cubit.state as CheckoutReady).deliveryFee, 20);

        await cubit.placeOrder(
          items: List.of(cartRepo.items),
          fullName: ' Ali ',
          phone: '+963 912 345 678',
          deliveryArea: '  ',
          deliveryAddress: ' Street 1 ',
          notes: ' ',
        );

        final state = cubit.state;
        expect(state, isA<CheckoutSuccess>());
        expect((state as CheckoutSuccess).order, order);
        expect(cartRepo.items, isEmpty);
        expect(ordersRepo.lastCustomerName, 'Ali');
        expect(ordersRepo.lastCustomerPhone, '0912345678');
        expect(ordersRepo.lastDeliveryArea, isNull);
        expect(ordersRepo.lastDeliveryAddress, 'Street 1');
        expect(ordersRepo.lastNotes, isNull);
        expect(profileRepo.saveContactCallCount, 1);
        expect(profileRepo.lastPhone, '0912345678');
        await cubit.close();
      },
    );

    test('ignores a contact-save failure after a successful order', () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final profileRepo = FakeProfileRepo(
        saveFailure: ServerFailure('profile write failed'),
      );
      final ordersRepo = FakeOrdersRepo(
        deliveryFee: 0,
        createResult: right(_order()),
      );
      final cubit = CheckoutCubit(ordersRepo, cartRepo, profileRepo);

      await cubit.initialize();
      await cubit.placeOrder(
        items: List.of(cartRepo.items),
        fullName: 'Ali',
        phone: '0912345678',
        deliveryAddress: 'Street 1',
      );

      expect(cubit.state, isA<CheckoutSuccess>());
      expect(cartRepo.items, isEmpty);
      await cubit.close();
    });

    test('keeps the double-submit guard', () async {
      final completer = Completer<Either<Failure, OrderEntity>>();
      final cartRepo = FakeCartRepo([_item('p1')]);
      final ordersRepo = FakeOrdersRepo(
        deliveryFee: 0,
        pendingCreate: completer,
      );
      final cubit = CheckoutCubit(ordersRepo, cartRepo, FakeProfileRepo());

      await cubit.initialize();
      final first = cubit.placeOrder(
        items: List.of(cartRepo.items),
        fullName: 'Ali',
        phone: '0912345678',
        deliveryAddress: 'Street 1',
      );
      final second = cubit.placeOrder(
        items: List.of(cartRepo.items),
        fullName: 'Ali',
        phone: '0912345678',
        deliveryAddress: 'Street 1',
      );

      expect(ordersRepo.createOrderCallCount, 1);
      completer.complete(right(_order()));
      await first;
      await second;

      expect(cubit.state, isA<CheckoutSuccess>());
      await cubit.close();
    });
  });

  group('CheckoutCubit place_order failures', () {
    final failures = <OrderFailure>[
      OrderFailure(OrderFailure.notAuthenticated),
      OrderFailure(OrderFailure.emptyCart),
      OrderFailure(OrderFailure.invalidItem),
      OrderFailure(OrderFailure.invalidContact),
      OrderFailure(OrderFailure.productUnavailable, productId: 'p1'),
      OrderFailure(OrderFailure.outOfStock, productId: 'p1', available: 2),
      OrderFailure(OrderFailure.unknown),
    ];

    for (final failure in failures) {
      test('propagates ${failure.code} without clearing the cart', () async {
        final cartRepo = FakeCartRepo([_item('p1')]);
        final ordersRepo = FakeOrdersRepo(
          deliveryFee: 10,
          createResult: left(failure),
        );
        final cubit = CheckoutCubit(ordersRepo, cartRepo, FakeProfileRepo());

        await cubit.initialize();
        await cubit.placeOrder(
          items: List.of(cartRepo.items),
          fullName: 'Ali',
          phone: '0912345678',
          deliveryAddress: 'Street 1',
        );

        final state = cubit.state;
        expect(state, isA<CheckoutFailure>());
        expect((state as CheckoutFailure).failure.code, failure.code);
        expect((state).failure.productId, failure.productId);
        expect((state).failure.available, failure.available);
        expect(cartRepo.items, isNotEmpty);
        await cubit.close();
      });
    }

    test(
      'rejects missing or over-long contact fields before the server',
      () async {
        final invalidContacts = [
          (name: '', phone: '0912345678', area: '', address: 'Street 1'),
          (
            name: _longText(101),
            phone: '0912345678',
            area: '',
            address: 'Street 1',
          ),
          (
            name: 'Ali',
            phone: '0912345678',
            area: _longText(101),
            address: 'Street 1',
          ),
          (name: 'Ali', phone: '0912345678', area: '', address: ''),
          (name: 'Ali', phone: '0912345678', area: '', address: _longText(301)),
        ];

        for (final contact in invalidContacts) {
          final cartRepo = FakeCartRepo([_item('p1')]);
          final ordersRepo = FakeOrdersRepo(deliveryFee: 0);
          final cubit = CheckoutCubit(ordersRepo, cartRepo, FakeProfileRepo());
          await cubit.initialize();

          await cubit.placeOrder(
            items: List.of(cartRepo.items),
            fullName: contact.name,
            phone: contact.phone,
            deliveryArea: contact.area,
            deliveryAddress: contact.address,
          );

          expect(ordersRepo.createOrderCallCount, 0);
          expect(
            (cubit.state as CheckoutFailure).failure.code,
            OrderFailure.invalidContact,
          );
          await cubit.close();
        }
      },
    );

    test(
      'rejects an invalid phone locally without calling the server',
      () async {
        final cartRepo = FakeCartRepo([_item('p1')]);
        final ordersRepo = FakeOrdersRepo(deliveryFee: 0);
        final cubit = CheckoutCubit(ordersRepo, cartRepo, FakeProfileRepo());

        await cubit.initialize();
        await cubit.placeOrder(
          items: List.of(cartRepo.items),
          fullName: 'Ali',
          phone: '0111234567',
          deliveryAddress: 'Street 1',
        );

        expect(ordersRepo.createOrderCallCount, 0);
        expect(
          (cubit.state as CheckoutFailure).failure.code,
          OrderFailure.invalidContact,
        );
        await cubit.close();
      },
    );
  });

  group('CheckoutCubit delivery fee', () {
    test('a fee failure disables ordering and can be retried', () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final ordersRepo = FakeOrdersRepo(
        deliveryFeeFailure: ServerFailure('fee unavailable'),
      );
      final cubit = CheckoutCubit(ordersRepo, cartRepo, FakeProfileRepo());

      await cubit.initialize();
      expect(cubit.state, isA<CheckoutFeeFailure>());
      expect(
        (cubit.state as CheckoutFeeFailure).message,
        AppStrings.deliveryFeeLoadFailed,
      );

      await cubit.placeOrder(
        items: List.of(cartRepo.items),
        fullName: 'Ali',
        phone: '0912345678',
        deliveryAddress: 'Street 1',
      );
      expect(ordersRepo.createOrderCallCount, 0);

      ordersRepo.deliveryFeeFailure = null;
      ordersRepo.deliveryFee = 25;
      await cubit.loadDeliveryFee();
      expect(cubit.state, isA<CheckoutReady>());
      expect((cubit.state as CheckoutReady).deliveryFee, 25);
      await cubit.close();
    });

    test('a profile failure does not block the fee or checkout', () async {
      final ordersRepo = FakeOrdersRepo(deliveryFee: 15);
      final cubit = CheckoutCubit(
        ordersRepo,
        FakeCartRepo([_item('p1')]),
        FakeProfileRepo(fetchFailure: ServerFailure('profile down')),
      );

      await cubit.initialize();

      expect(cubit.state, isA<CheckoutReady>());
      expect((cubit.state as CheckoutReady).deliveryFee, 15);
      expect(cubit.state.profile, isNull);
      await cubit.close();
    });
  });
}
