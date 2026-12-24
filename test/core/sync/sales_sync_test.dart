import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/sync/pending_sale.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/offline_app.dart';
import '../network/fake_http_adapter.dart';

const _owner = (accountId: 'a1', storeId: 's1');

PendingSaleDraft _draft(String key) => PendingSaleDraft(
  saleKey: key,
  cashRegisterName: 'Caja 1',
  shiftId: 'turno',
  soldOn: DateTime.utc(2026, 12, 24, 17),
  totalCents: 2000,
  cashReceivedCents: 5000,
  items: const [],
  soldStock: const {},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OfflineServer server;
  late ProviderContainer container;

  Future<void> start() async {
    container = offlineContainer(server);
    addTearDown(container.dispose);
    await openApp(container);
    container.listen(pendingSalesProvider, (_, _) {});
    container.listen(salesSyncProvider, (_, _) {});
    await settle();
  }

  Future<void> save(List<String> keys, {SalesOwner owner = _owner}) async {
    for (final key in keys) {
      await container
          .read(pendingSalesRepositoryProvider)
          .save(owner, _draft(key));
    }
    await container.read(pendingSalesProvider.notifier).reload();
  }

  Future<void> wake() async {
    await container.read(salesSyncProvider.notifier).wake();
    await settle();
  }

  List<Object?> keysSent() => [
    for (final request in server.sent('/sales/offline'))
      request.headers['Idempotency-Key'],
  ];

  List<PendingSale> pending() => container.read(pendingSalesProvider);

  setUp(() => server = OfflineServer());

  test('envía en orden y quita solo lo confirmado', () async {
    await start();
    await save(['k1', 'k2', 'k3']);
    expect(pending().map((sale) => sale.offlineNumber), [
      'C1-0001',
      'C1-0002',
      'C1-0003',
    ]);

    await wake();

    expect(keysSent(), ['k1', 'k2', 'k3']);
    expect(pending(), isEmpty);
    expect(container.read(salesSyncProvider).completed, 1);
    expect(server.sent('/sales/offline').first.data, {
      'offlineNumber': 'C1-0001',
      'cashRegisterShiftId': 'turno',
      'soldOnUtc': '2026-12-24T17:00:00.000Z',
      'cashReceived': 50.0,
      'items': <Object?>[],
    });
  });

  test('una venta rechazada guarda el motivo y no bloquea', () async {
    server.onOfflineSale = (request) async =>
        request.headers['Idempotency-Key'] == 'k1'
        ? rejected(403, 'No tienes permiso.')
        : saleRegistered();
    await start();
    await save(['k1', 'k2']);

    await wake();

    expect(pending().single.problem, 'No tienes permiso.');
    expect(keysSent(), ['k1', 'k2']);

    server.onOfflineSale = null;
    await container.read(salesSyncProvider.notifier).retry(pending().single);
    await settle();

    expect(keysSent(), ['k1', 'k2', 'k1']);
    expect(pending(), isEmpty);
  });

  test('con el servidor fallando la venta sigue pendiente', () async {
    server.onOfflineSale = (_) async => jsonResponse({'title': 'Error'}, 500);
    await start();
    await save(['k1', 'k2']);

    await wake();

    expect(keysSent(), ['k1']);
    expect(pending().map((sale) => sale.hasProblem), [false, false]);
  });

  test('una respuesta que no es del servidor no borra la venta', () async {
    server.onOfflineSale = (_) async => jsonResponse('<html></html>', 200);
    await start();
    await save(['k1']);

    await wake();

    expect(pending(), hasLength(1));
  });

  test('sin internet no envía y al volver envía solo', () async {
    await start();
    await save(['k1']);
    server.online = false;
    container.read(connectionProvider.notifier).lost();
    await wake();
    expect(keysSent(), isEmpty);

    server.online = true;
    await container.read(authControllerProvider.notifier).refreshSession();
    await settle();

    expect(keysSent(), ['k1']);
    expect(pending(), isEmpty);
  });

  test('no envía las ventas de otro usuario ni de otra sucursal', () async {
    await start();
    await save(['k1'], owner: (accountId: 'a2', storeId: 's1'));
    await save(['k2'], owner: (accountId: 'a1', storeId: 's2'));

    await wake();

    expect(keysSent(), isEmpty);
    expect(pending(), isEmpty);
    expect(
      await container.read(pendingSalesRepositoryProvider).all((
        accountId: 'a2',
        storeId: 's1',
      )),
      hasLength(1),
    );
  });

  test('si la sesión se vence deja de enviar y conserva la venta', () async {
    server.onOfflineSale = (_) async => rejected(401, 'Sesión vencida.');
    await start();
    await save(['k1']);

    await wake();

    expect(
      await container.read(pendingSalesRepositoryProvider).all(_owner),
      hasLength(1),
    );
  });
}
