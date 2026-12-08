import 'dart:async';

import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PosShowImagesController extends Notifier<bool> {
  bool _chosen = false;

  @override
  bool build() {
    _restore();
    return true;
  }

  void select(bool value) {
    _chosen = true;
    state = value;
    unawaited(
      ref
          .read(preferencesStorageProvider)
          .write(PreferencesStorage.posShowImagesKey, '$value'),
    );
  }

  Future<void> _restore() async {
    final stored = await ref
        .read(preferencesStorageProvider)
        .read(PreferencesStorage.posShowImagesKey);
    if (!ref.mounted || _chosen || stored == null) return;
    state = stored == 'true';
  }
}

final posShowImagesProvider = NotifierProvider<PosShowImagesController, bool>(
  PosShowImagesController.new,
);
