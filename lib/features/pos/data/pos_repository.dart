import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/data/models/pos_price_list_model.dart';
import 'package:casca_app/features/pos/data/models/sale_model.dart';
import 'package:casca_app/features/pos/data/pos_endpoints.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int posPageSize = 50;

class PosRepository {
  PosRepository(this._api);

  final ApiClient _api;

  Future<PosCatalogPageModel> catalog(
    String search,
    int page, {
    String? priceListId,
    bool grouped = true,
  }) {
    return _api.get(
      PosEndpoints.catalog,
      query: {
        'q': search,
        'sort': 'name',
        'sortOrder': 'asc',
        'page': page,
        'pageSize': posPageSize,
        'priceListId': ?priceListId,
        if (grouped) 'grouped': true,
      },
      decode: (data) => PosCatalogPageModel.fromJson(
        data as Map<String, dynamic>,
        fromPriceList: priceListId != null,
      ),
    );
  }

  Future<List<PosCatalogItemModel>> productVariants(
    String productId, {
    String? priceListId,
  }) {
    return _api.get(
      PosEndpoints.catalog,
      query: {'productId': productId, 'priceListId': ?priceListId},
      decode: (data) => PosCatalogPageModel.fromJson(
        data as Map<String, dynamic>,
        fromPriceList: priceListId != null,
      ).items,
    );
  }

  Future<List<PosCatalogItemModel>> presentations(
    String variantId, {
    String? priceListId,
  }) {
    return _api.get(
      PosEndpoints.catalog,
      query: {
        'variantId': variantId,
        'page': 1,
        'pageSize': posPageSize,
        'priceListId': ?priceListId,
      },
      decode: (data) => PosCatalogPageModel.fromJson(
        data as Map<String, dynamic>,
        fromPriceList: priceListId != null,
      ).items,
    );
  }

  Future<PosCatalogItemModel> findByCode(String code, {String? priceListId}) {
    return _api.get(
      PosEndpoints.exactItem,
      query: {'value': code, 'priceListId': ?priceListId},
      decode: (data) => PosCatalogItemModel.fromJson(
        data as Map<String, dynamic>,
        fromPriceList: priceListId != null,
      ),
    );
  }

  Future<List<PosPriceListModel>> priceLists() {
    return _api.get(
      PosEndpoints.priceLists,
      decode: (data) => [
        for (final item in data as List<Object?>)
          PosPriceListModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  Future<SalePreviewModel> preview(Map<String, dynamic> request) {
    return _api.post(
      PosEndpoints.salePreview,
      body: request,
      decode: (data) => SalePreviewModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<SaleResultModel> createSale(
    Map<String, dynamic> request, {
    required String idempotencyKey,
  }) {
    return _api.post(
      PosEndpoints.sales,
      body: request,
      headers: {'Idempotency-Key': idempotencyKey},
      decode: (data) => SaleResultModel.fromJson(data as Map<String, dynamic>),
    );
  }
}

final posRepositoryProvider = Provider<PosRepository>(
  (ref) => PosRepository(ref.watch(apiClientProvider)),
);
