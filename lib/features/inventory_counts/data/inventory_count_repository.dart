import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/features/inventory_counts/data/inventory_count_endpoints.dart';
import 'package:casca_app/features/inventory_counts/data/models/countable_product_model.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int _searchPageSize = 6;
const int _categoriesPageSize = 100;

class InventoryCountRepository {
  const InventoryCountRepository(this._api);

  final ApiClient _api;

  static InventoryCountDetailModel _detail(Object? data) {
    return InventoryCountDetailModel.fromJson(data as Map<String, dynamic>);
  }

  Future<PagedResponse<InventoryCountModel>> getCounts({
    required int page,
    required int pageSize,
  }) {
    return _api.get(
      InventoryCountEndpoints.counts,
      query: {
        'sort': 'startedate',
        'order': 'desc',
        'page': page,
        'pageSize': pageSize,
      },
      decode: (data) => PagedResponse.fromJson(
        data as Map<String, dynamic>,
        InventoryCountModel.fromJson,
      ),
    );
  }

  Future<InventoryCountDetailModel> getCount(String countId) {
    return _api.get(InventoryCountEndpoints.byId(countId), decode: _detail);
  }

  Future<InventoryCountDetailModel> getReview(String countId) {
    return _api.get(InventoryCountEndpoints.review(countId), decode: _detail);
  }

  Future<String> create({required bool isBlind, String? categoryId}) {
    return _api.post(
      InventoryCountEndpoints.counts,
      body: {'isBlind': isBlind, 'categoryId': categoryId},
      decode: (data) => (data as Map<String, dynamic>)['id'] as String,
    );
  }

  Future<void> scan(String countId, String productId, String variantId) {
    final query = Uri(
      queryParameters: {'productId': productId, 'variantId': variantId},
    ).query;
    return _api.postVoid(
      '${InventoryCountEndpoints.scan(countId)}?$query',
      body: const <String, Object?>{},
    );
  }

  Future<void> setQuantity(
    String countId,
    String productId, {
    required double quantity,
    required String variantId,
  }) {
    return _api.patch(
      InventoryCountEndpoints.quantity(countId, productId),
      body: {'quantity': quantity, 'variantId': variantId},
      decode: (_) {},
    );
  }

  Future<List<UncountedItemModel>> getUncounted(String countId) {
    return _api.get(
      InventoryCountEndpoints.uncounted(countId),
      decode: (data) => [
        for (final item in data as List<Object?>)
          UncountedItemModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  Future<void> complete(
    String countId, {
    required bool countMissingAsZero,
    int? defaultLossReason,
  }) {
    return _api.postVoid(
      InventoryCountEndpoints.complete(countId),
      body: {
        'countMissingAsZero': countMissingAsZero,
        'defaultLossReason': defaultLossReason,
        'itemLossReasons': const <Object>[],
      },
    );
  }

  Future<void> startRecount(String countId) {
    return _api.postVoid(
      InventoryCountEndpoints.recount(countId),
      body: const <String, Object?>{},
    );
  }

  Future<void> cancel(String countId) {
    return _api.postVoid(
      InventoryCountEndpoints.cancel(countId),
      body: const <String, Object?>{},
    );
  }

  Future<double?> getApprovalThreshold() {
    return _api.get(
      InventoryCountEndpoints.approvalThreshold,
      decode: (data) =>
          ((data as Map<String, dynamic>)['threshold'] as num?)?.toDouble(),
    );
  }

  Future<void> setApprovalThreshold(double? threshold) {
    return _api.put(
      InventoryCountEndpoints.approvalThreshold,
      body: {'threshold': threshold},
      decode: (_) {},
    );
  }

  Future<List<CountableProductModel>> searchProducts(String search) {
    return _api.get(
      InventoryCountEndpoints.catalog,
      query: {
        'q': search,
        'sort': 'name',
        'sortOrder': 'asc',
        'page': 1,
        'pageSize': _searchPageSize,
      },
      decode: (data) => [
        for (final item
            in (data as Map<String, dynamic>)['items'] as List<Object?>)
          CountableProductModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  Future<CountableProductModel> findByCode(String code) {
    return _api.get(
      InventoryCountEndpoints.exactItem,
      query: {'value': code},
      decode: (data) =>
          CountableProductModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<CountCategoryModel>> getCategories() {
    return _api.get(
      InventoryCountEndpoints.categories,
      query: {
        'page': 1,
        'pageSize': _categoriesPageSize,
        'sort': 'name',
        'order': 'asc',
      },
      decode: (data) => [
        for (final item
            in (data as Map<String, dynamic>)['items'] as List<Object?>)
          CountCategoryModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }
}

final inventoryCountRepositoryProvider = Provider<InventoryCountRepository>(
  (ref) => InventoryCountRepository(ref.watch(apiClientProvider)),
);
