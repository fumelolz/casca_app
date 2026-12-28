import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/referrers/presentation/pages/referrer_detail_page.dart';
import 'package:casca_app/features/referrers/presentation/pages/referrer_list_page.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/fake_http_adapter.dart';
import '../../support/fake_auth_repository.dart';

const _allPermissions = [
  'referrer.manage',
  'referrer.viewcommissions',
  'referrer.paycommissions',
];

Map<String, dynamic> _commission(String id, String sale, num amount) => {
  'id': id,
  'saleId': 's-$id',
  'saleNumber': sale,
  'soldOnUtc': '2026-12-20T16:00:00Z',
  'saleTotal': amount / 0.15,
  'ratePercent': 15,
  'amount': amount,
  'payableFromUtc': '2026-12-20T16:00:00Z',
};

const _debt = {
  'id': 'd1',
  'saleNumber': 'V-090',
  'reason': 1,
  'amount': -300,
  'createdByUserName': 'Ana',
  'createdOnUtc': '2026-12-21T16:00:00Z',
};

Map<String, dynamic> _entry(
  String type,
  num amount, {
  String? saleNumber,
  Map<String, dynamic>? settlement,
}) => {
  'type': type,
  'occurredOnUtc': '2026-12-21T16:00:00Z',
  'userName': 'Ana',
  'amount': amount,
  'saleNumber': saleNumber,
  'saleId': saleNumber == null ? null : 's1',
  'note': null,
  'settlement': settlement,
};

class _Server {
  bool shiftOpen = true;
  bool totalChanged = false;
  int networkFailures = 0;
  int delayDays = 0;
  List<Map<String, dynamic>> commissions = [
    _commission('c1', 'V-101', 300),
    _commission('c2', 'V-102', 150),
  ];
  List<Map<String, dynamic>> adjustments = [];
  List<Map<String, dynamic>> history = [];
  int? historyTotal;
  final requests = <RequestOptions>[];

  List<RequestOptions> sent(String method, String path) => requests
      .where((r) => r.method == method && r.path.endsWith(path))
      .toList();

  num get _balance => [
    ...commissions,
    ...adjustments,
  ].fold<num>(0, (sum, item) => sum + (item['amount'] as num));

  Map<String, dynamic> get _referrer => {
    'id': 'r1',
    'name': 'Juan Pérez',
    'ratePercent': 15,
    'phone': null,
    'notes': null,
    'active': true,
    'balance': _balance,
    'salesCount': 12,
    'salesTotal': 12074.07,
    'netCommissions': 1608.68,
  };

