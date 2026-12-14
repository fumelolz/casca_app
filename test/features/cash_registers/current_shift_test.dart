import 'dart:typed_data';

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/cash_registers/presentation/pages/current_shift_page.dart';
import 'package:casca_app/core/cash_registers/close_shift_modal.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/escpos_encoder.dart';
import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/fake_http_adapter.dart';
import '../../support/fake_auth_repository.dart';

const _everything = [
  'cashregister.open',
  'cashregister.operate',
  'cashregister.close',
  'cashregister.shifts.view',
];

class _Server {
  _Server({this.open = true, this.registers = 1});

  bool open;
  final int registers;
  String? failure;
  bool blind = false;
  int detailRequests = 0;
  final posts = <RequestOptions>[];

  Map<String, Object?> _page(List<Object> items) => {
    'items': items,
    'page': 1,
    'pageSize': 20,
    'totalCount': items.length,
    'totalPages': 1,
    'hasNextPage': false,
    'hasPreviousPage': false,
  };

  Future<ResponseBody> handle(RequestOptions options) async {
    if (options.method == 'POST') {
      posts.add(options);
      final failure = this.failure;
      if (failure != null) return jsonResponse({'message': failure}, 400);
      if (options.path.endsWith('/open')) open = true;
      if (options.path.endsWith('/close')) {
        open = false;
        return jsonResponse({
          'data': {
            'cashRegisterShiftId': 't1',
            'countedCash': 1380,
            'difference': -20,
            'totalSales': 1250,
            'withdrawnAtClose': 880,
            'leftInCash': 500,
          },
        }, 200);
      }
      return jsonResponse({'data': null}, 200);
    }

    if (options.path.endsWith('/shifts/t1')) {
      detailRequests++;
      return jsonResponse({
        'data': {
          'shift': {
            'cashRegisterName': 'Caja principal',
            'openedAt': '2026-11-24T15:00:00Z',
            'initialAmount': 500,
          },
          'summary': <String, Object?>{},
          'movements': _page([
            {
              'type': 'Deposit',
              'amount': 100,
              'createdAt': '2026-11-24T16:00:00Z',
              'userName': 'Daniel',
              'notes': 'Cambio para clientes',
            },
          ]),
          'sales': _page([
            {
              'saleId': 's7',
              'saleNumber': 'V0000000007',
              'total': 350,
              'createdAt': '2026-11-24T17:00:00Z',
            },
          ]),
        },
      }, 200);
    }

    if (options.path.endsWith('/available')) {
      return jsonResponse({
        'data': [
          for (var index = 1; index <= registers; index++)
            {
              'id': 'c$index',
              'name': 'Caja $index',
              'suggestedInitialAmount': 500,
            },
        ],
      }, 200);
    }

    if (!open) {
      return jsonResponse({
        'errors': [
          {'code': 'CashRegister.NoActiveShift', 'description': 'Sin turno.'},
        ],
      }, 400);
    }

    if (blind) {
      return jsonResponse({
        'data': {
          'cashRegisterShiftId': 't1',
          'cashRegisterName': 'Caja principal',
          'openedAt': '2026-11-24T15:00:00Z',
          'initialAmount': 500,
          'isBlind': true,
          'summary': {'cashIn': 0, 'cashOut': 0},
        },
      }, 200);
    }

    return jsonResponse({
      'data': {
        'cashRegisterShiftId': 't1',
        'cashRegisterName': 'Caja principal',
        'openedAt': '2026-11-24T15:00:00Z',
        'initialAmount': 500,
        'summary': {
          'cashSales': 900,
          'transferSales': 0,
          'creditCardSales': 0,
          'debitCardSales': 350,
          'cashIn': 0,
          'cashOut': 0,
          'expectedCash': 1400,
          'totalSales': 1250,
        },
      },
    }, 200);
  }
}

class _FakePrinter implements DevicePrinter {
  final sent = <Uint8List>[];
  int attempts = 0;
  bool offline = false;

  @override
  bool get supported => true;

  @override
  PrinterTransport get transport => PrinterTransport.usb;

  @override
  Stream<PrinterDevice> scan() => const Stream.empty();

  @override
  Future<void> send(String deviceId, Uint8List data) async {
    attempts++;
    if (offline) throw const PrinterException(PrinterFailure.connection);
    sent.add(data);
  }
}

