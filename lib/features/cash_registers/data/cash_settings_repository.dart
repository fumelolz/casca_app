import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String _settings = '/api/v1/cash-registers/settings';

class CashSettingsRepository {
  const CashSettingsRepository(this._api);

  final ApiClient _api;

  Future<bool> getBlindClose() {
    return _api.get(
      _settings,
      decode: (data) => (data as Map<String, dynamic>)['blindClose'] as bool,
    );
  }

  Future<void> setBlindClose(bool enabled) {
    return _api.put(_settings, body: {'blindClose': enabled}, decode: (_) {});
  }
}

final cashSettingsRepositoryProvider = Provider<CashSettingsRepository>(
  (ref) => CashSettingsRepository(ref.watch(apiClientProvider)),
);
