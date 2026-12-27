import 'dart:convert';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/database/app_database.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/core/sync/pending_sale.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String _counterKey = 'offline_number';
const String _offlineSales = '/api/v1/sales/offline';

class PendingSalesRepository {
  const PendingSalesRepository(this._api, this._database);

  final ApiClient _api;
  final AppDatabase Function() _database;

  Future<List<PendingSale>> all(SalesOwner? owner) async {
    if (!offlineSupported || owner == null) return const [];
    final database = _database();
    final rows =
        await (database.select(database.pendingSales)
              ..where(
                (t) =>
                    t.accountId.equals(owner.accountId) &
                    t.storeId.equals(owner.storeId),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    return [for (final row in rows) _toSale(row)];
  }

  Future<PendingSale> save(SalesOwner owner, PendingSaleDraft draft) {
    final database = _database();
    return database.transaction(() async {
      final counter =
          int.parse(await database.readValue(_counterKey) ?? '0') + 1;
      final number = offlineNumber(draft.cashRegisterName, counter);
      final soldOn = draft.soldOn.toUtc().toIso8601String();
      await database.writeValue(_counterKey, '$counter');
      final row = await database
          .into(database.pendingSales)
          .insertReturning(
            PendingSalesCompanion.insert(
              saleKey: draft.saleKey,
              offlineNumber: number,
              accountId: owner.accountId,
              storeId: owner.storeId,
              soldOnUtc: soldOn,
              totalCents: draft.totalCents,
              request: jsonEncode({
                'offlineNumber': number,
                'cashRegisterShiftId': draft.shiftId,
                'soldOnUtc': soldOn,
                'cashReceived': draft.cashReceivedCents / 100,
                'items': draft.items,
                if (draft.referrer case final referrer?) ...{
                  'referrerId': referrer.id,
                  'referrerRatePercent': referrer.ratePercent,
                },
              }),
            ),
          );
      await database.discountStock(draft.soldStock);
      return _toSale(row);
    });
  }

  Future<void> discountStock(Map<String, double> sold) async {
    if (offlineSupported) await _database().discountStock(sold);
  }

  Future<void> send(PendingSale sale) async {
    await _api.post<String>(
      _offlineSales,
      body: sale.request,
      headers: {'Idempotency-Key': sale.saleKey},
      decode: (data) => (data as Map<String, dynamic>)['id'] as String,
    );
  }

  Future<void> delete(PendingSale sale) {
    final database = _database();
    return (database.delete(
      database.pendingSales,
    )..where((t) => t.id.equals(sale.id))).go();
  }

  Future<void> setProblem(PendingSale sale, String? problem) {
    final database = _database();
    return (database.update(database.pendingSales)
          ..where((t) => t.id.equals(sale.id)))
        .write(PendingSalesCompanion(problem: Value(problem)));
  }

  PendingSale _toSale(PendingSaleRow row) {
    return PendingSale(
      id: row.id,
      saleKey: row.saleKey,
      offlineNumber: row.offlineNumber,
      soldOn: DateTime.parse(row.soldOnUtc),
      totalCents: row.totalCents,
      request: jsonDecode(row.request) as Map<String, dynamic>,
      problem: row.problem,
    );
  }
}

final pendingSalesRepositoryProvider = Provider<PendingSalesRepository>(
  (ref) => PendingSalesRepository(
    ref.watch(apiClientProvider),
    () => ref.read(appDatabaseProvider),
  ),
);

final salesOwnerProvider = Provider<SalesOwner?>(
  (ref) => ref.watch(
    authControllerProvider.select((s) {
      final session = s.session;
      return session == null
          ? null
          : (accountId: session.account.id, storeId: session.activeStore.id);
    }),
  ),
);

class PendingSalesController extends Notifier<List<PendingSale>> {
  @override
  List<PendingSale> build() {
    ref.watch(salesOwnerProvider);
    Future.microtask(reload);
    return const [];
  }

  Future<void> reload() async {
    if (!ref.mounted) return;
    final owner = ref.read(salesOwnerProvider);
    try {
      final sales = await ref.read(pendingSalesRepositoryProvider).all(owner);
      if (ref.mounted && ref.read(salesOwnerProvider) == owner) state = sales;
    } catch (_) {
      return;
    }
  }
}

final pendingSalesProvider =
    NotifierProvider<PendingSalesController, List<PendingSale>>(
      PendingSalesController.new,
    );