  Future<ResponseBody> handle(RequestOptions options) async {
    requests.add(options);
    final path = options.path;

    if (path.endsWith('/cash-registers/active')) {
      return shiftOpen
          ? jsonResponse({
              'data': {
                'cashRegisterShiftId': 't1',
                'cashRegisterName': 'Caja principal',
                'openedAt': '2026-12-14T09:20:00',
                'initialAmount': 0,
                'summary': {'cashIn': 0, 'cashOut': 0},
              },
            }, 200)
          : jsonResponse({
              'errors': [
                {'code': 'CashRegister.NoActiveShift', 'description': 'x'},
              ],
            }, 400);
    }
    if (path.endsWith('/commissions/history')) {
      return jsonResponse({
        'data': {
          'items': history,
          'page': 1,
          'pageSize': 10,
          'totalCount': historyTotal ?? history.length,
          'totalPages': 1,
          'hasNextPage': false,
          'hasPreviousPage': false,
        },
      }, 200);
    }
    if (path.endsWith('/commission-settlements')) {
      if (networkFailures > 0) {
        networkFailures--;
        return jsonResponse({'message': 'Sin respuesta'}, 503);
      }
      if (totalChanged) {
        totalChanged = false;
        adjustments = [_debt];
        return jsonResponse({'message': 'El total a pagar cambió.'}, 409);
      }
      final body = options.data as Map;
      final ids = body['commissionIds'] as List;
      final paid = commissions.where((c) => ids.contains(c['id'])).toList();
      final discounts = adjustments;
      commissions = [
        for (final item in commissions)
          if (!ids.contains(item['id'])) item,
      ];
      adjustments = [];
      return jsonResponse({
        'data': {
          'id': 'p1',
          'referrerId': 'r1',
          'referrerName': 'Juan Pérez',
          'commissionsTotal': 450,
          'adjustmentsTotal': 0,
          'paidAmount': body['expectedTotal'],
          'method': body['method'],
          'reference': body['reference'],
          'cashRegisterName': body['method'] == 0 ? 'Caja principal' : null,
          'createdByUserName': 'Ana',
          'createdOnUtc': '2026-12-22T16:00:00Z',
          'commissions': paid,
          'adjustments': discounts,
        },
      }, 200);
    }
    if (path.endsWith('/referrers/settings')) {
      if (options.method == 'PUT') {
        delayDays = (options.data as Map)['payoutDelayDays'] as int;
      }
      return jsonResponse({
        'data': {'payoutDelayDays': delayDays},
      }, 200);
    }
    if (path.endsWith('/commissions/summary')) {
      return jsonResponse({
        'data': {
          'generated': 4500,
          'discounted': 300,
          'forgiven': 0,
          'cost': 4200,
          'paid': 3800,
        },
      }, 200);
    }
    if (path.endsWith('/commission-adjustments')) {
      if (networkFailures > 0) {
        networkFailures--;
        return jsonResponse({'message': 'Sin respuesta'}, 503);
      }
      final body = options.data as Map;
      adjustments = [
        ...adjustments,
        {
          'id': 'd${adjustments.length + 1}',
          'saleNumber': null,
          'reason': body['type'],
          'amount': body['amount'],
          'note': body['reason'],
        },
      ];
      return jsonResponse({
        'data': {'balance': _balance},
      }, 200);
    }
    if (path.endsWith('/commissions')) {
      return jsonResponse({
        'data': {
          'referrer': _referrer,
          'balance': _balance,
          'commissions': commissions,
          'adjustments': adjustments,
        },
      }, 200);
    }
    return jsonResponse({
      'data': options.method == 'GET' ? [_referrer] : _referrer,
    }, 200);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Server server, {
  String location = '/referrers/r1',
  double width = 1200,
  List<String> permissions = _allPermissions,
}) async {
  tester.view.physicalSize = Size(width, 1800);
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
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.notifier).restoreSession();

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: AppRoutes.referrers,
        builder: (_, _) => const Scaffold(body: ReferrerListPage()),
      ),
      GoRoute(
        path: AppRoutes.saleDetail,
        builder: (_, state) => Text('Venta ${state.uri}'),
      ),
      GoRoute(
        path: AppRoutes.referrerDetail,
        builder: (_, state) => Scaffold(
          body: ReferrerDetailPage(
            referrerId: state.pathParameters['referrerId']!,
          ),
        ),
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

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.widgetWithText(CascaButton, label);

Finder _input(String hint) =>
    find.ancestor(of: find.text(hint), matching: find.byType(TextField));

bool _enabled(WidgetTester tester, Finder button) =>
    tester.widget<CascaButton>(button).onPressed != null;

void main() {
  test('calcula la comisión como el servidor', () {
    expect(referralCommissionCents(10.10, 15), 152);
    expect(referralCommissionCents(1160, 15), 17400);
    expect(referralCommissionCents(100, 3.33), 333);
    expect(remainingCommissionCents(1000, 400, 15), 9000);
    expect(remainingCommissionCents(1000, 1000, 15), 0);
  });

  test('el saldo nunca se muestra negativo', () {
    expect(balanceLabel(450), r'Por pagar $450.00');
    expect(balanceLabel(-300), r'Por recuperar $300.00');
    expect(balanceLabel(0), 'Al corriente');
  });

  test('el porcentaje es mayor que 0 y hasta 100', () {
    expect(parseRate('0'), isNull);
    expect(parseRate('100.01'), isNull);
    expect(parseRate(''), isNull);
    expect(parseRate('100'), 100);
  });

  testWidgets('registra un referidor con nombre y porcentaje', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.referrers);
    expect(find.text('12'), findsOneWidget);
    expect(find.text(r'$1,608.68'), findsOneWidget);
    expect(find.text(r'Por pagar $450.00'), findsOneWidget);

    await _tap(tester, _button('Nuevo referidor'));
    expect(find.text('Teléfono'), findsNothing);
    expect(find.text('Notas'), findsNothing);
    await _tap(tester, _button('Guardar'));
    expect(find.text('Escribe el nombre'), findsOneWidget);
    await tester.enterText(_input('Por ejemplo: Juan Pérez'), ' Luis ');
    await tester.enterText(_input('Por ejemplo: 15'), '12.5');
    await _tap(tester, _button('Guardar'));

    expect(server.sent('POST', '/referrers').single.data, {
      'name': 'Luis',
      'ratePercent': 12.5,
      'phone': null,
      'notes': null,
    });
  });

  testWidgets('el teléfono y las notas se abren al pedirlos', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.referrers);
    await _tap(tester, _button('Nuevo referidor'));
    await tester.enterText(_input('Por ejemplo: Juan Pérez'), 'Luis');
    await tester.enterText(_input('Por ejemplo: 15'), '15');

    await _tap(tester, find.text('Agregar teléfono'));
    await tester.enterText(find.byType(TextField).last, '5512345678');
    expect(find.text('Notas'), findsNothing);
    await _tap(tester, find.text('Agregar notas'));
    await tester.enterText(find.byType(TextField).last, 'Guía');
    await _tap(tester, _button('Guardar'));

    final body = server.sent('POST', '/referrers').single.data as Map;
    expect(body['phone'], '5512345678');
    expect(body['notes'], 'Guía');
  });

  testWidgets('las notas se pueden abrir antes que el teléfono', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.referrers);
    await _tap(tester, _button('Nuevo referidor'));
    await tester.enterText(_input('Por ejemplo: Juan Pérez'), 'Luis');
    await tester.enterText(_input('Por ejemplo: 15'), '15');

    await _tap(tester, find.text('notas'));
    await tester.enterText(find.byType(TextField).last, 'Guía');
    await _tap(tester, find.text('Agregar teléfono'));
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('phone')),
        matching: find.byType(TextField),
      ),
      '5512345678',
    );
    await _tap(tester, _button('Guardar'));

    final body = server.sent('POST', '/referrers').single.data as Map;
    expect(body['phone'], '5512345678');
    expect(body['notes'], 'Guía');
  });

  testWidgets('al editar puede desactivarlo', (tester) async {
    final server = _Server();
    await _pump(
      tester,
      server,
      location: AppRoutes.referrers,
      permissions: ['referrer.manage'],
    );

    await _tap(tester, find.text('Juan Pérez'));
    await _tap(tester, find.bySemanticsLabel('Activo').last);
    await _tap(tester, _button('Guardar'));

    final body = server.sent('PUT', '/referrers/r1').single.data as Map;
    expect(body['active'], isFalse);
  });

  testWidgets('paga en efectivo las comisiones elegidas y muestra el recibo', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.referrers);
    await _tap(tester, find.text('Juan Pérez'));
    expect(_button(r'Pagar $450.00'), findsOneWidget);

    await _tap(tester, find.byType(CascaCheckbox).last);
    await _tap(tester, _button(r'Pagar $300.00'));
    expect(find.text('El efectivo sale de Caja principal.'), findsOneWidget);
    await _tap(tester, _button(r'Pagar $300.00').last);

    final payment = server.sent('POST', '/commission-settlements').single;
    expect(payment.headers['Idempotency-Key'], hasLength(32));
    expect(payment.data, {
      'commissionIds': ['c1'],
      'expectedTotal': 300.0,
      'method': 0,
    });
    expect(find.text('Comisión pagada'), findsOneWidget);
    await _tap(tester, _button('Listo'));
    expect(find.text(r'Por pagar $150.00'), findsOneWidget);
  });

  testWidgets('por transferencia pide la referencia aunque no haya turno', (
    tester,
  ) async {
    final server = _Server()..shiftOpen = false;
    await _pump(tester, server);
    await _tap(tester, _button(r'Pagar $450.00'));
    expect(
      find.text('Abre tu turno de caja para pagar en efectivo.'),
      findsOneWidget,
    );
    expect(_enabled(tester, _button(r'Pagar $450.00').last), isFalse);

    await _tap(tester, find.text('Transferencia'));
    await _tap(tester, _button(r'Pagar $450.00').last);
    expect(find.text('Escribe la referencia'), findsOneWidget);
    await tester.enterText(_input('Por ejemplo: SPEI 123456'), 'SPEI 1');
    await _tap(tester, _button(r'Pagar $450.00').last);

    final body =
        server.sent('POST', '/commission-settlements').single.data as Map;
    expect(body['method'], 1);
    expect(body['reference'], 'SPEI 1');
  });

  testWidgets('descuenta la deuda y si no alcanza no deja pagar', (
    tester,
  ) async {
    final server = _Server()..adjustments = [_debt];
    await _pump(tester, server);

    expect(find.text('Descuento por venta V-090 cancelada'), findsOneWidget);
    expect(_enabled(tester, _button(r'Pagar $150.00')), isTrue);
    await _tap(tester, find.byType(CascaCheckbox).at(1));

    expect(_enabled(tester, _button('Pagar')), isFalse);
    expect(
      find.text(r'Faltan $150.00 por descontar para poder pagarle.'),
      findsOneWidget,
    );
  });

  testWidgets('si el total cambió muestra el nuevo importe antes de pagar', (
    tester,
  ) async {
    final server = _Server()..totalChanged = true;
    await _pump(tester, server);
    await _tap(tester, _button(r'Pagar $450.00'));
    await _tap(tester, _button(r'Pagar $450.00').last);

    expect(find.text('El total a pagar cambió.'), findsOneWidget);
    await _tap(tester, _button(r'Pagar $150.00').last);

    final sent = server.sent('POST', '/commission-settlements');
    expect((sent.last.data as Map)['expectedTotal'], 150);
    expect(
      sent.first.headers['Idempotency-Key'],
      isNot(sent.last.headers['Idempotency-Key']),
    );
  });

  testWidgets('reintentar sin respuesta repite la clave del pago', (
    tester,
  ) async {
    final server = _Server()..networkFailures = 1;
    await _pump(tester, server);
    await _tap(tester, _button(r'Pagar $450.00'));
    await _tap(tester, _button(r'Pagar $450.00').last);
    await _tap(tester, _button(r'Pagar $450.00').last);

    final sent = server.sent('POST', '/commission-settlements');
    expect(sent, hasLength(2));
    expect(
      sent.first.headers['Idempotency-Key'],
      sent.last.headers['Idempotency-Key'],
    );
  });

  testWidgets('solo con consultar no puede pagar ni editar', (tester) async {
    await _pump(
      tester,
      _Server(),
      width: 360,
      permissions: ['referrer.viewcommissions'],
    );

    expect(find.text('V-101'), findsOneWidget);
    expect(find.byType(CascaCheckbox), findsNothing);
    expect(find.textContaining('Pagar'), findsNothing);
    expect(_button('Editar'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('el periodo cubre meses completos aunque cambie el año', () {
    final now = DateTime(2027, 1, 15);
    expect(CommissionPeriod.lastMonth.range(now), (
      from: DateTime(2026, 12),
      to: DateTime(2027),
    ));
    expect(CommissionPeriod.thisYear.range(now), (
      from: DateTime(2027),
      to: DateTime(2028),
    ));
  });

  test('sin días de espera se paga aunque el reloj esté atrasado', () {
    final sold = DateTime.now().add(const Duration(hours: 1));
    expect(isPayable(sold, soldAt: sold), isTrue);
    expect(isPayable(sold.add(const Duration(days: 1)), soldAt: sold), isFalse);
  });

  testWidgets('cambia los días de espera', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.referrers);
    expect(
      find.text('Las comisiones se pagan en el momento de la venta.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Configurar pagos'));
    await _tap(tester, find.text('En el momento de la venta'));
    await _tap(tester, find.text('Después de unos días').last);
    await _tap(tester, _button('Guardar'));
    expect(find.text('Escribe entre 1 y 365 días'), findsOneWidget);
    await tester.enterText(_input('Por ejemplo: 7'), '7');
    await _tap(tester, _button('Guardar'));

    expect(server.delayDays, 7);
    expect(
      find.text('Las comisiones se pagan 7 días después de la venta.'),
      findsOneWidget,
    );
  });

  testWidgets('muestra el costo del mes y al cambiar de periodo consulta', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.referrers, width: 360);
    expect(find.text(r'$4,200.00'), findsOneWidget);
    expect(find.text(r'$3,800.00'), findsOneWidget);

    await _tap(tester, find.text('Este mes'));
    await _tap(tester, find.text('Mes pasado').last);

    final sent = server.sent('GET', '/commissions/summary');
    expect(sent, hasLength(2));
    expect(sent.last.queryParameters['to'], sent.first.queryParameters['from']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('las comisiones en espera dicen desde cuándo y no se pagan', (
    tester,
  ) async {
    final server = _Server();
    server.commissions = [
      server.commissions.first,
      {...server.commissions.last, 'payableFromUtc': '2099-01-05T16:00:00Z'},
    ];
    await _pump(tester, server);

    expect(find.textContaining('Se puede pagar desde el 05/01/2099'), findsOne);
    expect(find.byType(CascaCheckbox), findsNWidgets(2));
    expect(find.text('En espera'), findsOneWidget);
    expect(_button(r'Pagar $300.00'), findsOneWidget);
  });

  testWidgets('si solo debe, el descuento se ve en el historial', (
    tester,
  ) async {
    final server = _Server()
      ..commissions = []
      ..adjustments = [_debt]
      ..historyTotal = 12
      ..history = [
        _entry('SaleCancelled', 300, saleNumber: 'V-090'),
        _entry(
          'CommissionPaid',
          300,
          settlement: {
            'id': 'p1',
            'referrerName': 'Juan Pérez',
            'commissionsTotal': 300,
            'paidAmount': 300,
            'method': 0,
            'cashRegisterName': 'Caja principal',
            'createdByUserName': 'Ana',
            'createdOnUtc': '2026-12-21T16:00:00Z',
            'commissions': [_commission('c0', 'V-090', 300)],
            'adjustments': <Object?>[],
          },
        ),
        _entry('CommissionEarned', 300, saleNumber: 'V-090'),
      ];
    await _pump(tester, server, width: 390);

    expect(find.text('Por recuperar'), findsOneWidget);
    expect(find.text(r'$300.00'), findsOneWidget);
    expect(find.text('Se descontará de sus próximas comisiones.'), findsOne);
    expect(find.text('Comisiones pendientes'), findsNothing);
    expect(
      find.text(r'Se descontaron $300.00 por cancelación de la venta V-090'),
      findsOneWidget,
    );
    expect(find.text(r'Comisión de $300.00 por la venta V-090'), findsOne);
    expect(find.text('Ana en Caja principal'), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('Página siguiente'));
    expect(
      server.sent('GET', '/commissions/history').last.queryParameters['page'],
      2,
    );

    await _tap(tester, find.text(r'Pago de $300.00 en efectivo'));
    expect(find.text('Pago de comisiones'), findsOneWidget);
  });

  testWidgets('el folio del historial abre la venta si tiene permiso', (
    tester,
  ) async {
    const title = r'Comisión de $300.00 por la venta V-090';
    _Server server() =>
        _Server()
          ..history = [_entry('CommissionEarned', 300, saleNumber: 'V-090')];
    await _pump(tester, server());
    await _tap(tester, find.text(title));
    expect(find.text(title), findsOneWidget);

    await _pump(
      tester,
      server(),
      permissions: [..._allPermissions, 'sale.view'],
    );
    await _tap(tester, find.text(title));
    expect(find.text('Venta /sales/s1?referidor=r1'), findsOneWidget);
  });

  testWidgets('en teléfono la lista y el resumen muestran el rendimiento', (
    tester,
  ) async {
    await _pump(tester, _Server(), location: AppRoutes.referrers, width: 360);
    expect(find.text('15 % · 12 ventas'), findsOneWidget);
    expect(find.text('Por pagar'), findsOneWidget);
    expect(find.text(r'$450.00'), findsOneWidget);

    await _tap(tester, find.text('Juan Pérez'));
    expect(find.text(r'$12,074.07'), findsOneWidget);
    expect(find.text(r'$1,608.68'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('perdonar la deuda pide el motivo', (tester) async {
    final server = _Server()
      ..commissions = []
      ..adjustments = [_debt];
    await _pump(tester, server, width: 360);
    await _tap(tester, _button('Perdonar deuda'));
    await _tap(tester, _button('Perdonar'));
    expect(find.text('Escribe el motivo'), findsOneWidget);
    await tester.enterText(
      _input('Por ejemplo: Ya no trabaja con nosotros'),
      ' Se mudó ',
    );
    await _tap(tester, _button('Perdonar'));

    expect(server.sent('POST', '/commission-adjustments').single.data, {
      'referrerId': 'r1',
      'type': 3,
      'amount': 300.0,
      'reason': 'Se mudó',
    });
    expect(find.text('Al corriente'), findsOneWidget);
    expect(server.sent('GET', '/commissions/history'), hasLength(2));
    expect(_button('Perdonar deuda'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recibe efectivo sin pasar de la deuda y repite la clave', (
    tester,
  ) async {
    final server = _Server()
      ..commissions = []
      ..adjustments = [_debt]
      ..networkFailures = 1;
    await _pump(tester, server);
    await _tap(tester, _button('Recibir efectivo'));
    expect(find.text('El efectivo entra a Caja principal.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '300.01');
    await _tap(tester, _button('Recibir'));
    expect(server.sent('POST', '/commission-adjustments'), isEmpty);
    await tester.enterText(find.byType(TextField).last, '100');
    await _tap(tester, _button('Recibir'));
    await _tap(tester, _button('Recibir'));

    final sent = server.sent('POST', '/commission-adjustments');
    expect(sent, hasLength(2));
    expect(
      sent.first.headers['Idempotency-Key'],
      sent.last.headers['Idempotency-Key'],
    );
    expect(find.text(r'Por recuperar $200.00'), findsOneWidget);
  });

  testWidgets('sin turno abierto no recibe efectivo', (tester) async {
    final server = _Server()
      ..shiftOpen = false
      ..commissions = []
      ..adjustments = [_debt];
    await _pump(tester, server);
    await _tap(tester, _button('Recibir efectivo'));

    expect(
      find.text('Abre tu turno de caja para recibir el efectivo.'),
      findsOneWidget,
    );
    expect(_enabled(tester, _button('Recibir')), isFalse);
  });
}
