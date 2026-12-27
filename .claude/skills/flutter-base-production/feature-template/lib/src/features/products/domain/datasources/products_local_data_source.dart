import '../../../../core/storage/cached.dart';
import '../entities/product_entity.dart';

/// What the device remembers about products, so screens open instantly and
/// keep working offline. Only the unsearched first page and opened products
/// are stored.
abstract interface class ProductsLocalDataSource {
  /// Changes whenever stored products are edited or wiped.
  int get revision;

  Future<Cached<List<ProductEntity>>?> readProducts();

  Future<void> saveProducts(List<ProductEntity> products);

  Future<Cached<ProductEntity>?> readProduct(int id);

  Future<void> saveProduct(ProductEntity product);

  Future<void> addProduct(ProductEntity product);

  Future<void> replaceProduct(ProductEntity product);

  Future<void> removeProduct(int id);
}
