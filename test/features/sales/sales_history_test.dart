import 'dart:typed_data';

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/core/printing/ticket_renderer.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:casca_app/features/sales/presentation/pages/sale_detail_page.dart';
import 'package:casca_app/features/sales/presentation/pages/sales_history_page.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_items_card.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_more_button.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/fake_http_adapter.dart';
import '../../support/combo_json.dart';
import '../../support/fake_auth_repository.dart';

class _FakePrinter implements DevicePrinter {
  final sent = <Uint8List>[];

  @override
  bool get supported => true;

  @override
  PrinterTransport get transport => PrinterTransport.usb;

  @override
  Stream<PrinterDevice> scan() => const Stream.empty();

  @override
  Future<void> send(String deviceId, Uint8List data) async => sent.add(data);
}

class _Storage extends PreferencesStorage {
  @override
  Future<String?> read(String key) async {
    return key == PreferencesStorage.ticketPrinterKey
        ? '{"deviceId":"POS-80C","paperWidthMm":58}'
        : null;
  }
}

class _Server {
  bool fail = false;
  bool cancelled = false;
  bool canCancel = false;
  bool rejectCancel = false;
  bool debitPayment = false;
  bool canReturn = false;
  bool combo = false;
  bool returned = false;
  bool canAddReferrer = false;
  bool referred = false;
  String? unavailableReason;
  final requests = <RequestOptions>[];

