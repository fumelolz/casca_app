import 'dart:async';

import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/cash_registers/current_shift_repository.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:casca_app/features/pos/data/saved_catalog_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration catalogRefreshInterval = Duration(minutes: 15);

class SavedCatalogController extends Notifier<void> {
  bool _downloading = false;

  @override
  void build() {
    ref.watch(salesOwnerProvider);
    if (!ref.watch(offlineSalesEnabledProvider)) return;

    ref.listen(
      salesSyncProvider.select((sync) => sync.completed),
      (_, _) => _download(),
    );
    final timer = Timer.periodic(catalogRefreshInterval, (_) => _download());
    ref.onDispose(timer.cancel);
    Future.microtask(_prepare);
  }

  Future<void> _prepare() async {
    if (!ref.mounted || !ref.read(connectionProvider)) return;
    try {
      await loadShift(
        ref.read(currentShiftRepositoryProvider),
        ref.read(offlineStorageProvider),
      );
    } catch (_) {
      if (!ref.mounted) return;
    }
    await _download();
  }

  Future<void> _download() async {
    if (_downloading || !ref.mounted || !ref.read(connectionProvider)) return;
    _downloading = true;
    final owner = ref.read(salesOwnerProvider);
    try {
      await ref
          .read(savedCatalogRepositoryProvider)
          .download(
            stillValid: () =>
                ref.mounted && ref.read(salesOwnerProvider) == owner,
          );
    } catch (_) {
      return;
    } finally {
      _downloading = false;
    }
  }
}

final savedCatalogProvider = NotifierProvider<SavedCatalogController, void>(
  SavedCatalogController.new,
);
