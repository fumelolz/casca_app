import 'dart:async';

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/cash_registers/current_shift_model.dart';
import 'package:casca_app/core/layout/topbar.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/core/sync/pending_sale.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:casca_app/features/pos/data/saved_catalog_repository.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/presentation/pages/pos_page.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_sale_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/saved_catalog_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/offline_app.dart';

const _owner = (accountId: 'a1', storeId: 's1');

class _App {
  _App(this.tester, this.server) : container = offlineContainer(server);

  final WidgetTester tester;
  final OfflineServer server;
  final ProviderContainer container;

  Future<T> wait<T>(Future<T> future) async {
    var done = false;
    future.whenComplete(() => done = true).ignore();
    for (var i = 0; i < 100 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(done, isTrue, reason: 'La operación no terminó');
    return future;
  }

  Future<void> open() async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await wait(
      container.read(authControllerProvider.notifier).restoreSession(),
    );
    await wait(
      container
          .read(savedCatalogRepositoryProvider)
          .download(stillValid: () => true),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CascaTheme.light,
          home: const Scaffold(
            body: Column(
              children: [
                Topbar(isMobile: false),
                Expanded(child: PosPage()),
              ],
            ),
          ),
        ),
      ),
    );
    await pump();
  }

  Future<void> pump() async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> goOffline() async {
    server.online = false;
    container.read(connectionProvider.notifier).lost();
    await pump();
  }

  Future<void> goOnline() async {
    server.online = true;
    await wait(container.read(salesSyncProvider.notifier).wake());
    await pump();
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await pump();
  }

  Future<void> charge(String total) async {
    await tap(find.text('Cobrar \$$total.00'));
    await tap(find.text('\$$total'));
    await tap(find.text('Recibir'));
  }

  Future<List<PendingSale>> pending() =>
      wait(container.read(pendingSalesRepositoryProvider).all(_owner));

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
  }
}

Finder _card(String id) => find.byKey(ValueKey('pos-item-$id'));

