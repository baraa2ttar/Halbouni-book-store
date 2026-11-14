import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/Home/presentation/views/widgets/books_action_button.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ProductEntity _product({int stock = 1, bool active = true}) => ProductEntity(
  id: 'p1',
  name: 'Book',
  price: 10,
  imageUrl: '',
  categoryId: 'c',
  categoryName: 'Cat',
  isFeatured: false,
  stockQuantity: stock,
  isActive: active,
);

Widget _pump(ProductEntity product) {
  return MaterialApp(home: Scaffold(body: BooksActionButton(product: product)));
}

TextButton _addToCartButton(WidgetTester tester) {
  return tester.widget<TextButton>(
    find.ancestor(
      of: find.text(AppStrings.addToCart),
      matching: find.byType(TextButton),
    ),
  );
}

void main() {
  group('BooksActionButton', () {
    testWidgets('add-to-cart is enabled for an in-stock product', (
      tester,
    ) async {
      await tester.pumpWidget(_pump(_product(stock: 1)));
      expect(_addToCartButton(tester).onPressed, isNotNull);
    });

    testWidgets('add-to-cart is disabled when stock is zero', (tester) async {
      await tester.pumpWidget(_pump(_product(stock: 0)));
      expect(_addToCartButton(tester).onPressed, isNull);
    });

    testWidgets('add-to-cart is disabled when the product is inactive', (
      tester,
    ) async {
      await tester.pumpWidget(_pump(_product(stock: 5, active: false)));
      expect(_addToCartButton(tester).onPressed, isNull);
    });
  });
}
