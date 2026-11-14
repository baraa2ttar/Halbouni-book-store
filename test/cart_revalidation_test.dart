import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/cart/presentation/manager/cart_cubit/cart_cubit.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_repos.dart';

CartItemModel _item(
  String id, {
  int quantity = 2,
  double price = 10,
}) {
  return CartItemModel(
    id: id,
    name: 'Book $id',
    price: price,
    imageUrl: '',
    quantity: quantity,
  );
}

ProductEntity _product(
  String id, {
  int stock = 5,
  double price = 10,
  bool active = true,
}) {
  return ProductEntity(
    id: id,
    name: 'Book $id',
    price: price,
    imageUrl: '',
    categoryId: 'c',
    categoryName: 'Cat',
    isFeatured: false,
    stockQuantity: stock,
    isActive: active,
  );
}

Future<CartCubit> _loadedCubit(
  FakeCartRepo cartRepo,
  FakeHomeRepo homeRepo,
) async {
  final cubit = CartCubit(cartRepo, homeRepo);
  await cubit.loadCart();
  return cubit;
}

CartLoaded _loaded(CartCubit cubit) => cubit.state as CartLoaded;

void main() {
  group('CartCubit.revalidateCart', () {
    test('updates a changed price and records the product name', () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final homeRepo = FakeHomeRepo(
        products: [_product('p1', price: 12)],
      );
      final cubit = await _loadedCubit(cartRepo, homeRepo);

      await cubit.revalidateCart();

      final state = _loaded(cubit);
      expect(state.items.single.price, 12);
      expect(cartRepo.items.single.price, 12);
      expect(state.pendingValidation?.priceChangedNames, ['Book p1']);
      expect(state.pendingValidation?.anyChanges, isTrue);
      expect(state.hasValidated, isTrue);
      expect(state.canPlaceOrder, isFalse);
      await cubit.close();
    });

    test('clamps a quantity above the available stock', () async {
      final cartRepo = FakeCartRepo([_item('p1', quantity: 5)]);
      final homeRepo = FakeHomeRepo(products: [_product('p1', stock: 2)]);
      final cubit = await _loadedCubit(cartRepo, homeRepo);

      await cubit.revalidateCart();

      final state = _loaded(cubit);
      expect(state.items.single.quantity, 2);
      expect(cartRepo.items.single.quantity, 2);
      expect(state.pendingValidation?.stockReducedNames, ['Book p1']);
      expect(state.pendingValidation?.anyChanges, isTrue);
      expect(state.canPlaceOrder, isFalse);
      await cubit.close();
    });

    test('removes an inactive product', () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final homeRepo = FakeHomeRepo(
        products: [_product('p1', stock: 5, active: false)],
      );
      final cubit = await _loadedCubit(cartRepo, homeRepo);

      await cubit.revalidateCart();

      final state = _loaded(cubit);
      expect(state.items, isEmpty);
      expect(cartRepo.items, isEmpty);
      expect(state.pendingValidation?.removedNames, ['Book p1']);
      expect(state.pendingValidation?.anyChanges, isTrue);
      expect(state.canPlaceOrder, isFalse);
      await cubit.close();
    });

    test('removes a product missing from the result (RLS-hidden)', () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final homeRepo = FakeHomeRepo(products: const []);
      final cubit = await _loadedCubit(cartRepo, homeRepo);

      await cubit.revalidateCart();

      final state = _loaded(cubit);
      expect(state.items, isEmpty);
      expect(cartRepo.items, isEmpty);
      expect(state.pendingValidation?.removedNames, ['Book p1']);
      await cubit.close();
    });

    test('removes an out-of-stock product', () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final homeRepo = FakeHomeRepo(products: [_product('p1', stock: 0)]);
      final cubit = await _loadedCubit(cartRepo, homeRepo);

      await cubit.revalidateCart();

      final state = _loaded(cubit);
      expect(state.items, isEmpty);
      expect(cartRepo.items, isEmpty);
      expect(state.pendingValidation?.removedNames, ['Book p1']);
      await cubit.close();
    });

    test('nothing changed: one in-list query and ordering allowed', () async {
      final cartRepo = FakeCartRepo([
        _item('p1', quantity: 2),
        _item('p2', quantity: 1),
      ]);
      final homeRepo = FakeHomeRepo(
        products: [_product('p1'), _product('p2')],
      );
      final cubit = await _loadedCubit(cartRepo, homeRepo);

      await cubit.revalidateCart();

      final state = _loaded(cubit);
      expect(state.pendingValidation, isNull);
      expect(state.hasValidated, isTrue);
      expect(state.canPlaceOrder, isTrue);
      expect(state.stockByProductId, {'p1': 5, 'p2': 5});
      expect(homeRepo.fetchProductsByIdsCallCount, 1);
      expect(homeRepo.lastRequestedIds, ['p1', 'p2']);
      await cubit.close();
    });

    test('fails closed when the fetch fails, then recovers on retry',
        () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final homeRepo = FakeHomeRepo(
        products: [_product('p1')],
        failFetch: true,
      );
      final cubit = await _loadedCubit(cartRepo, homeRepo);

      await cubit.revalidateCart();

      var state = _loaded(cubit);
      expect(state.items, hasLength(1));
      expect(state.validationError, AppStrings.cartValidationFailed);
      expect(state.hasValidated, isFalse);
      expect(state.isRevalidating, isFalse);
      expect(state.pendingValidation, isNull);
      expect(state.canPlaceOrder, isFalse);

      homeRepo.failFetch = false;
      await cubit.revalidateCart();

      state = _loaded(cubit);
      expect(state.validationError, isNull);
      expect(state.hasValidated, isTrue);
      expect(state.canPlaceOrder, isTrue);
      await cubit.close();
    });

    test('acknowledgeValidation clears the review gate', () async {
      final cartRepo = FakeCartRepo([_item('p1')]);
      final homeRepo = FakeHomeRepo(
        products: [_product('p1', price: 12)],
      );
      final cubit = await _loadedCubit(cartRepo, homeRepo);
      await cubit.revalidateCart();
      expect(_loaded(cubit).canPlaceOrder, isFalse);

      cubit.acknowledgeValidation();

      final state = _loaded(cubit);
      expect(state.pendingValidation, isNull);
      expect(state.hasValidated, isTrue);
      expect(state.canPlaceOrder, isTrue);
      expect(state.items.single.price, 12);
      await cubit.close();
    });
  });
}
