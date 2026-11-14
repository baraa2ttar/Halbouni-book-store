import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/category_entity.dart';
import '../entities/product_entity.dart';

abstract class HomeRepo {
  Future<Either<Failure, List<ProductEntity>>> fetchFeaturedBooks({
    int pageNumber = 0,
  });

  Future<Either<Failure, List<ProductEntity>>> fetchNewestBooks();

  Future<Either<Failure, ProductEntity>> fetchProductById({
    required String productId,
  });

  /// Fetches several products in one query. Ids with no row (for example a
  /// product hidden by RLS because it is inactive) are simply absent.
  Future<Either<Failure, List<ProductEntity>>> fetchProductsByIds(
    List<String> ids,
  );

  Future<Either<Failure, List<ProductEntity>>> searchProducts({
    required String query,
  });

  Future<Either<Failure, List<CategoryEntity>>> fetchCategories();

  Future<Either<Failure, List<ProductEntity>>> fetchProductsByCategory({
    required String categoryId,
  });
}