import 'dart:convert';

import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';

/// A typed `place_order` failure. The server sends a stable code at the start
/// of the exception message; customers only ever see friendly text.
class OrderFailure extends Failure {
  OrderFailure(
    this.code, {
    this.productId,
    this.available,
    String? message,
  }) : super(message ?? _defaultMessage(code));

  final String code;
  final String? productId;
  final int? available;

  static const String notAuthenticated = 'NOT_AUTHENTICATED';
  static const String emptyCart = 'EMPTY_CART';
  static const String invalidItem = 'INVALID_ITEM';
  static const String invalidContact = 'INVALID_CONTACT';
  static const String productUnavailable = 'PRODUCT_UNAVAILABLE';
  static const String outOfStock = 'OUT_OF_STOCK';
  static const String unknown = 'UNKNOWN';

  /// Parses both a plain message and the JSON-wrapped form returned by
  /// PostgREST. Unknown or malformed messages become [unknown].
  factory OrderFailure.fromMessage(String rawMessage) {
    var raw = rawMessage.trim();
    if (raw.isEmpty) return OrderFailure(unknown);

    if (raw.startsWith('{')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final message = decoded['message'];
          if (message is String && message.trim().isNotEmpty) {
            raw = message.trim();
          }
        }
      } catch (_) {
        // Not valid JSON: keep the raw text and try the code prefixes below.
      }
    }

    final parts = raw.split(':');
    final code = parts.first.trim();

    switch (code) {
      case notAuthenticated:
        return OrderFailure(notAuthenticated);
      case emptyCart:
        return OrderFailure(emptyCart);
      case invalidItem:
        return OrderFailure(invalidItem);
      case invalidContact:
        return OrderFailure(invalidContact);
      case productUnavailable:
        final id = parts.length > 1 ? parts[1].trim() : '';
        if (id.isNotEmpty) {
          return OrderFailure(productUnavailable, productId: id);
        }
        return OrderFailure(unknown);
      case outOfStock:
        final id = parts.length > 1 ? parts[1].trim() : '';
        final available =
            parts.length > 2 ? int.tryParse(parts[2].trim()) : null;
        if (id.isNotEmpty && available != null) {
          return OrderFailure(
            outOfStock,
            productId: id,
            available: available,
          );
        }
        return OrderFailure(unknown);
      default:
        return OrderFailure(unknown);
    }
  }

  static String _defaultMessage(String code) {
    switch (code) {
      case notAuthenticated:
        return AppStrings.signInToOrder;
      case emptyCart:
        return AppStrings.emptyCartOrder;
      case invalidItem:
        return AppStrings.invalidItemOrder;
      case invalidContact:
        return AppStrings.invalidContact;
      default:
        return AppStrings.friendlyError;
    }
  }
}
