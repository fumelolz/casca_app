import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String combosEndpoint = '/api/v1/combos';
const String _catalog = '/api/v1/pos/catalog';
const int _searchPageSize = 30;

class ComboRepository {
  const ComboRepository(this._api);

  final ApiClient _api;

  static ComboModel _combo(Object? data) =>
      ComboModel.fromJson(data as Map<String, dynamic>);

  Future<ComboModel> getById(String comboId) =>
      _api.get('$combosEndpoint/$comboId', decode: _combo);

  Future<ComboModel> save(Map<String, Object?> request, {String? comboId}) =>
      comboId == null
      ? _api.post(combosEndpoint, body: request, decode: _combo)
      : _api.put('$combosEndpoint/$comboId', body: request, decode: _combo);

  Future<ComboPreviewModel> preview(Map<String, Object?> request) => _api.post(
    '$combosEndpoint/preview',
    body: request,
    decode: (data) => ComboPreviewModel.fromJson(data as Map<String, dynamic>),
  );

  Future<ComboProductPageModel> searchProducts(
    String text, {
    String? categoryId,
    int page = 1,
  }) => _api.get(
    _catalog,
    query: {
      'q': text,
      'sort': 'name',
      'sortOrder': 'asc',
      'page': page,
      'pageSize': _searchPageSize,
      'forCombo': true,
      'categoryId': ?categoryId,
    },
    decode: (data) =>
        ComboProductPageModel.fromJson(data as Map<String, dynamic>),
  );
}

final comboRepositoryProvider = Provider<ComboRepository>(
  (ref) => ComboRepository(ref.watch(apiClientProvider)),
);
