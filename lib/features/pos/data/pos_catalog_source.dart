import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/data/pos_repository.dart';
import 'package:casca_app/features/pos/data/saved_catalog_repository.dart';
import 'package:casca_app/features/pos/domain/saved_catalog_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int _notFoundStatus = 404;

class PosCatalogSource {
  const PosCatalogSource(this._ref);

  final Ref _ref;

  PosRepository get _remote => _ref.read(posRepositoryProvider);

  Future<PosCatalogPageModel> catalog(
    String search,
    int page, {
    String? priceListId,
    bool grouped = true,
  }) {
    return _load(
      () => _remote.catalog(
        search,
        page,
        priceListId: priceListId,
        grouped: grouped,
      ),
      (saved) {
        final loose = [
          for (final item in saved)
            if (item.combo == null) item,
        ];
        final items = grouped ? groupSaved(loose) : searchSaved(loose, search);
        final end = page * posPageSize;
        return PosCatalogPageModel(
          items: items.skip(end - posPageSize).take(posPageSize).toList(),
          hasNextPage: items.length > end,
        );
      },
    );
  }

  Future<List<PosCatalogItemModel>> productVariants(
    String productId, {
    String? priceListId,
  }) {
    return _load(
      () => _remote.productVariants(productId, priceListId: priceListId),
      (saved) => savedVariants(saved, productId),
    );
  }

  Future<List<PosCatalogItemModel>> presentations(
    String variantId, {
    String? priceListId,
  }) {
    return _load(
      () => _remote.presentations(variantId, priceListId: priceListId),
      (saved) => savedPresentations(saved, variantId),
    );
  }

  Future<PosCatalogItemModel> findByCode(String code, {String? priceListId}) {
    return _load(
      () => _remote.findByCode(code, priceListId: priceListId),
      (saved) =>
          savedByCode(saved, code) ??
          (throw const ApiException(
            type: ApiErrorType.client,
            statusCode: _notFoundStatus,
          )),
    );
  }

  Future<T> _load<T>(
    Future<T> Function() remote,
    T Function(List<PosCatalogItemModel> saved) local,
  ) async {
    if (_ref.read(offlineModeProvider)) {
      final saved = await _saved();
      if (saved.isNotEmpty) return local(saved);
    }
    try {
      return await remote();
    } on ApiException catch (error) {
      final usesSaved =
          error.isUnreachable && _ref.read(offlineSalesEnabledProvider);
      final saved = usesSaved ? await _saved() : const <PosCatalogItemModel>[];
      if (saved.isEmpty) rethrow;
      return local(saved);
    }
  }

  Future<List<PosCatalogItemModel>> _saved() async {
    try {
      return await _ref.read(savedCatalogRepositoryProvider).items();
    } catch (_) {
      return const [];
    }
  }
}

final posCatalogSourceProvider = Provider<PosCatalogSource>(
  PosCatalogSource.new,
);
