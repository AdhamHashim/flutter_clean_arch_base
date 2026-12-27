import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failures.dart';
import '../../../../core/storage/cache_first.dart';
import '../../domain/datasources/products_local_data_source.dart';
import '../../domain/datasources/products_remote_data_source.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/repositories/products_repository.dart';

/// Coordinates the two sources: screens read the local copy first, the server
/// is asked when that copy is missing or old, and successful writes update it.
@LazySingleton(as: ProductsRepository)
class ProductsRepositoryImpl implements ProductsRepository {
  const ProductsRepositoryImpl(this._remote, this._local);

  final ProductsRemoteDataSource _remote;
  final ProductsLocalDataSource _local;

  @override
  Stream<Either<Failure, List<ProductEntity>>> watchProducts({
    int page = 1,
    String? search,
    bool forceRemote = false,
  }) {
    Future<Either<Failure, List<ProductEntity>>> fetch() =>
        _remote.getProducts(page: page, search: search);
    // Searches and later pages are always live.
    if (page != 1 || (search != null && search.isNotEmpty)) {
      return Stream.fromFuture(fetch());
    }
    return cacheFirst(
      readLocal: _local.readProducts,
      fetchRemote: fetch,
      saveLocal: _local.saveProducts,
      revision: () => _local.revision,
      forceRemote: forceRemote,
    );
  }

  @override
  Stream<Either<Failure, ProductEntity>> watchProduct(
    int id, {
    bool forceRemote = false,
  }) => cacheFirst(
    readLocal: () => _local.readProduct(id),
    fetchRemote: () => _remote.getProductById(id),
    saveLocal: _local.saveProduct,
    revision: () => _local.revision,
    forceRemote: forceRemote,
  );

  @override
  Future<Either<Failure, ProductEntity>> createProduct({
    required String name,
    required String description,
    required double price,
  }) async {
    final result = await _remote.createProduct(
      name: name,
      description: description,
      price: price,
    );
    await result.fold((_) async {}, _local.addProduct);
    return result;
  }

  @override
  Future<Either<Failure, ProductEntity>> updateProduct({
    required int id,
    required String name,
    required String description,
    required double price,
  }) async {
    final result = await _remote.updateProduct(
      id: id,
      name: name,
      description: description,
      price: price,
    );
    await result.fold((_) async {}, _local.replaceProduct);
    return result;
  }

  @override
  Future<Either<Failure, Unit>> deleteProduct(int id) async {
    final result = await _remote.deleteProduct(id);
    await result.fold((_) async {}, (_) => _local.removeProduct(id));
    return result;
  }
}
