import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration _clockInterval = Duration(minutes: 1);

final offlineSalesEnabledProvider = Provider<bool>(
  (ref) => ref.watch(
    authControllerProvider.select((s) => allowsOfflineSales(s.session)),
  ),
);

final offlineModeProvider = Provider<bool>(
  (ref) =>
      ref.watch(offlineSalesEnabledProvider) && !ref.watch(connectionProvider),
);

final offlineTimeLeftProvider = Provider.autoDispose<Duration>((ref) {
  if (!ref.watch(offlineModeProvider)) return offlineLimit;
  final clock = Timer(_clockInterval, ref.invalidateSelf);
  ref.onDispose(clock.cancel);
  return offlineTimeLeft(
    ref.read(connectionProvider.notifier).lastContact,
    DateTime.now(),
  );
});
