import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:casca_app/core/database/app_database.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/data/pos_endpoints.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int _downloadPageSize = 500;

class SavedCatalogRepository {
  SavedCatalogRepository(this._api, this._database);

  final ApiClient _api;
  final AppDatabase Function() _database;

  StreamSubscription<void>? _changes;
  List<PosCatalogItemModel>? _items;

  Future<void> download({required bool Function() stillValid}) async {
    final products = <Map<String, dynamic>>[];
    var page = 0;
    var hasNextPage = true;
    while (hasNextPage) {
      final result = await _api.get(
        PosEndpoints.catalog,
        query: {
          'q': '',
          'sort': 'name',
          'sortOrder': 'asc',
          'page': ++page,
          'pageSize': _downloadPageSize,
          'includeOptions': true,
        },
        decode: (data) => data as Map<String, dynamic>,
      );
      if (!stillValid()) return;
      products.addAll((result['items'] as List).cast<Map<String, dynamic>>());
      hasNextPage = result['hasNextPage'] as bool;
    }

    final database = _database();
    await database.transaction(() async {
      if (!stillValid()) return;
      await database.delete(database.savedProducts).go();
      await database.batch(
        (batch) => batch.insertAll(database.savedProducts, [
          for (final product in products)
            SavedProductsCompanion.insert(
              id: product['id'] as String,
              stockId:
                  product['productVariantId'] as String? ??
                  product['productId'] as String,
              quantity: (product['quantity'] as num).toDouble(),
              data: jsonEncode(product),
            ),
        ], mode: InsertMode.insertOrReplace),
      );
    });
  }

  Future<List<PosCatalogItemModel>> items() async {
    if (!offlineSupported) return const [];
    final saved = _items;
    if (saved != null) return saved;

    final database = _database();
    _changes ??= database
        .tableUpdates(TableUpdateQuery.onTable(database.savedProducts))
        .listen((_) => _items = null);
    final rows = await database.select(database.savedProducts).get();
    return _items = [
      for (final row in rows)
        PosCatalogItemModel.fromJson({
          ...jsonDecode(row.data) as Map<String, dynamic>,
          'quantity': math.max(0.0, row.quantity),
        }, stockIsReference: true),
    ];
  }

  void dispose() => _changes?.cancel();
}

final savedCatalogRepositoryProvider = Provider<SavedCatalogRepository>((ref) {
  final repository = SavedCatalogRepository(
    ref.watch(apiClientProvider),
    () => ref.read(appDatabaseProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
});
