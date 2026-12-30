import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/data/product_endpoints.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ModifierGroupRepository {
  const ModifierGroupRepository(this._api);

  final ApiClient _api;

  static ModifierGroupModel _group(Object? data) =>
      ModifierGroupModel.fromJson(data as Map<String, dynamic>);

  Future<List<ModifierGroupModel>> getAll() {
    return _api.get(
      ProductEndpoints.modifierGroups,
      decode: (data) => [
        for (final item in data as List<Object?>) _group(item),
      ],
    );
  }

  Future<ModifierGroupModel> create(Map<String, Object?> request) {
    return _api.post(
      ProductEndpoints.modifierGroups,
      body: request,
      decode: _group,
    );
  }

  Future<ModifierGroupModel> update(String id, Map<String, Object?> request) {
    return _api.put(
      ProductEndpoints.modifierGroup(id),
      body: request,
      decode: _group,
    );
  }

  Future<void> assignToProduct(String productId, List<String> groupIds) {
    return _api.put<void>(
      ProductEndpoints.productModifierGroups(productId),
      body: {'modifierGroupIds': groupIds},
      decode: (_) {},
    );
  }
}

final modifierGroupRepositoryProvider = Provider<ModifierGroupRepository>(
  (ref) => ModifierGroupRepository(ref.watch(apiClientProvider)),
);
