import 'dart:async';

import 'package:adv/Features/auth/domain/entities/auth_entity.dart';
import 'package:adv/Features/auth/domain/repos/auth_repo.dart';
import 'package:adv/Features/Home/domain/entities/category_entity.dart';
import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/Home/domain/repos/home_repo.dart';
import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/cart/domain/repos/cart_repo.dart';
import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/repos/orders_repo.dart';
import 'package:adv/Features/profile/domain/entities/profile_entity.dart';
import 'package:adv/Features/profile/domain/repos/profile_repo.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:dartz/dartz.dart';

/// In-memory CartRepo used by the cart cubit tests (Hive is not involved).
class FakeCartRepo implements CartRepo {
  FakeCartRepo([List<CartItemModel>? initial]) : items = [...?initial];

  final List<CartItemModel> items;

  @override
  Future<Either<Failure, List<CartItemModel>>> fetchCartItems() async =>
      right(List.of(items));

  @override
  Future<Either<Failure, void>> addToCart(CartItemModel item) async {
    items.removeWhere((existing) => existing.id == item.id);
    items.add(item);
    return right(null);
  }

  @override
  Future<Either<Failure, void>> removeFromCart(String productId) async {
    items.removeWhere((item) => item.id == productId);
    return right(null);
  }

  @override
  Future<Either<Failure, void>> updateQuantity(
    String productId,
    int quantity,
  ) async {
    final index = items.indexWhere((item) => item.id == productId);
    if (index == -1) return left(ServerFailure('Item not found in cart'));
    items[index] = items[index].copyWith(quantity: quantity);
    return right(null);
  }

  @override
  Future<Either<Failure, void>> updateItem(CartItemModel item) async {
    final index = items.indexWhere((existing) => existing.id == item.id);
    if (index == -1) return left(ServerFailure('Item not found in cart'));
    items[index] = item;
    return right(null);
  }

  @override
  Future<Either<Failure, void>> clearCart() async {
    items.clear();
    return right(null);
  }
}

/// Minimal HomeRepo fake. Only [fetchProductsByIds] is used by cart tests.
class FakeHomeRepo implements HomeRepo {
  FakeHomeRepo({
    this.products = const [],
    this.failFetch = false,
  });

  final List<ProductEntity> products;
  bool failFetch;

  int fetchProductsByIdsCallCount = 0;
  List<String>? lastRequestedIds;

  @override
  Future<Either<Failure, List<ProductEntity>>> fetchProductsByIds(
    List<String> ids,
  ) async {
    fetchProductsByIdsCallCount++;
    lastRequestedIds = List.of(ids);
    if (failFetch) return left(ServerFailure('network down'));
    return right(
      products.where((product) => ids.contains(product.id)).toList(),
    );
  }

