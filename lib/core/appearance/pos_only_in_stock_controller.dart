import 'dart:async';

import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PosOnlyInStockController extends Notifier<bool> {
  bool _chosen = false;

  @override
  bool build() {
    _restore();
    return false;
  }

  void select(bool value) {
    _chosen = true;
    state = value;
    unawaited(
      ref
          .read(preferencesStorageProvider)
          .write(PreferencesStorage.posOnlyInStockKey, '$value'),
    );
  }

  Future<void> _restore() async {
    final stored = await ref
        .read(preferencesStorageProvider)
        .read(PreferencesStorage.posOnlyInStockKey);
    if (!ref.mounted || _chosen || stored == null) return;
    state = stored == 'true';
  }
}

final posOnlyInStockProvider = NotifierProvider<PosOnlyInStockController, bool>(
  PosOnlyInStockController.new,
);