void main() {
  late OfflineServer server;

  setUp(() => server = OfflineServer());

  testWidgets('cobra sin internet y envía la venta al volver', (tester) async {
    final app = _App(tester, server);
    await app.open();
    expect(find.textContaining('Sin internet'), findsNothing);

    await app.goOffline();
    expect(find.text('Sin internet'), findsOneWidget);
    await app.tap(_card('refresco'));
    await app.tap(find.text('Cobrar \$20.00'));
    expect(find.text(offlineCashOnlyMessage), findsOneWidget);
    expect(find.text('Transferencia'), findsNothing);
    await app.tap(find.text('\$20'));
    await app.tap(find.text('Recibir'));

    expect(find.text('Folio provisional: C1-0001'), findsOneWidget);
    expect(
      find.text('Venta guardada. Se enviará cuando vuelva el internet.'),
      findsOneWidget,
    );
    expect(server.sent('/sales'), isEmpty);
    await app.tap(find.text('Nueva venta'));
    expect(find.text('Sin internet · 1 venta pendiente'), findsOneWidget);

    final saved = (await app.pending()).single;
    expect(saved.request['cashRegisterShiftId'], 'turno');
    expect(saved.request['cashReceived'], 20);
    expect(saved.request['items'], [
      {
        'productId': 'p-refresco',
        'productVariantId': 'v-refresco',
        'sellableItemId': 'u-refresco',
        'quantity': 1.0,
        'unitPrice': 20.0,
      },
    ]);

    await app.goOnline();
    expect(await app.pending(), isEmpty);
    expect(find.textContaining('pendiente'), findsNothing);
    await app.close();
  });

  testWidgets('sin internet elige un referidor guardado y lo envía al volver', (
    tester,
  ) async {
    server.session = sessionJson(
      extraPermissions: ['referrer.select', 'referrer.paycommissions'],
    );
    server.referrers = [
      {'id': 'r1', 'name': 'Juan Pérez', 'ratePercent': 15, 'active': true},
      {'id': 'r2', 'name': 'Ana López', 'ratePercent': 10, 'active': true},
    ];
    final app = _App(tester, server);
    await app.open();
    app.container.listen(savedCatalogProvider, (_, _) {});
    await app.pump();
    await app.goOffline();
    await app.tap(_card('refresco'));
    await app.tap(find.text('Agregar referidor'));
    expect(find.text('Ana López'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'perez');
    await app.pump();
    expect(find.text('Ana López'), findsNothing);
    await app.tap(find.text('Juan Pérez'));
    await app.charge('20');

    expect(find.text('Comisión de Juan Pérez: \$3.00'), findsOneWidget);
    expect(find.text('Para pagarla necesitas internet.'), findsOneWidget);
    expect(find.text('Pagar comisión'), findsNothing);
    await app.goOnline();
    final sent = server.sent('/sales/offline').single.data as Map;
    expect(sent['referrerId'], 'r1');
    expect(sent['referrerRatePercent'], 15);
    await app.close();
  });

  testWidgets('si el servidor tarda 10 segundos guarda la venta con la misma '
      'clave', (tester) async {
    server.onSale = (_) => Completer<ResponseBody>().future;
    final app = _App(tester, server);
    await app.open();
    await app.tap(_card('refresco'));
    await app.charge('20');
    expect(find.text('Folio provisional: C1-0001'), findsNothing);

    await tester.pump(onlineSaleLimit);
    await app.pump();

    expect(find.text('Folio provisional: C1-0001'), findsOneWidget);
    expect(
      (await app.pending()).single.saleKey,
      server.sent('/sales').single.headers['Idempotency-Key'],
    );
    await app.close();
  });

  testWidgets('con internet un rechazo no se guarda como pendiente', (
    tester,
  ) async {
    server.onSale = (_) async => rejected(400, 'Sin existencias.');
    final app = _App(tester, server);
    await app.open();
    await app.tap(_card('refresco'));
    await app.charge('20');

    expect(find.text('Sin existencias.'), findsOneWidget);
    expect(await app.pending(), isEmpty);
    await app.close();
  });

  testWidgets('sin internet no vende productos sin precio', (tester) async {
    final app = _App(tester, server);
    await app.open();
    await app.goOffline();

    await app.tap(_card('gratis'));

    expect(find.text(offlineNoPriceMessage), findsOneWidget);
    expect(app.container.read(cartProvider).lines, isEmpty);
    await app.close();
  });

  testWidgets('sin internet vende más de lo que decían las existencias', (
    tester,
  ) async {
    server.products = [productJson('refresco', 'Refresco', stock: 1)];
    final app = _App(tester, server);
    await app.open();
    await app.goOffline();

    await app.tap(_card('refresco'));
    await app.tap(_card('refresco'));

    expect(find.text('Cobrar \$40.00'), findsOneWidget);
    await app.close();
  });

  testWidgets('pasadas 72 horas no deja cobrar', (tester) async {
    final app = _App(tester, server);
    await app.open();
    await app.tap(_card('refresco'));
    app.container.read(connectionProvider.notifier).forgetLastContact();
    await app.goOffline();

    expect(find.text(offlineExpiredMessage), findsWidgets);
    await app.tap(find.text('Cobrar \$20.00'));
    expect(find.text('Registrar Venta'), findsNothing);
    await app.close();
  });

  testWidgets('en una tienda con impuestos no guarda ventas', (tester) async {
    server.session = sessionJson(taxesEnabled: true);
    final app = _App(tester, server);
    await app.open();
    await app.goOffline();

    expect(find.textContaining('Sin internet'), findsNothing);
    await app.close();
  });

  testWidgets('la venta rechazada muestra el motivo y se reintenta', (
    tester,
  ) async {
    server.onOfflineSale = (_) async => rejected(403, 'No tienes permiso.');
    final app = _App(tester, server);
    await app.open();
    await app.goOffline();
    await app.tap(_card('refresco'));
    await app.charge('20');
    await app.tap(find.text('Nueva venta'));
    await app.goOnline();

    await app.tap(find.text('1 venta con problema'));
    expect(find.text('No tienes permiso.'), findsOneWidget);
    server.onOfflineSale = null;
    await app.tap(find.text('Reintentar'));

    expect(find.text('No hay ventas pendientes.'), findsOneWidget);
    expect(await app.pending(), isEmpty);
    await app.close();
  });

  testWidgets('no cierra sesión con ventas sin enviar', (tester) async {
    final app = _App(tester, server);
    await app.open();
    await app.goOffline();
    await app.tap(_card('refresco'));
    await app.charge('20');
    await app.tap(find.text('Nueva venta'));

    await app.tap(find.bySemanticsLabel('Menú de cuenta').first);
    await app.tap(find.text('Cerrar sesión'));

    expect(find.text(unsentSalesMessage(1)), findsOneWidget);
    expect(server.sent('/auth/logout'), isEmpty);
    await app.close();
  });

  testWidgets('el corte pide internet y luego enviar las ventas', (
    tester,
  ) async {
    server.onOfflineSale = (_) async => rejected(500, 'Error');
    final app = _App(tester, server);
    await app.open();
    await app.goOffline();
    await app.tap(_card('refresco'));
    await app.charge('20');
    await app.tap(find.text('Nueva venta'));

    Future<void> close() async {
      await app.tap(find.bySemanticsLabel('Acciones del turno').first);
      await app.tap(find.text('Corte de caja'));
    }

    await close();
    expect(find.text(needsConnectionMessage), findsOneWidget);
    await app.tap(find.text('Entendido'));

    await app.goOnline();
    await close();
    expect(find.text(unsentSalesMessage(1)), findsOneWidget);
    await app.close();
  });

  test('el turno guardado conserva lo necesario para vender', () async {
    final container = offlineContainer(server);
    addTearDown(container.dispose);
    final storage = container.read(offlineStorageProvider);
    await storage.saveShift(
      CurrentShiftModel.fromJson(const {
        'cashRegisterShiftId': 't',
        'cashRegisterName': 'Caja 2',
        'openedAt': '2026-12-24T09:00:00Z',
        'initialAmount': 10,
        'summary': <String, Object?>{},
      }),
    );
    final shift = await storage.readShift();
    expect(shift?.shiftId, 't');
    expect(shift?.cashRegisterName, 'Caja 2');
  });
}
