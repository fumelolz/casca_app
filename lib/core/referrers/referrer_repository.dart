import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class ReferrerEndpoints {
  static const String referrers = '/api/v1/referrers';
  static const String commissions = '/api/v1/commissions';
  static const String settlements = '/api/v1/commission-settlements';
  static const String adjustments = '/api/v1/commission-adjustments';
  static const String history = '$commissions/history';
  static const String summary = '$commissions/summary';
  static const String settings = '$referrers/settings';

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

  Future<PagedResponse<ReferrerHistoryEntryModel>> getHistory(
    String referrerId, {
    required int page,
    required int pageSize,
  }) {
    return _api.get(
      ReferrerEndpoints.history,
      query: {'referrerId': referrerId, 'page': page, 'pageSize': pageSize},
      decode: (data) => PagedResponse.fromJson(
        data as Map<String, dynamic>,
        ReferrerHistoryEntryModel.fromJson,
      ),
    );
  }

  Future<CommissionSummaryModel> getSummary(DateTime from, DateTime to) {
    return _api.get(
      ReferrerEndpoints.summary,
      query: {
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
      },
      decode: (data) =>
          CommissionSummaryModel.fromJson(data as Map<String, dynamic>),
    );
  }

  static int _delayDays(Object? data) {
    return (data as Map<String, dynamic>)['payoutDelayDays'] as int;
  }

  Future<int> getPayoutDelayDays() {
    return _api.get(ReferrerEndpoints.settings, decode: _delayDays);
  }

  Future<int> setPayoutDelayDays(int days) {
    return _api.put(
      ReferrerEndpoints.settings,
      body: {'payoutDelayDays': days},
      decode: _delayDays,
    );
  }

  Future<double> adjustDebt(
    Map<String, dynamic> request, {
    required String idempotencyKey,
  }) {
    return _api.post(
      ReferrerEndpoints.adjustments,
      body: request,
      headers: {'Idempotency-Key': idempotencyKey},
      decode: (data) =>
          ((data as Map<String, dynamic>)['balance'] as num).toDouble(),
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
