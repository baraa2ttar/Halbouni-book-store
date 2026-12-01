import 'dart:convert';

import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';

/// Typed C4 `delete_my_account` failure. The server-side code is parsed from
/// the RPC exception; customers only see the fixed messages below.
enum AccountDeletionFailureKind {
  notAuthenticated,
  adminAccount,
  openOrders,
  generic,
}

class AccountDeletionFailure extends Failure {
  AccountDeletionFailure(this.kind) : super(_messageFor(kind));

  final AccountDeletionFailureKind kind;

  bool get requiresSignIn =>
      kind == AccountDeletionFailureKind.notAuthenticated;
  bool get canRetry => kind == AccountDeletionFailureKind.generic;

  factory AccountDeletionFailure.fromMessage(Object error) {
    var raw = error.toString().trim();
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
        // Not JSON: fall through to the plain-code parser.
      }
    }

    final upper = raw.toUpperCase();
    if (upper.contains('NOT_AUTHENTICATED')) {
      return AccountDeletionFailure(AccountDeletionFailureKind.notAuthenticated);
    }
    if (upper.contains('ADMIN_ACCOUNT')) {
      return AccountDeletionFailure(AccountDeletionFailureKind.adminAccount);
    }
    if (upper.contains('OPEN_ORDERS')) {
      return AccountDeletionFailure(AccountDeletionFailureKind.openOrders);
    }
    return AccountDeletionFailure(AccountDeletionFailureKind.generic);
  }

  static String _messageFor(AccountDeletionFailureKind kind) {
    switch (kind) {
      case AccountDeletionFailureKind.notAuthenticated:
        return AppStrings.signInToContinue;
      case AccountDeletionFailureKind.adminAccount:
        return AppStrings.adminAccountCannotBeDeleted;
      case AccountDeletionFailureKind.openOrders:
        return AppStrings.openOrdersDeletionBlocked;
      case AccountDeletionFailureKind.generic:
        return AppStrings.friendlyError;
    }
  }
}