  Future<ResponseBody> handle(RequestOptions options) async {
    requests.add(options);
    if (fail) return jsonResponse({'message': 'Venta no encontrada'}, 404);

    if (options.path == '/api/v1/sales/v1/returns') returned = true;
    if (options.path == '/api/v1/sales/v1/referrer') referred = true;

    if (options.path == '/api/v1/referrers') {
      return jsonResponse({
        'data': [
          {'id': 'r1', 'name': 'Juan Pérez', 'ratePercent': 15, 'active': true},
        ],
      }, 200);
    }

    if (combo && options.path == '/api/v1/sales/v1') {
      return jsonResponse({
        'data': returned
            ? comboSaleJson(returned: 1, returns: [comboReturnJson()])
            : comboSaleJson(),
      }, 200);
    }

    if (options.path == '/api/v1/sales/v1/cancel') {
      if (rejectCancel) {
        return jsonResponse({'message': 'El turno ya está cerrado.'}, 409);
      }
      cancelled = true;
      return jsonResponse({'message': 'Venta cancelada'}, 200);
    }

    if (options.path == '/api/v1/sales') {
      final found = !options.queryParameters.containsKey('q');
      return jsonResponse({
        'data': {
          'items': [
            if (found)
              {
                'id': 'v1',
                'saleNumber': 'V0000000001',
                'status': 0,
                'payments': [
                  {'method': 0, 'amount': 60},
                  {'method': 3, 'amount': 40},
                ],
                'totalAmount': 100,
                'createdOnUtc': '2026-11-24T16:00:00Z',
              },
          ],
          'page': 1,
          'pageSize': 10,
          'totalCount': found ? 1 : 0,
          'totalPages': 1,
          'hasNextPage': false,
          'hasPreviousPage': false,
        },
      }, 200);
    }

    return jsonResponse({
      'data': {
        'id': 'v1',
        'saleNumber': 'V0000000001',
        'status': cancelled ? 1 : 0,
        'canCancel': canCancel && !cancelled,
        'cancelUnavailableReason': unavailableReason,
        'history': [
          if (cancelled)
            {
              'type': 'Cancelled',
              'occurredOnUtc': '2026-11-24T17:00:00Z',
              'userName': 'Ana',
              'location': 'Sucursal Principal',
            },
          {
            'type': 'Payment',
            'occurredOnUtc': '2026-11-24T16:00:00Z',
            'userName': 'Daniel P.',
            'location': 'Caja Principal',
            'amount': 100,
            'method': 0,
          },
          {
            'type': 'SaleCreated',
            'occurredOnUtc': '2026-11-24T16:00:00Z',
            'userName': 'Daniel P.',
            'location': 'Sucursal Principal',
          },
        ],
        'canReturn': canReturn && !returned,
        'canAddReferrer': canAddReferrer && !referred,
        if (referred)
          'commission': {
            'id': 'k1',
            'referrerId': 'r1',
            'referrerName': 'Juan Pérez',
            'amount': 15,
            'ratePercent': 15,
            'discounted': 0,
            'status': 1,
          },
        'refundableByMethod': [
          if (debitPayment) ...[
            {'method': 0, 'amount': 60},
            {'method': 3, 'amount': 40},
          ] else
            {'method': 0, 'amount': 100},
        ],
        if (returned)
          'returns': [
            {
              'id': 'r1',
              'returnNumber': 'D0000000001',
              'createdOnUtc': '2026-11-25T16:00:00Z',
              'createdByUserName': 'Ana',
              'reason': 'Llegó roto',
              'total': 50,
              'items': [
                {
                  'saleItemId': 'i1',
                  'displayName': 'Playera azul',
                  'quantity': 1,
                  'refundAmount': 50,
                  'restock': false,
                },
              ],
              'refunds': [
                {'method': 0, 'amount': 50},
              ],
            },
          ],
        if (cancelled) ...{
          'cancelledByUserName': 'Ana',
          'cancelledOnUtc': '2026-11-24T17:00:00Z',
          'cancellationReason': 'Error de captura',
        },
        'payments': [
          if (debitPayment) ...[
            {'method': 0, 'amount': 60},
            {'method': 3, 'amount': 40},
          ] else
            {
              'method': 0,
              'amount': 100,
              'cashReceived': 500,
              'changeGiven': 400,
            },
        ],
        'subtotal': 86.21,
        'totalAmount': 100,
        'notes': 'Entregar mañana',
        'createdOnUtc': '2026-11-24T16:00:00Z',
        'items': [
          {
            'id': 'i1',
            'displayName': 'Playera azul',
            'saleUnitName': 'Pieza',
            'quantity': 2,
            'unitPrice': 50,
            'subtotal': 86.21,
            'total': 100,
            'returnedQuantity': returned ? 1 : 0,
          },
        ],
      },
    }, 200);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Server server, {
  String location = AppRoutes.sales,
  double width = 1200,
  _FakePrinter? printer,
  List<List<TicketBlock>>? printed,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = FakeHttpAdapter(server.handle);
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(
        FakeAuthRepository(hasSession: true, session: fullAccessSession()),
      ),
      if (printer != null) ...[
        devicePrinterProvider.overrideWithValue(printer),
        preferencesStorageProvider.overrideWithValue(_Storage()),
        ticketEncoderProvider.overrideWithValue((blocks, paper) async {
          printed?.add(blocks);
          return Uint8List(1);
        }),
      ],
      apiClientProvider.overrideWithValue(ApiClient(dio, DefaultCookieJar())),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.notifier).restoreSession();

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: AppRoutes.sales,
        builder: (_, _) => const Scaffold(body: SalesHistoryPage()),
      ),
      GoRoute(
        path: AppRoutes.saleDetail,
        builder: (_, state) => Scaffold(
          body: SaleDetailPage(
            saleId: state.pathParameters['saleId']!,
            shiftId: state.uri.queryParameters[AppRoutes.saleShiftParameter],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.shiftDetail,
        builder: (_, state) => Text('Turno ${state.pathParameters['shiftId']}'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: CascaTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _returnQuantity() => find.descendant(
  of: find.byType(CascaQuantityStepper),
  matching: find.byType(TextField),
);

Finder _input(String hint) => find.byWidgetPredicate(
  (widget) => widget is CascaInput && widget.hintText == hint,
);

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byType(CascaMoreButton).first);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(CascaInput), text);
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pide las ventas recientes y abre el detalle', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    expect(server.requests.single.queryParameters, {
      'sort': 'createdOnUtc',
      'order': 'desc',
      'page': 1,
      'pageSize': 10,
    });
    expect(find.text('Mixto'), findsOneWidget);

