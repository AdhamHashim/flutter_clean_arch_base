import 'package:injectable/injectable.dart';

import '../../../../core/storage/cached.dart';
import '../../../../core/storage/local_cache.dart';
import '../../domain/datasources/products_local_data_source.dart';
import '../../domain/entities/product_entity.dart';
import '../mappers/product_mapper.dart';
import '../models/product_model.dart';

@LazySingleton(as: ProductsLocalDataSource)
class ProductsLocalDataSourceImpl implements ProductsLocalDataSource {
  const ProductsLocalDataSourceImpl(this._cache);

  final LocalCache _cache;

  static const String _listKey = 'products:list';

  static String _itemKey(int id) => 'products:item:$id';

  @override
  int get revision => _cache.revision;

  @override
  Future<Cached<List<ProductEntity>>?> readProducts() async {
    final cached = await _cache.read(_listKey);
    return cached?.data is List ? cached!.map(_toList) : null;
  }

  @override
  Future<void> saveProducts(List<ProductEntity> products) =>
      _cache.write(_listKey, products.map(_toJson).toList());

  @override
  Future<Cached<ProductEntity>?> readProduct(int id) async {
    final cached = await _cache.read(_itemKey(id));
    return cached?.data is Map<String, dynamic> ? cached!.map(_toEntity) : null;
  }

  @override
  Future<void> saveProduct(ProductEntity product) =>
      _cache.write(_itemKey(product.id), _toJson(product));

  @override
  Future<void> addProduct(ProductEntity product) => _cache.update(
    _listKey,
    (json) => [
      _toJson(product),
      ..._toList(json).where((p) => p.id != product.id).map(_toJson),
    ],
  );

  @override
  Future<void> replaceProduct(ProductEntity product) async {
    await _cache.update(
      _listKey,
      (json) => [
        for (final p in _toList(json))
          _toJson(p.id == product.id ? product : p),
      ],
    );
    await _cache.update(_itemKey(product.id), (_) => _toJson(product));
  }

  @override
  Future<void> removeProduct(int id) async {
    await _cache.update(
      _listKey,
      (json) => _toList(json).where((p) => p.id != id).map(_toJson).toList(),
    );
    await _cache.remove(_itemKey(id));
  }

  static Map<String, dynamic> _toJson(ProductEntity product) =>
      product.toModel().toJson();

  static ProductEntity _toEntity(Object? json) => ProductModel.fromJson(
    json is Map<String, dynamic> ? json : const <String, dynamic>{},
  ).toEntity();

  static List<ProductEntity> _toList(Object? json) =>
      (json is List ? json : const <Object?>[])
          .whereType<Map<String, dynamic>>()
          .map(_toEntity)
          .toList();
}