class _Storage extends PreferencesStorage {
  _Storage(this.preferences);

  final String preferences;

  @override
  Future<String?> read(String key) async {
    return key == PreferencesStorage.ticketPrinterKey
        ? '{"deviceId":"POS-80C","paperWidthMm":58$preferences}'
        : null;
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Server server, {
  String location = AppRoutes.currentShift,
  List<String> permissions = _everything,
  double width = 1200,
  _FakePrinter? printer,
  String? printerPreferences,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = FakeHttpAdapter(server.handle);
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(
        FakeAuthRepository(
          hasSession: true,
          session: fullAccessSession(permissions: permissions),
        ),
      ),
      apiClientProvider.overrideWithValue(ApiClient(dio, DefaultCookieJar())),
      if (printer != null) devicePrinterProvider.overrideWithValue(printer),
      if (printerPreferences != null)
        preferencesStorageProvider.overrideWithValue(
          _Storage(printerPreferences),
        ),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.notifier).restoreSession();

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: AppRoutes.currentShift,
        builder: (_, _) => const Scaffold(body: CurrentShiftPage()),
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

Future<void> _openClose(WidgetTester tester) {
  return _tap(tester, _button('Corte de caja'));
}

Finder _inModal(String text) {
  return find.descendant(
    of: find.byType(CloseShiftModal),
    matching: find.text(text),
  );
}

Finder _button(String label) => find.widgetWithText(CascaButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, int field, String text) async {
  await tester.enterText(find.byType(CascaInput).at(field), text);
  await tester.pump();
}

void main() {
  testWidgets('sin turno abre uno con el monto sugerido', (tester) async {
    final server = _Server(open: false);
    await _pump(tester, server);

    await _tap(tester, _button('Abrir turno'));
    expect(find.text('500.00'), findsOneWidget);
    await _tap(tester, _button('Abrir turno').last);

    expect(server.posts.single.path, '/api/v1/cash-registers/c1/open');
    expect(server.posts.single.data, {'initialAmount': 500.0, 'notes': null});
    expect(find.text('Caja principal'), findsOneWidget);
  });

  testWidgets('un monto distinto al sugerido exige el motivo', (tester) async {
    final server = _Server(open: false);
    await _pump(tester, server);
    await _tap(tester, _button('Abrir turno'));

    await _type(tester, 0, '400');
    await _tap(tester, _button('Abrir turno').last);

    expect(find.text('Explica por qué el monto no coincide'), findsOneWidget);
    expect(server.posts, isEmpty);
  });

  testWidgets('con varias cajas pide elegir una', (tester) async {
    final server = _Server(open: false, registers: 2);
    await _pump(tester, server);
    await _tap(tester, _button('Abrir turno'));

    await _tap(tester, _button('Abrir turno').last);

    expect(find.text('Selecciona una caja'), findsWidgets);
    expect(server.posts, isEmpty);
  });

  testWidgets('sin permiso no ofrece abrir turno', (tester) async {
    await _pump(
      tester,
      _Server(open: false),
      permissions: ['cashregister.operate'],
    );

    expect(find.text('No hay un turno activo'), findsOneWidget);
    expect(_button('Abrir turno'), findsNothing);
  });

  testWidgets('muestra el efectivo esperado, su cálculo y la actividad', (
    tester,
  ) async {
    await _pump(tester, _Server());

    expect(find.text('\$1,400.00'), findsOneWidget);
    expect(find.text('Fondo inicial'), findsOneWidget);
    expect(find.text('Ventas registradas'), findsOneWidget);
    expect(find.text('V0000000007'), findsOneWidget);
    expect(find.text('Cambio para clientes'), findsOneWidget);
  });

  testWidgets('sin permiso para ver turnos no muestra la actividad', (
    tester,
  ) async {
    final server = _Server();
    await _pump(
      tester,
      server,
      permissions: ['cashregister.operate', 'cashregister.close'],
    );

    expect(find.text('Ventas registradas'), findsNothing);
    expect(find.text('Movimientos de efectivo'), findsNothing);
    expect(server.detailRequests, 0);
  });

  testWidgets('en teléfono el turno no desborda', (tester) async {
    await _pump(tester, _Server(), width: 360);

    expect(tester.takeException(), isNull);
    expect(_button('Corte de caja'), findsOneWidget);
  });

  testWidgets('con corte ciego no muestra importes de venta', (tester) async {
    await _pump(tester, _Server()..blind = true);

    expect(find.textContaining('Corte ciego'), findsOneWidget);
    expect(find.text('Efectivo esperado en caja'), findsNothing);
    expect(find.text('Ventas por forma de pago'), findsNothing);
    expect(find.text('Total'), findsNothing);
    expect(find.text('Fondo inicial'), findsOneWidget);
  });

  testWidgets('el corte ciego exige contar cada forma de pago', (tester) async {
    final server = _Server()..blind = true;
    await _pump(tester, server);
    await _openClose(tester);

    expect(find.textContaining('Esperado'), findsNothing);
    await _type(tester, 0, '800');
    await _tap(tester, _button('Continuar'));

    expect(find.text('Captura lo que contaste'), findsNWidgets(3));
    expect(server.posts, isEmpty);
  });

  testWidgets('las acciones dependen de los permisos', (tester) async {
    await _pump(tester, _Server(), permissions: ['cashregister.open']);

    expect(_button('Ingresar'), findsNothing);
    expect(_button('Corte de caja'), findsNothing);
  });

  testWidgets('un retiro exige cantidad y motivo', (tester) async {
    final server = _Server();
    await _pump(tester, server);
    await _tap(tester, _button('Retirar'));

    await _tap(tester, _button('Retirar dinero'));
    expect(find.text('Escribe el motivo'), findsOneWidget);
    expect(server.posts, isEmpty);

    await _type(tester, 0, '100');
    await _type(tester, 1, 'Pago a proveedor');
    await _tap(tester, _button('Retirar dinero'));

    expect(
      server.posts.single.path,
      '/api/v1/cash-registers/shifts/t1/cash-movements/withdrawal',
    );
    expect(server.posts.single.data, {
      'amount': 100.0,
      'notes': 'Pago a proveedor',
    });
    expect(find.byType(CascaInput), findsNothing);
  });

  testWidgets(
    'un ingreso abre el cajón si la apertura automática está activa',
    (tester) async {
      final printer = _FakePrinter();
      await _pump(
        tester,
        _Server(),
        printer: printer,
        printerPreferences: ',"openDrawer":true',
      );
      await _tap(tester, _button('Ingresar'));

      await _type(tester, 0, '100');
      await _type(tester, 1, 'Cambio');
      await _tap(tester, _button('Ingresar dinero'));

      expect(printer.sent.single, escPosCashDrawerPulse);
    },
  );

  testWidgets(
    'si la impresora no responde reintenta, avisa y permite reintentar',
    (tester) async {
      final printer = _FakePrinter()..offline = true;
      await _pump(
        tester,
        _Server(),
        printer: printer,
        printerPreferences: ',"openDrawer":true',
      );
      await _tap(tester, _button('Retirar'));

      await _type(tester, 0, '200');
      await _type(tester, 1, 'Pago a proveedor');
      await tester.tap(_button('Retirar dinero'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(printer.attempts, 3);
      expect(find.text('Retiro de \$200.00 registrado'), findsOneWidget);
      expect(
        find.text('No se pudo enviar la orden de apertura'),
        findsOneWidget,
      );

      printer.offline = false;
      await tester.tap(_button('Reintentar apertura'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(printer.sent.single, escPosCashDrawerPulse);
      expect(find.text('Retiro de \$200.00 registrado'), findsNothing);
    },
  );

  testWidgets('sin apertura automática un retiro no abre el cajón', (
    tester,
  ) async {
    final printer = _FakePrinter();
    await _pump(tester, _Server(), printer: printer, printerPreferences: '');
    await _tap(tester, _button('Retirar'));

    await _type(tester, 0, '100');
    await _type(tester, 1, 'Pago a proveedor');
    await _tap(tester, _button('Retirar dinero'));

    expect(printer.sent, isEmpty);
  });

  testWidgets('un ingreso rechazado no abre el cajón', (tester) async {
    final printer = _FakePrinter();
    await _pump(
      tester,
      _Server()..failure = 'La sesión de caja está cerrada',
      printer: printer,
      printerPreferences: ',"openDrawer":true',
    );
    await _tap(tester, _button('Ingresar'));

    await _type(tester, 0, '100');
    await _type(tester, 1, 'Cambio');
    await _tap(tester, _button('Ingresar dinero'));

    expect(printer.sent, isEmpty);
  });

  testWidgets('un ingreso rechazado muestra el motivo del servidor', (
    tester,
  ) async {
    final server = _Server()..failure = 'La sesión de caja está cerrada';
    await _pump(tester, server);
    await _tap(tester, _button('Ingresar'));

    await _type(tester, 0, '100');
    await _type(tester, 1, 'Cambio');
    await _tap(tester, _button('Ingresar dinero'));

    expect(find.text('La sesión de caja está cerrada'), findsOneWidget);
  });

  testWidgets('el corte exige contar y explicar la diferencia', (tester) async {
    final server = _Server();
    await _pump(tester, server);
    await _openClose(tester);

    await _tap(tester, _button('Continuar'));
    expect(find.text('Captura lo que contaste'), findsNWidgets(2));

    await _type(tester, 0, '1380');
    await _type(tester, 2, '350');
    expect(find.text('Faltan \$20.00'), findsOneWidget);
    await _tap(tester, _button('Continuar'));

    expect(find.text('Explica el motivo de la diferencia'), findsOneWidget);
    expect(_button('Confirmar corte'), findsNothing);
  });

  testWidgets('cierra el turno en dos pasos y muestra el resultado', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server);
    await _tap(tester, _button('Corte de caja'));

    await _type(tester, 0, '1380');
    await _type(tester, 2, '350');
    await _type(tester, 4, 'Faltó cambio');
    await _tap(tester, _button('Continuar'));
    expect(find.text('1380.00'), findsOneWidget);

    await _type(tester, 0, '880');
    expect(_inModal('\$500.00'), findsOneWidget);
    await _tap(tester, _button('Confirmar corte'));

    expect(server.posts.single.path, '/api/v1/cash-registers/shifts/t1/close');
    expect(server.posts.single.data, {
      'countedCash': 1380.0,
      'notes': 'Faltó cambio',
      'withdrawnAtClose': 880.0,
      'paymentCounts': [
        {'method': 3, 'countedAmount': 350.0},
      ],
    });
    expect(find.text('Corte de caja cerrado'), findsOneWidget);
    expect(_button('Ver detalle del turno'), findsOneWidget);

    await _tap(tester, _button('Listo'));

    expect(find.text('No hay un turno activo'), findsOneWidget);
  });

  testWidgets('no permite retirar más de lo contado', (tester) async {
    final server = _Server();
    await _pump(tester, server);
    await _openClose(tester);
    await _type(tester, 0, '1400');
    await _type(tester, 2, '350');
    await _tap(tester, _button('Continuar'));

    await _type(tester, 0, '1500');
    await _tap(tester, _button('Confirmar corte'));

    expect(
      find.text('Escribe una cantidad entre 0 y \$1,400.00'),
      findsOneWidget,
    );
    expect(server.posts, isEmpty);
  });

  testWidgets('si el corte falla conserva lo capturado', (tester) async {
    final server = _Server()..failure = 'La diferencia supera el 50%.';
    await _pump(tester, server);
    await _openClose(tester);
    await _type(tester, 0, '1400');
    await _type(tester, 2, '350');
    await _tap(tester, _button('Continuar'));

    await _tap(tester, _button('Confirmar corte'));

    expect(find.text('La diferencia supera el 50%.'), findsOneWidget);
    await _tap(tester, _button('Volver'));
    expect(find.text('1400'), findsOneWidget);
  });

  testWidgets('cancelar con un recuento capturado pide confirmar', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server);
    await _openClose(tester);
    await _type(tester, 0, '1400');

    await _tap(tester, _button('Cancelar'));
    await _tap(tester, _button('Seguir contando'));
    expect(find.text('1400'), findsOneWidget);

    await _tap(tester, _button('Cancelar'));
    await _tap(tester, _button('Descartar'));

    expect(find.byType(CloseShiftModal), findsNothing);
    expect(server.posts, isEmpty);
  });

  testWidgets('en teléfono el corte no desborda en ningún paso', (
    tester,
  ) async {
    await _pump(tester, _Server(), width: 360);
    await _openClose(tester);
    await _type(tester, 0, '1400');
    await _type(tester, 2, '350');
    await _tap(tester, _button('Continuar'));
    await _tap(tester, _button('Confirmar corte'));

    expect(find.text('Corte de caja cerrado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
