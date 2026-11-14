import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/cart/presentation/manager/cart_cubit/cart_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_repos.dart';

CartItemModel _item(String id, {int quantity = 1, double price = 10}) {
  return CartItemModel(
    id: id,
    name: 'Book $id',
    price: price,
    imageUrl: '',
    quantity: quantity,
  );
}

ProductEntity _product(String id, {int stock = 10}) => ProductEntity(
      id: id,
      name: 'Book $id',
      price: 10,
      imageUrl: '',
      categoryId: 'c',
      categoryName: 'Cat',
      isFeatured: false,
      stockQuantity: stock,
    );

CartLoaded _loaded(CartCubit cubit) => cubit.state as CartLoaded;

void main() {
  group('CartCubit quantity cap', () {
    test('adding beyond the known stock stops at that stock', () async {
      final cubit = CartCubit(FakeCartRepo(), FakeHomeRepo());
      final product = _product('p1', stock: 2);

      await cubit.addItem(product);
      await cubit.addItem(product);
      await cubit.addItem(product);

      expect(_loaded(cubit).items.single.quantity, 2);
      expect(cubit.quantityLimit('p1'), 2);
      await cubit.close();
    });

    test('cap equals the known stock when it is below 20', () async {
      final cubit = CartCubit(FakeCartRepo(), FakeHomeRepo());
      final product = _product('p1', stock: 5);

      await cubit.addItem(product);
      for (var i = 0; i < 10; i++) {
        await cubit.changeQuantity('p1', 1);
      }

      expect(_loaded(cubit).items.single.quantity, 5);
      expect(cubit.quantityLimit('p1'), 5);
      await cubit.close();
    });

    test('unknown stock uses the server maximum of 20', () async {
      final cubit = CartCubit(
        FakeCartRepo([_item('p1', quantity: 19)]),
        FakeHomeRepo(),
      );
      await cubit.loadCart();

      expect(_loaded(cubit).stockByProductId, isEmpty);
      expect(cubit.quantityLimit('p1'), 20);

      await cubit.changeQuantity('p1', 1);
      expect(_loaded(cubit).items.single.quantity, 20);

      await cubit.changeQuantity('p1', 1);
      expect(_loaded(cubit).items.single.quantity, 20);

      await cubit.close();
    });

    test('stock above 20 is capped at the server maximum', () async {
      final cubit = CartCubit(FakeCartRepo(), FakeHomeRepo());
      final product = _product('p1', stock: 50);

      await cubit.addItem(product);
      for (var i = 0; i < 30; i++) {
        await cubit.changeQuantity('p1', 1);
      }

      expect(_loaded(cubit).items.single.quantity, 20);
      expect(cubit.quantityLimit('p1'), 20);
      await cubit.close();
    });

    test('does not add an out-of-stock product', () async {
      final cubit = CartCubit(FakeCartRepo(), FakeHomeRepo());

      await cubit.addItem(_product('p1', stock: 0));

      expect(_loaded(cubit).items, isEmpty);
      expect(cubit.quantityLimit('p1'), 0);
      await cubit.close();
    });
  });
}
