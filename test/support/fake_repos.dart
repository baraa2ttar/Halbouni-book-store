import 'package:adv/Features/Home/domain/entities/category_entity.dart';
import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/Home/domain/repos/home_repo.dart';
import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/cart/domain/repos/cart_repo.dart';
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
