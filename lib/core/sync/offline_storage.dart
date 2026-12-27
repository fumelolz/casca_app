import 'dart:convert';

import 'package:casca_app/core/auth/session_state.dart';
import 'package:casca_app/core/cash_registers/current_shift_model.dart';
import 'package:casca_app/core/database/app_database.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String _sessionKey = 'session';
const String _ownerKey = 'owner';
const String _shiftKey = 'shift';
const String _lastContactKey = 'last_contact';
const String _referrersKey = 'referrers';

const bool offlineSupported = !kIsWeb;

bool allowsOfflineSales(SessionState? session) {
  return offlineSupported &&
      session != null &&
      !session.activeStore.taxesEnabled &&
      session.hasPermission('sale.create');
}

class OfflineStorage {
  const OfflineStorage(this._database);

  final AppDatabase Function() _database;

  Future<SessionState?> readSession() {
    return _read(_sessionKey, (json) => SessionState.fromJson(json));
  }

  Future<void> saveSession(SessionState session) {
    return _attempt((database) async {
      final owner = '${session.account.id}|${session.activeStore.id}';
      await database.transaction(() async {
        if (await database.readValue(_ownerKey) != owner) {
          await database.delete(database.savedProducts).go();
          await database.deleteValues([_shiftKey, _referrersKey]);
          await database.writeValue(_ownerKey, owner);
        }
        await database.writeValue(_sessionKey, jsonEncode(session.toJson()));
      });
    });
  }

  Future<void> clearSession() {
    return _attempt(
      (database) =>
          database.deleteValues([_sessionKey, _shiftKey, _lastContactKey]),
    );
  }

  Future<CurrentShiftModel?> readShift() {
    return _read(_shiftKey, (json) => CurrentShiftModel.fromJson(json));
  }

  Future<void> saveShift(CurrentShiftModel? shift) {
    return _attempt(
      (database) => shift == null
          ? database.deleteValues([_shiftKey])
          : database.writeValue(
              _shiftKey,
              jsonEncode({
                'cashRegisterShiftId': shift.shiftId,
                'cashRegisterName': shift.cashRegisterName,
                'openedAt': shift.openedAt.toIso8601String(),
                'initialAmount': shift.initialAmount,
                'isBlind': shift.isBlind,
                'summary': <String, Object?>{},
              }),
            ),
    );
  }

  Future<List<ReferrerModel>> readReferrers() async {
    final saved = await _read(
      _referrersKey,
      (json) => [
        for (final item in json['items'] as List<Object?>)
          ReferrerModel.fromJson(item as Map<String, dynamic>),
      ],
    );
    return saved ?? const [];
  }

  Future<void> saveReferrers(
    List<ReferrerModel> referrers, {
    required bool Function() stillValid,
  }) {
    return _attempt(
      (database) => database.transaction(() async {
        if (!stillValid()) return;
        await database.writeValue(
          _referrersKey,
          jsonEncode({
            'items': [for (final item in referrers) item.toSavedJson()],
          }),
        );
      }),
    );
  }

  Future<DateTime?> readLastContact() async {
    if (!offlineSupported) return null;
    try {
      final value = await _database().readValue(_lastContactKey);
      return value == null ? null : DateTime.tryParse(value);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLastContact(DateTime value) {
    return _attempt(
      (database) =>
          database.writeValue(_lastContactKey, value.toUtc().toIso8601String()),
    );
  }

  Future<T?> _read<T>(
    String key,
    T Function(Map<String, dynamic> json) decode,
  ) async {
    if (!offlineSupported) return null;
    try {
      final value = await _database().readValue(key);
      if (value == null) return null;
      return decode(jsonDecode(value) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // Estos datos solo permiten abrir y vender sin internet: si el dispositivo no
  // puede guardarlos, la app debe seguir funcionando con internet.
  Future<void> _attempt(
    Future<void> Function(AppDatabase database) action,
  ) async {
    if (!offlineSupported) return;
    try {
      await action(_database());
    } catch (_) {
      return;
    }
  }
}

final offlineStorageProvider = Provider<OfflineStorage>(
  (ref) => OfflineStorage(() => ref.read(appDatabaseProvider)),
);
