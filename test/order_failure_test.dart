import 'dart:convert';

import 'package:adv/Features/orders/domain/errors/order_failure.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderFailure.fromMessage', () {
    test('parses a plain code', () {
      final failure = OrderFailure.fromMessage('INVALID_CONTACT');
      expect(failure.code, OrderFailure.invalidContact);
      expect(failure.message, AppStrings.invalidContact);
    });

    test('parses a code with an id', () {
      final failure = OrderFailure.fromMessage('PRODUCT_UNAVAILABLE:abc-123');
      expect(failure.code, OrderFailure.productUnavailable);
      expect(failure.productId, 'abc-123');
      expect(failure.available, isNull);
    });

    test('parses out of stock with the available quantity', () {
      final failure = OrderFailure.fromMessage('OUT_OF_STOCK:p-9:2');
      expect(failure.code, OrderFailure.outOfStock);
      expect(failure.productId, 'p-9');
      expect(failure.available, 2);
    });

    test('unwraps the JSON form returned by PostgREST', () {
      final raw = jsonEncode({
        'code': 'P0001',
        'message': 'OUT_OF_STOCK:p-9:2',
        'details': null,
        'hint': null,
      });
      final failure = OrderFailure.fromMessage(raw);
      expect(failure.code, OrderFailure.outOfStock);
      expect(failure.productId, 'p-9');
      expect(failure.available, 2);
    });

    test('maps unknown messages to generic friendly text', () {
      const raw = 'permission denied for table orders';
      final failure = OrderFailure.fromMessage(raw);
      expect(failure.code, OrderFailure.unknown);
      expect(failure.message, AppStrings.friendlyError);
      expect(failure.message, isNot(contains(raw)));
    });

    test('parses the remaining stable codes', () {
      expect(
        OrderFailure.fromMessage('NOT_AUTHENTICATED').code,
        OrderFailure.notAuthenticated,
      );
      expect(
        OrderFailure.fromMessage('EMPTY_CART').code,
        OrderFailure.emptyCart,
      );
      expect(
        OrderFailure.fromMessage('INVALID_ITEM').code,
        OrderFailure.invalidItem,
      );
    });

    test('malformed coded messages fall back to unknown', () {
      expect(
        OrderFailure.fromMessage('PRODUCT_UNAVAILABLE:').code,
        OrderFailure.unknown,
      );
      expect(
        OrderFailure.fromMessage('OUT_OF_STOCK:p-9').code,
        OrderFailure.unknown,
      );
      expect(
        OrderFailure.fromMessage('OUT_OF_STOCK:p-9:abc').code,
        OrderFailure.unknown,
      );
    });
  });
}