  @override
  Future<Either<Failure, List<ProductEntity>>> fetchFeaturedBooks({
    int pageNumber = 0,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<ProductEntity>>> fetchNewestBooks() async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, ProductEntity>> fetchProductById({
    required String productId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<ProductEntity>>> searchProducts({
    required String query,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<CategoryEntity>>> fetchCategories() async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<ProductEntity>>> fetchProductsByCategory({
    required String categoryId,
  }) async =>
      throw UnimplementedError();
}

/// Configurable OrdersRepo fake for checkout and orders cubit tests.
class FakeOrdersRepo implements OrdersRepo {
  FakeOrdersRepo({
    this.deliveryFee = 0,
    this.deliveryFeeFailure,
    this.createResult,
    this.orders = const [],
    this.ordersFailure,
    this.orderById,
    this.orderByIdFailure,
    this.pendingCreate,
  });

  int deliveryFee;
  Failure? deliveryFeeFailure;
  Either<Failure, OrderEntity>? createResult;
  List<OrderEntity> orders;
  Failure? ordersFailure;
  OrderEntity? orderById;
  Failure? orderByIdFailure;
  Completer<Either<Failure, OrderEntity>>? pendingCreate;

  int createOrderCallCount = 0;
  int getDeliveryFeeCallCount = 0;
  int getMyOrdersCallCount = 0;
  int getOrderByIdCallCount = 0;

  List<CartItemModel>? lastItems;
  String? lastCustomerName;
  String? lastCustomerPhone;
  String? lastDeliveryArea;
  String? lastDeliveryAddress;
  String? lastNotes;

  @override
  Future<Either<Failure, OrderEntity>> createOrder({
    required List<CartItemModel> items,
    required String customerName,
    required String customerPhone,
    String? deliveryArea,
    String? deliveryAddress,
    String? notes,
  }) async {
    createOrderCallCount++;
    lastItems = List.of(items);
    lastCustomerName = customerName;
    lastCustomerPhone = customerPhone;
    lastDeliveryArea = deliveryArea;
    lastDeliveryAddress = deliveryAddress;
    lastNotes = notes;

    if (pendingCreate != null) return pendingCreate!.future;
    return createResult ??
        right(
          OrderEntity(
            id: 'order-1',
            userId: 'user-1',
            total: 0,
            status: 'pending',
            createdAt: DateTime(2026, 1, 1),
          ),
        );
  }

  @override
  Future<Either<Failure, int>> getDeliveryFee() async {
    getDeliveryFeeCallCount++;
    if (deliveryFeeFailure != null) return left(deliveryFeeFailure!);
    return right(deliveryFee);
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getMyOrders() async {
    getMyOrdersCallCount++;
    if (ordersFailure != null) return left(ordersFailure!);
    return right(List.of(orders));
  }

  @override
  Future<Either<Failure, OrderEntity>> getOrderById(String id) async {
    getOrderByIdCallCount++;
    if (orderByIdFailure != null) return left(orderByIdFailure!);
    if (orderById != null) return right(orderById!);
    for (final order in orders) {
      if (order.id == id) return right(order);
    }
    return left(ServerFailure('Order not found'));
  }
}

/// Configurable ProfileRepo fake for checkout contact saving.
class FakeProfileRepo implements ProfileRepo {
  FakeProfileRepo({
    this.profile,
    this.fetchFailure,
    this.saveFailure,
  });

  ProfileEntity? profile;
  Failure? fetchFailure;
  Failure? saveFailure;

  int fetchProfileCallCount = 0;
  int saveContactCallCount = 0;

  String? lastFullName;
  String? lastPhone;
  String? lastDeliveryArea;
  String? lastAddress;

  @override
  Future<Either<Failure, ProfileEntity>> fetchProfile() async {
    fetchProfileCallCount++;
    if (fetchFailure != null) return left(fetchFailure!);
    return right(
      profile ??
          const ProfileEntity(
            id: 'user-1',
            email: 'customer@example.com',
          ),
    );
  }

  @override
  Future<Either<Failure, void>> saveContact({
    required String fullName,
    required String phone,
    String? deliveryArea,
    String? address,
  }) async {
    saveContactCallCount++;
    lastFullName = fullName;
    lastPhone = phone;
    lastDeliveryArea = deliveryArea;
    lastAddress = address;
    if (saveFailure != null) return left(saveFailure!);
    return right(null);
  }

  @override
  Future<Either<Failure, void>> saveProfile({
    required List<String> interests,
    String? gender,
    String? ageRange,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> ensureProfile({
    required String userId,
    required String email,
  }) async =>
      throw UnimplementedError();
}

/// Configurable AuthRepo fake for password-reset and account-deletion tests.
class FakeAuthRepo implements AuthRepo {
  FakeAuthRepo({
    this.requestResetFailure,
    this.confirmResetResult,
    this.deleteAccountResult,
    this.signInResult,
    this.signUpResult,
    this.signOutResult,
  });

  Failure? requestResetFailure;
  Either<Failure, AuthEntity>? confirmResetResult;
  Either<Failure, void>? deleteAccountResult;
  Either<Failure, AuthEntity>? signInResult;
  Either<Failure, AuthEntity>? signUpResult;
  Either<Failure, void>? signOutResult;

  int requestPasswordResetCallCount = 0;
  int confirmPasswordResetCallCount = 0;
  int deleteAccountCallCount = 0;

  String? lastRequestResetEmail;
  String? lastConfirmEmail;
  String? lastConfirmCode;
  String? lastConfirmPassword;

  static AuthEntity _defaultUser() => const AuthEntity(
        id: 'user-1',
        email: 'customer@example.com',
        accessToken: 'token',
      );

  @override
  Future<Either<Failure, AuthEntity>> signIn({
    required String email,
    required String password,
  }) async =>
      signInResult ?? right(_defaultUser());

  @override
  Future<Either<Failure, AuthEntity>> signUp({
    required String email,
    required String password,
  }) async =>
      signUpResult ?? right(_defaultUser());

  @override
  Future<Either<Failure, void>> signOut() async =>
      signOutResult ?? const Right(null);

  @override
  Future<Either<Failure, void>> requestPasswordReset(String email) async {
    requestPasswordResetCallCount++;
    lastRequestResetEmail = email;
    if (requestResetFailure != null) return left(requestResetFailure!);
    return right(null);
  }

  @override
  Future<Either<Failure, AuthEntity>> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    confirmPasswordResetCallCount++;
    lastConfirmEmail = email;
    lastConfirmCode = code;
    lastConfirmPassword = newPassword;
    return confirmResetResult ?? right(_defaultUser());
  }

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    deleteAccountCallCount++;
    return deleteAccountResult ?? const Right(null);
  }
}
