import 'package:dartz/dartz.dart';

import '../../../../core/network/error/failures.dart';
import '../entities/product_entity.dart';

/// Abstract repository — the use-case-facing surface of the feature.
///
/// Use-cases depend on this, not on the data source directly, so we can
/// add cross-cutting concerns (caching, retry policy, logging) inside
/// `ProductsRepositoryImpl` without touching anyone's code.
abstract interface class ProductsRepository {
  // Reads — local copy first, then the server when needed.
  Stream<Either<Failure, List<ProductEntity>>> watchProducts({
    int page = 1,
    String? search,
    bool forceRemote = false,
  });

  Stream<Either<Failure, ProductEntity>> watchProduct(
    int id, {
    bool forceRemote = false,
  });

  // Writes
  Future<Either<Failure, ProductEntity>> createProduct({
    required String name,
    required String description,
    required double price,
  });

  Future<Either<Failure, ProductEntity>> updateProduct({
    required int id,
    required String name,
    required String description,
    required double price,
  });

  Future<Either<Failure, Unit>> deleteProduct(int id);
}
