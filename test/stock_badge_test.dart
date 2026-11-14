import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/Home/presentation/views/widgets/stock_badge.dart';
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

Widget _pump(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  group('StockBadge', () {
    testWidgets('hidden for an active product with stock', (tester) async {
      await tester.pumpWidget(_pump(StockBadge(product: _product(stock: 1))));
      expect(find.text(AppStrings.outOfStock), findsNothing);
    });

    testWidgets('visible for a product with zero stock', (tester) async {
      await tester.pumpWidget(_pump(StockBadge(product: _product(stock: 0))));
      expect(find.text(AppStrings.outOfStock), findsOneWidget);
    });

    testWidgets('visible for an inactive product even with stock', (
      tester,
    ) async {
      await tester.pumpWidget(
        _pump(StockBadge(product: _product(stock: 5, active: false))),
      );
      expect(find.text(AppStrings.outOfStock), findsOneWidget);
    });
  });
}
