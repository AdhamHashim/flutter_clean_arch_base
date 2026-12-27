import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failures.dart';
import '../entities/product_entity.dart';
import '../repositories/products_repository.dart';

/// Thin use-case wrapping a single repository call.
///
/// Why use-cases exist:
///   - Cubits stay tiny — they only know which use-case to run.
///   - Business rules (e.g. "search needs at least 2 chars") live here,
///     not in the cubit or the data source.
///   - Easy to unit-test: feed a fake repo, assert the use-case behaviour.
///
/// Streams `Either<Failure, ...>`: the stored list, then the server's.
@injectable
class GetProductsUseCase {
  const GetProductsUseCase(this._repo);

  final ProductsRepository _repo;

  /// Callable syntax: `useCase(search: 'shoe')`.
  Stream<Either<Failure, List<ProductEntity>>> call({
    int page = 1,
    String? search,
    bool forceRemote = false,
  }) {
    // Business rule example — trim & drop tiny search terms so we don't
    // hammer the backend on the very first keystroke.
    final trimmed = search?.trim();
    final cleaned = (trimmed != null && trimmed.length < 2) ? null : trimmed;

    return _repo.watchProducts(
      page: page,
      search: cleaned,
      forceRemote: forceRemote,
    );
  }
}
