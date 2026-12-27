import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class ReferrerEndpoints {
  static const String referrers = '/api/v1/referrers';
  static const String commissions = '/api/v1/commissions';
  static const String settlements = '/api/v1/commission-settlements';

  static String byId(String id) => '$referrers/$id';
}

class ReferrerRepository {
  const ReferrerRepository(this._api);

  final ApiClient _api;

  static ReferrerModel _referrer(Object? data) {
    return ReferrerModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<ReferrerModel>> getReferrers({String search = '', bool? active}) {
    return _api.get(
      ReferrerEndpoints.referrers,
      query: {if (search.isNotEmpty) 'q': search, 'active': ?active},
      decode: (data) => [
        for (final item in data as List<Object?>) _referrer(item),
      ],
    );
  }

  Future<ReferrerModel> create(Map<String, dynamic> request) {
    return _api.post(
      ReferrerEndpoints.referrers,
      body: request,
      decode: _referrer,
    );
  }

  Future<ReferrerModel> update(String id, Map<String, dynamic> request) {
    return _api.put(
      ReferrerEndpoints.byId(id),
      body: request,
      decode: _referrer,
    );
  }

  Future<ReferrerAccountModel> getAccount(String referrerId) {
    return _api.get(
      ReferrerEndpoints.commissions,
      query: {'referrerId': referrerId},
      decode: (data) =>
          ReferrerAccountModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<PagedResponse<CommissionSettlementModel>> getSettlements(
    String referrerId, {
    required int page,
    required int pageSize,
  }) {
    return _api.get(
      ReferrerEndpoints.settlements,
      query: {'referrerId': referrerId, 'page': page, 'pageSize': pageSize},
      decode: (data) => PagedResponse.fromJson(
        data as Map<String, dynamic>,
        CommissionSettlementModel.fromJson,
      ),
    );
  }

  Future<CommissionSettlementModel> settle(
    Map<String, dynamic> request, {
    required String idempotencyKey,
  }) {
    return _api.post(
      ReferrerEndpoints.settlements,
      body: request,
      headers: {'Idempotency-Key': idempotencyKey},
      decode: (data) =>
          CommissionSettlementModel.fromJson(data as Map<String, dynamic>),
    );
  }
}

final referrerRepositoryProvider = Provider<ReferrerRepository>(
  (ref) => ReferrerRepository(ref.watch(apiClientProvider)),
);
