import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/features/products/data/models/inventory_movement_model.dart';
import 'package:casca_app/features/products/data/models/product_detail_model.dart';
import 'package:casca_app/features/products/data/models/product_list_item_model.dart';
import 'package:casca_app/features/products/data/product_endpoints.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ProductSortField { created, name, stock }

class ProductRepository {
  const ProductRepository(this._api);

  final ApiClient _api;

  Future<ProductDetailModel> getProduct(String productId) {
    return _api.get<ProductDetailModel>(
      ProductEndpoints.byId(productId),
      decode: (data) =>
          ProductDetailModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<SilverPrice> getSilverPrice() {
    return _api.get<SilverPrice>(
      ProductEndpoints.metalPrices,
      decode: (data) {
        final silver = (data as Map<String, dynamic>)['silver'] as Map;
        final quote = (silver['local'] ?? silver['national']) as Map?;
        return (
          perGram: (quote?['pricePerGram'] as num?)?.toDouble(),
          storeHasCity: silver['storeHasCity'] as bool? ?? true,
        );
      },
    );
  }

  Future<String> createProduct(Map<String, dynamic> request) {
    return _api.post<String>(
      ProductEndpoints.list,
      body: request,
      decode: (data) => (data as Map<String, dynamic>)['id'] as String,
    );
  }

  Future<void> updateProduct(String productId, Map<String, dynamic> request) {
    return _api.put<void>(
      ProductEndpoints.byId(productId),
      body: request,
      decode: (_) {},
    );
  }

  Future<void> deleteProduct(String productId, int version) {
    return _api.delete(
      ProductEndpoints.byId(productId),
      query: {'version': version},
    );
  }

  Future<void> addPresentation(
    String productId,
    String variantId,
    Map<String, Object?> request,
  ) {
    return _api.postVoid(
      ProductEndpoints.variantSaleUnits(productId, variantId),
      body: request,
    );
  }

  Future<void> splitBaseUnit(
    String productId,
    String variantId,
    Map<String, Object?> request,
  ) {
    return _api.postVoid(
      ProductEndpoints.variantBaseUnit(productId, variantId),
      body: request,
    );
  }

  Future<void> removePresentation(
    String productId,
    String variantId,
    String saleUnitId,
    int version,
  ) {
    return _api.delete(
      ProductEndpoints.variantSaleUnit(productId, variantId, saleUnitId),
      query: {'version': version},
    );
  }

  Future<void> archiveProduct(String productId, int version) {
    return _api.postVoid(
      '${ProductEndpoints.byId(productId)}/archive?version=$version',
    );
  }

  Future<void> restoreProduct(String productId, int version) {
    return _api.postVoid(
      '${ProductEndpoints.byId(productId)}/restore?version=$version',
    );
  }

  Future<PagedResponse<InventoryMovementModel>> getMovements(
    String productId, {
    int page = 1,
    int pageSize = 10,
  }) {
    return _api.get<PagedResponse<InventoryMovementModel>>(
      ProductEndpoints.movements(productId),
      query: {
        'sort': 'createdon',
        'sortOrder': 'desc',
        'page': page,
        'pageSize': pageSize,
      },
      decode: (data) => PagedResponse.fromJson(
        data as Map<String, dynamic>,
        InventoryMovementModel.fromJson,
      ),
    );
  }

  Future<void> addMovement(
    String productId,
    Map<String, dynamic> request, {
    String? variantId,
  }) {
    return _api.post<void>(
      variantId == null
          ? ProductEndpoints.movements(productId)
          : ProductEndpoints.variantMovements(productId, variantId),
      body: request,
      decode: (_) {},
    );
  }

  Future<PagedResponse<ProductListItemModel>> getProducts({
    String search = '',
    int page = 1,
    int pageSize = 10,
    ProductSortField sort = ProductSortField.created,
    bool descending = true,
    bool archived = false,
  }) {
    return _api.get<PagedResponse<ProductListItemModel>>(
      ProductEndpoints.list,
      query: {
        if (search.isNotEmpty) 'q': search,
        'sort': sort.name,
        'order': descending ? 'desc' : 'asc',
        'page': page,
        'pageSize': pageSize,
        'archived': archived,
      },
      decode: (data) => PagedResponse.fromJson(
        data as Map<String, dynamic>,
        ProductListItemModel.fromJson,
      ),
    );
  }
}

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(ref.watch(apiClientProvider)),
);
