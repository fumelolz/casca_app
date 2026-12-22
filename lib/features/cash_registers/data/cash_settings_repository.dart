import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String _settings = '/api/v1/cash-registers/settings';
const int defaultReturnWindowDays = 30;

class CashSettings {
  const CashSettings({
    required this.blindClose,
    required this.returnWindowDays,
  });

  factory CashSettings.fromJson(Map<String, dynamic> json) {
    return CashSettings(
      blindClose: json['blindClose'] as bool,
      returnWindowDays:
          json['returnWindowDays'] as int? ?? defaultReturnWindowDays,
    );
  }

  final bool blindClose;
  final int returnWindowDays;
}

class CashSettingsRepository {
  const CashSettingsRepository(this._api);

  final ApiClient _api;

  Future<CashSettings> getSettings() {
    return _api.get(
      _settings,
      decode: (data) => CashSettings.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> setBlindClose(bool enabled) {
    return _api.put(_settings, body: {'blindClose': enabled}, decode: (_) {});
  }

  Future<void> setReturnWindowDays(CashSettings current, int days) {
    return _api.put(
      _settings,
      body: {'blindClose': current.blindClose, 'returnWindowDays': days},
      decode: (_) {},
    );
  }
}

final cashSettingsRepositoryProvider = Provider<CashSettingsRepository>(
  (ref) => CashSettingsRepository(ref.watch(apiClientProvider)),
);