    await tester.tap(find.text('V0000000001'));
    await tester.pumpAndSettle();

    expect(server.requests.last.path, '/api/v1/sales/v1');
    expect(find.text('Playera azul'), findsOneWidget);
    expect(find.text('Descripción'), findsOneWidget);
    expect(find.text('Pieza'), findsOneWidget);
    expect(find.text('SKU: —'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Sin foto')), findsWidgets);
    expect(find.text('Venta mostrador'), findsOneWidget);
    expect(find.text('\$400.00'), findsOneWidget);
    expect(find.text('Entregar mañana'), findsOneWidget);
  });

  testWidgets('busca por número y conserva la búsqueda al volver', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server);

    await _search(tester, ' V999 ');

    expect(server.requests.last.queryParameters['q'], 'V999');
    expect(find.text('No hay una venta con ese folio.'), findsOneWidget);
  });

  testWidgets('ordena por fecha y vuelve al orden reciente', (tester) async {
    final server = _Server();
    await _pump(tester, server);
    Future<Map<String, dynamic>> sortByDate() async {
      await tester.tap(find.bySemanticsLabel('Ordenar por Fecha'));
      await tester.pumpAndSettle();
      return server.requests.last.queryParameters;
    }

    expect((await sortByDate())['order'], 'asc');
    expect((await sortByDate())['order'], 'desc');
  });

  testWidgets('en teléfono compacta cada producto', (tester) async {
    await _pump(
      tester,
      _Server(),
      location: AppRoutes.saleDetailFor('v1'),
      width: 360,
    );

    expect(find.text('Precio'), findsNothing);
    expect(find.text('2 Pieza × \$50.00'), findsOneWidget);
  });

  testWidgets('muestra quién canceló la venta y el motivo', (tester) async {
    await _pump(
      tester,
      _Server()..cancelled = true,
      location: AppRoutes.saleDetailFor('v1'),
      width: 360,
    );

    expect(find.text('Cancelada'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Error de captura'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 1200.0]) {
    testWidgets('cancela con motivo y actualiza el detalle a $width', (
      tester,
    ) async {
      final server = _Server()..canCancel = true;
      await _pump(
        tester,
        server,
        location: AppRoutes.saleDetailFor('v1'),
        width: width,
      );
      Iterable<RequestOptions> posts() =>
          server.requests.where((request) => request.method == 'POST');

      await _openMenu(tester);
      await tester.tap(find.text('Cancelar venta'));
      await tester.pumpAndSettle();
      expect(find.text('Devuelve al cliente'), findsOneWidget);

      await tester.enterText(find.byType(CascaInput), '   ');
      await tester.tap(find.text('Confirmar cancelación'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe el motivo'), findsOneWidget);
      expect(posts(), isEmpty);

      await tester.enterText(find.byType(CascaInput), ' Error de captura ');
      await tester.tap(find.text('Confirmar cancelación'));
      await tester.pumpAndSettle();

      expect(posts().single.path, '/api/v1/sales/v1/cancel');
      expect(posts().single.data, {
        'reason': 'Error de captura',
        'externalRefundConfirmed': false,
      });
      expect(find.text('Confirmar cancelación'), findsNothing);
      expect(find.text('Cancelada'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [360.0, 1200.0]) {
    testWidgets('registra una devolución dañada en efectivo a $width', (
      tester,
    ) async {
      final server = _Server()..canReturn = true;
      await _pump(
        tester,
        server,
        location: AppRoutes.saleDetailFor('v1'),
        width: width,
      );
      Iterable<RequestOptions> posts() =>
          server.requests.where((request) => request.method == 'POST');

      await _openMenu(tester);
      await tester.tap(find.text('Registrar devolución'));
      await tester.pumpAndSettle();
      expect(find.text('¿Cómo quieres devolver la venta?'), findsOneWidget);
      await tester.tap(find.text('Devolución parcial'));
      await tester.pumpAndSettle();
      expect(find.text('Quedan 2 de 2 Pieza'), findsOneWidget);

      await tester.enterText(_returnQuantity(), '1');
      await tester.pumpAndSettle();
      expect(find.text(r'$50.00'), findsWidgets);
      await tester.tap(find.byType(CascaSelect<bool>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dañados, no regresan').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        _input('¿Por qué regresa el producto?'),
        'Llegó roto',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CascaButton, 'Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Sale de tu caja'), findsOneWidget);
      expect(posts(), isEmpty);
      await tester.tap(find.widgetWithText(CascaButton, r'Reembolsar $50.00'));
      await tester.pumpAndSettle();

      expect(posts().single.path, '/api/v1/sales/v1/returns');
      expect(posts().single.data, {
        'reason': 'Llegó roto',
        'lines': [
          {'saleItemId': 'i1', 'quantity': 1.0, 'restock': false},
        ],
        'refunds': [
          {'method': 0, 'amount': 50.0},
        ],
        'externalRefundConfirmed': false,
      });
      expect(find.text('¡Devolución registrada!'), findsOneWidget);
      expect(find.text('Ticket D0000000001'), findsOneWidget);
      expect(find.text('Efectivo a entregar'), findsOneWidget);
      expect(find.text('Imprimir ticket'), findsOneWidget);
      await tester.tap(find.widgetWithText(CascaButton, 'Listo'));
      await tester.pumpAndSettle();
      expect(find.text('Devueltos'), findsOneWidget);
      expect(find.text('Devolución D0000000001'), findsOneWidget);
      expect(find.text('Total actualizado'), findsOneWidget);
      expect(find.text('Vendidos'), findsOneWidget);
      expect(find.text(r'$50.00'), findsWidgets);
      expect(find.text('Llegó roto'), findsNothing);
      await tester.ensureVisible(find.byType(CascaMoreButton).last);
      await tester.tap(find.byType(CascaMoreButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver motivo'));
      await tester.pumpAndSettle();
      expect(find.text('Motivo de la devolución D0000000001'), findsOneWidget);
      expect(find.text('Llegó roto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'la devolución total llena todo y si el efectivo no alcanza pide confirmar el débito',
    (tester) async {
      final server = _Server()
        ..canReturn = true
        ..debitPayment = true;
      await _pump(tester, server, location: AppRoutes.saleDetailFor('v1'));

      await _openMenu(tester);
      await tester.tap(find.text('Registrar devolución'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devolución total'));
      await tester.pumpAndSettle();
      expect(find.text(r'$100.00'), findsWidgets);
      expect(find.text('¿Qué pasa con los productos?'), findsOneWidget);
      expect(find.byType(CascaSelect<bool>), findsOneWidget);
      final next = find.widgetWithText(CascaButton, 'Continuar');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('Escribe el motivo'), findsOneWidget);
      await tester.enterText(_input('¿Por qué regresa el producto?'), 'Talla');
      await tester.tap(next);
      await tester.pumpAndSettle();

      expect(find.text(r'Pagó $60.00 · Sale de tu caja'), findsOneWidget);
      expect(
        find.text(
          'Al reembolsar confirmas que devolviste por fuera de Casca lo de transferencia o tarjeta.',
        ),
        findsOneWidget,
      );
      final register = find.widgetWithText(CascaButton, r'Reembolsar $100.00');
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pumpAndSettle();

      final post = server.requests.singleWhere((r) => r.method == 'POST');
      expect((post.data as Map)['refunds'], [
        {'method': 0, 'amount': 60.0},
        {'method': 3, 'amount': 40.0},
      ]);
      expect((post.data as Map)['externalRefundConfirmed'], isTrue);
    },
  );

  testWidgets('devuelve un combo completo y elige el destino por producto', (
    tester,
  ) async {
    final server = _Server()..combo = true;
    await _pump(
      tester,
      server,
      location: AppRoutes.saleDetailFor('v1'),
      width: 360,
    );
    expect(find.text('Combo de alitas'), findsOneWidget);
    expect(find.text('Orden de alitas'), findsNothing);

    await _openMenu(tester);
    await tester.tap(find.text('Registrar devolución'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devolución parcial'));
    await tester.pumpAndSettle();
    expect(find.text('Quedan 2 de 2 Combo'), findsOneWidget);
    await tester.enterText(_returnQuantity().last, '1');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('destino-i-alitas')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dañados, no regresan').last);
    await tester.pumpAndSettle();
    await tester.enterText(_input('¿Por qué regresa el producto?'), 'Frío');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CascaButton, 'Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CascaButton, r'Reembolsar $159.00'));
    await tester.pumpAndSettle();

    final sent = server.requests.singleWhere((r) => r.method == 'POST');
    expect((sent.data as Map)['lines'], [
      {'saleItemId': 'i-alitas', 'quantity': 2.0, 'restock': false},
      {'saleItemId': 'i-coca', 'quantity': 1.0, 'restock': true},
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('muestra el historial de la venta', (tester) async {
    await _pump(
      tester,
      _Server()..cancelled = true,
      location: AppRoutes.saleDetailFor('v1'),
    );

    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('Venta registrada'), findsOneWidget);
    expect(find.text(r'Cobro de $100.00 en efectivo'), findsOneWidget);
    expect(find.text('Daniel P. en Caja Principal'), findsOneWidget);
    expect(find.text('Ana en Sucursal Principal'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Venta cancelada').last).dy,
      lessThan(tester.getTopLeft(find.text('Venta registrada')).dy),
    );
  });

  testWidgets('si no se puede devolver explica el motivo', (tester) async {
    await _pump(tester, _Server(), location: AppRoutes.saleDetailFor('v1'));
    expect(find.byType(CascaMoreButton), findsOneWidget);
    await _openMenu(tester);
    expect(find.text('Registrar devolución'), findsNothing);
  });

  testWidgets('si el servidor rechaza la cancelación muestra la causa', (
    tester,
  ) async {
    await _pump(
      tester,
      _Server()
        ..canCancel = true
        ..rejectCancel = true,
      location: AppRoutes.saleDetailFor('v1'),
    );

    await _openMenu(tester);
    await tester.tap(find.text('Cancelar venta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CascaInput), 'Error');
    await tester.tap(find.text('Confirmar cancelación'));
    await tester.pumpAndSettle();

    expect(find.text('El turno ya está cerrado.'), findsOneWidget);
    expect(find.text('Confirmar cancelación'), findsOneWidget);
  });

  testWidgets('con pago con débito pide confirmar la devolución externa', (
    tester,
  ) async {
    final server = _Server()
      ..canCancel = true
      ..debitPayment = true;
    await _pump(tester, server, location: AppRoutes.saleDetailFor('v1'));

    await _openMenu(tester);
    await tester.tap(find.text('Cancelar venta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CascaInput), 'Error');
    await tester.tap(find.text('Confirmar cancelación'));
    await tester.pumpAndSettle();
    expect(
      server.requests.where((request) => request.method == 'POST'),
      isEmpty,
    );

    await tester.tap(find.byType(CascaCheckbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar cancelación'));
    await tester.pumpAndSettle();

    final post = server.requests.singleWhere(
      (request) => request.method == 'POST',
    );
    expect(post.data, {'reason': 'Error', 'externalRefundConfirmed': true});
    expect(find.text('Cancelada'), findsOneWidget);
  });

  testWidgets('si no se puede cancelar explica el motivo', (tester) async {
    final server = _Server()
      ..unavailableReason = 'El turno de caja de esta venta ya cerró.';
    await _pump(tester, server, location: AppRoutes.saleDetailFor('v1'));

    await _openMenu(tester);
    await tester.tap(find.text('Cancelar venta'));
    await tester.pumpAndSettle();

    expect(find.text('No se puede cancelar la venta'), findsOneWidget);
    expect(
      find.text('El turno de caja de esta venta ya cerró.'),
      findsOneWidget,
    );
    expect(find.text('Confirmar cancelación'), findsNothing);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.text('No se puede cancelar la venta'), findsNothing);
  });

  testWidgets('agrega un referidor olvidado mostrando antes su comisión', (
    tester,
  ) async {
    final server = _Server()..canAddReferrer = true;
    await _pump(tester, server, location: AppRoutes.saleDetailFor('v1'));

    await _openMenu(tester);
    await tester.tap(find.text('Agregar referidor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Juan Pérez'));
    await tester.pumpAndSettle();
    expect(find.text(r'Comisión de 15 %: $15.00'), findsOneWidget);
    expect(
      find.text('Después de guardar no se podrá cambiar ni quitar.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final sent = server.requests.singleWhere((r) => r.method == 'PUT');
    expect(sent.data, {'referrerId': 'r1'});
    expect(find.text('Juan Pérez'), findsOneWidget);
    expect(find.text(r'$15.00 · Pendiente'), findsOneWidget);
  });

  testWidgets('sin autorización del servidor no ofrece cancelar', (
    tester,
  ) async {
    await _pump(tester, _Server(), location: AppRoutes.saleDetailFor('v1'));

    await _openMenu(tester);

    expect(find.text('Reimprimir ticket'), findsOneWidget);
    expect(find.text('Cancelar venta'), findsNothing);
  });

  testWidgets('reimprime desde el menú y avisa el resultado', (tester) async {
    final printer = _FakePrinter();
    final printed = <List<TicketBlock>>[];
    await _pump(
      tester,
      _Server(),
      location: AppRoutes.saleDetailFor('v1'),
      width: 360,
      printer: printer,
      printed: printed,
    );

    await _openMenu(tester);
    await tester.tap(find.text('Reimprimir ticket'));
    await tester.pumpAndSettle();

    expect(printer.sent, hasLength(1));
    expect(
      printed.single.whereType<TicketText>().map((block) => block.text),
      contains('*** REIMPRESIÓN ***'),
    );
    expect(find.text('Se envió el ticket a la impresora.'), findsOneWidget);
  });

  testWidgets('en pantallas anchas el detalle queda en una columna angosta', (
    tester,
  ) async {
    await _pump(
      tester,
      _Server(),
      location: AppRoutes.saleDetailFor('v1'),
      width: 1600,
    );

    expect(tester.getSize(find.byType(SaleItemsCard)).width, 760);
    expect(find.text('Cant.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desde un turno regresa a ese turno', (tester) async {
    await _pump(
      tester,
      _Server(),
      location: AppRoutes.saleDetailFor('v1', shiftId: 't1'),
    );

    await tester.tap(find.text('Turno'));
    await tester.pumpAndSettle();

    expect(find.text('Turno t1'), findsOneWidget);
  });

  testWidgets('si falla muestra el motivo y permite volver', (tester) async {
    await _pump(
      tester,
      _Server()..fail = true,
      location: AppRoutes.saleDetailFor('v1'),
    );

    expect(find.text('Venta no encontrada'), findsOneWidget);
    expect(find.text('Ventas realizadas'), findsOneWidget);
  });

  for (final location in [AppRoutes.sales, AppRoutes.saleDetailFor('v1')]) {
    testWidgets('en teléfono no desborda: $location', (tester) async {
      await _pump(tester, _Server(), location: location, width: 360);

      expect(find.text('V0000000001'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('con texto grande en teléfono el detalle cancelado no desborda', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final server = _Server()
      ..cancelled = true
      ..returned = true
      ..debitPayment = true;

    await _pump(
      tester,
      server,
      location: AppRoutes.saleDetailFor('v1'),
      width: 320,
    );

    expect(find.text('Venta cancelada'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
