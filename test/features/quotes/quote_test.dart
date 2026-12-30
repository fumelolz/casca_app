import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/domain/quote_rules.dart';
import 'package:casca_app/features/quotes/presentation/pages/quote_detail_page.dart';
import 'package:casca_app/features/quotes/presentation/pages/quote_editor_page.dart';
import 'package:casca_app/features/quotes/presentation/pages/quote_list_page.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_editor_provider.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/fake_http_adapter.dart';
import '../../support/fake_auth_repository.dart';

const _product = QuoteProductModel(
  productId: 'p1',
  productVariantId: 'v1',
  sellableItemId: 'u1',
  displayName: 'Anillo de plata',
  price: 100,
  sku: 'ANI-1',
  allowsDecimalQuantity: false,
);

Map<String, Object?> _item(num quantity) => {
  'productId': 'p1',
  'productVariantId': 'v1',
  'sellableItemId': 'u1',
  'displayName': 'Anillo de plata',
  'unitPrice': 100,
  'quantity': quantity,
  'lineTotal': 116 * quantity,
  'sku': 'ANI-1',
};

Map<String, Object?> _totals(num quantity) => {
  'items': [_item(quantity)],
  'subtotal': 100 * quantity,
  'ivaTotal': 16 * quantity,
  'iepsTotal': 0,
  'roundingAdjustment': 0,
  'total': 116 * quantity,
};

class _Server {
  _Server({this.status = 0, this.saleId});

  final String? saleId;

  final int status;
  bool failPreview = false;
  bool requiresOptions = false;
  bool isCombo = false;
  final requests = <RequestOptions>[];

  List<RequestOptions> sent(String method, String suffix) => requests
      .where((r) => r.method == method && r.path.endsWith(suffix))
      .toList();

  Map<String, Object?> get _quote => {
    'id': 'q1',
    'quoteNumber': 'Q0000000001',
    'status': status,
    if (saleId != null) 'saleNumber': 'V0000000009',
    'saleId': saleId,
    'createdOnUtc': '2026-11-20T10:00:00Z',
    'expiresOnUtc': '2030-01-01T10:00:00Z',
    'notes': 'Entrega en tienda',
    'customer': {'id': 'c1', 'name': 'María López', 'phone': '5512345678'},
    ..._totals(2),
  };

  Future<ResponseBody> handle(RequestOptions options) async {
    requests.add(options);
    final path = options.path;

    if (path.endsWith('/pos/catalog')) {
      return jsonResponse({
        'data': {
          'items': [
            {
              'productId': 'p1',
              'productVariantId': 'v1',
              'sellableItemId': 'u1',
              'displayName': 'Anillo de plata',
              'price': 100,
              'sku': 'ANI-1',
              'allowsDecimalQuantity': false,
              if (isCombo) 'combo': {'isAvailable': true, 'parts': <Object?>[]},
              if (requiresOptions)
                'modifierGroups': [
                  {'id': 'g1', 'name': 'Grabado', 'minSelections': 1},
                ],
            },
          ],
        },
      }, 200);
    }
    if (path.endsWith('/preview')) {
      if (failPreview) {
        return jsonResponse({'message': 'Producto no disponible'}, 400);
      }
      final items = (options.data as Map)['items'] as List;
      return jsonResponse({
        'data': _totals((items.single as Map)['quantity'] as num),
      }, 200);
    }
    if (path.endsWith('/cancel')) return jsonResponse({'data': null}, 200);
    if (path.endsWith('/convert')) {
      return jsonResponse({
        'data': {'saleNumber': 'V0000000009', 'totalAmount': 232},
      }, 200);
    }
    if (path.endsWith('/quotes') && options.method == 'GET') {
      return jsonResponse({
        'data': {
          'items': [
            {..._quote, 'customerName': 'María López'},
          ],
          'page': 1,
          'pageSize': 10,
          'totalCount': 1,
          'totalPages': 1,
          'hasNextPage': false,
          'hasPreviousPage': false,
        },
      }, 200);
    }
    return jsonResponse({'data': _quote}, 200);
  }
}

const _permissions = [
  'quote.view',
  'quote.create',
  'quote.update',
  'quote.convert',
  'quote.cancel',
  'sale.create',
  'customer.view',
];

Future<GoRouter> _pump(
  WidgetTester tester,
  _Server server, {
  required String location,
  double width = 1300,
  List<String> permissions = _permissions,
}) async {
  tester.view.physicalSize = Size(width, 2000);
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
        path: AppRoutes.quotes,
        builder: (_, _) => const Scaffold(body: QuoteListPage()),
      ),
      GoRoute(
        path: AppRoutes.quoteNew,
        builder: (_, state) => Scaffold(
          body: QuoteEditorPage(
            copyFrom: state.uri.queryParameters[AppRoutes.quoteCopyParameter],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.quoteEdit,
        builder: (_, state) => Scaffold(
          body: QuoteEditorPage(quoteId: state.pathParameters['quoteId']),
        ),
      ),
      GoRoute(
        path: AppRoutes.quoteDetail,
        builder: (_, state) => Scaffold(
          body: QuoteDetailPage(quoteId: state.pathParameters['quoteId']!),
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
  return router;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _addProduct(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'anillo');
  await tester.pump(QuoteSearchController.searchDelay);
  await tester.pumpAndSettle();
  await _tap(tester, 'Anillo de plata');
  await tester.pump(quotePreviewDelay);
  await tester.pumpAndSettle();
}

void main() {
  group('reglas', () {
    test('agregar el mismo artículo suma una pieza', () {
      final lines = addToLines(addToLines([], _product), _product);

      expect(lines.single.quantity, 2);
    });

    test('la vigencia termina al final del día elegido', () {
      expect(
        expirationFor(15, DateTime(2026, 11, 28, 9)),
        DateTime(2026, 12, 13, 23, 59, 59),
      );
    });

    test('describe cuánto falta para vencer', () {
      final now = DateTime(2026, 11, 28, 12);

      expect(expirationText(DateTime(2026, 11, 28, 23), now), 'Vence hoy');
      expect(expirationText(DateTime(2026, 11, 29), now), 'Vence mañana');
      expect(expirationText(DateTime(2026, 12, 3), now), 'Vence en 5 días');
      expect(expirationText(DateTime(2026, 11, 25), now), 'Venció hace 3 días');
    });

    test('solo las vigentes se marcan como por vencer', () {
      final now = DateTime(2026, 11, 28);
      final soon = DateTime(2026, 11, 30);

      expect(isExpiringSoon(QuoteStatus.pending, soon, now), isTrue);
      expect(isExpiringSoon(QuoteStatus.converted, soon, now), isFalse);
    });
  });

  testWidgets('la lista pide las vigentes por vencimiento y abre el detalle', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.quotes);

    final query = server.sent('GET', '/quotes').single.queryParameters;
    expect(query['status'], 0);
    expect(query['sortColumn'], 'expiresonutc');
    expect(query['sortOrder'], 'asc');
    await _tap(tester, 'María López');

    expect(find.byType(QuoteDetailPage), findsOneWidget);
  });

  testWidgets('captura, calcula en el servidor y guarda', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.quoteNew);

    await _addProduct(tester);

    expect(find.text(r'$116.00'), findsWidgets);
    await _tap(tester, 'Guardar cotización');

    final body = server.sent('POST', '/quotes').single.data as Map;
    expect(body['customerId'], isNull);
    expect(body['items'], [
      {
        'productId': 'p1',
        'productVariantId': 'v1',
        'sellableItemId': 'u1',
        'quantity': 1.0,
      },
    ]);
    expect(find.byType(QuoteDetailPage), findsOneWidget);
  });

  testWidgets('no cotiza un producto con opciones obligatorias', (
    tester,
  ) async {
    final server = _Server()..requiresOptions = true;
    await _pump(tester, server, location: AppRoutes.quoteNew);

    await _addProduct(tester);

    expect(
      find.text(
        'Este producto tiene opciones obligatorias y no se puede cotizar.',
      ),
      findsOneWidget,
    );
    expect(server.sent('POST', '/preview'), isEmpty);
  });

  testWidgets('no cotiza combos', (tester) async {
    final server = _Server()..isCombo = true;
    await _pump(tester, server, location: AppRoutes.quoteNew);

    await _addProduct(tester);

    expect(
      find.text('Los combos todavía no se pueden cotizar.'),
      findsOneWidget,
    );
    expect(server.sent('POST', '/preview'), isEmpty);
  });

  testWidgets('si no puede calcular muestra el motivo y no deja guardar', (
    tester,
  ) async {
    final server = _Server()..failPreview = true;
    await _pump(tester, server, location: AppRoutes.quoteNew);

    await _addProduct(tester);
    expect(find.text('Producto no disponible'), findsOneWidget);
    await _tap(tester, 'Guardar cotización');

    expect(server.sent('POST', '/quotes'), isEmpty);
  });

  testWidgets('editar conserva cliente y vigencia', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.quoteEditFor('q1'));

    await _tap(tester, 'Guardar cambios');

    final body = server.sent('PUT', '/quotes/q1').single.data as Map;
    expect(body['customerId'], 'c1');
    expect(body['expiresOnUtc'], '2030-01-01T10:00:00.000Z');
  });

  testWidgets('duplicar recalcula con precios actuales', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.quoteCopyOf('q1'));
    await tester.pump(quotePreviewDelay);
    await tester.pumpAndSettle();

    final preview = server.sent('POST', '/preview').single.data as Map;
    expect(preview['quoteId'], isNull);
  });

  testWidgets('convierte en venta con la clave de idempotencia', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.quoteFor('q1'));

    await _tap(tester, 'Convertir en venta');
    await _tap(tester, 'Tarjeta de Débito');
    await _tap(tester, r'Cobrar $232.00');

    final request = server.sent('POST', '/convert').single;
    expect(request.headers['Idempotency-Key'], isNotEmpty);
    expect((request.data as Map)['payments'], [
      {'method': 3, 'amount': 232.0},
    ]);
    expect(find.text('Ticket V0000000009'), findsOneWidget);
  });

  testWidgets('cancela previa confirmación', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.quoteFor('q1'));

    await _tap(tester, 'Cancelar cotización');
    await _tap(tester, 'Cancelar cotización');

    expect(server.sent('POST', '/cancel'), hasLength(1));
  });

  testWidgets('una vencida solo permite cotizar de nuevo o cancelar', (
    tester,
  ) async {
    await _pump(tester, _Server(status: 2), location: AppRoutes.quoteFor('q1'));

    expect(find.text('Convertir en venta'), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Cotizar de nuevo'), findsOneWidget);
  });

  for (final canSeeSale in [true, false]) {
    testWidgets('el folio de la venta es link solo con permiso: $canSeeSale', (
      tester,
    ) async {
      await _pump(
        tester,
        _Server(status: 1, saleId: 's1'),
        location: AppRoutes.quoteFor('q1'),
        permissions: ['quote.view', if (canSeeSale) 'sale.view'],
      );

      expect(find.text('V0000000009'), findsOneWidget);
      expect(
        find.widgetWithText(CascaLink, 'V0000000009'),
        canSeeSale ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('sin permisos no ofrece acciones', (tester) async {
    await _pump(
      tester,
      _Server(),
      location: AppRoutes.quoteFor('q1'),
      permissions: const ['quote.view'],
    );

    expect(find.text('Convertir en venta'), findsNothing);
    expect(find.text('Cancelar cotización'), findsNothing);
    expect(find.text('Duplicar'), findsNothing);
  });

  for (final location in [
    AppRoutes.quotes,
    AppRoutes.quoteEditFor('q1'),
    AppRoutes.quoteFor('q1'),
  ]) {
    testWidgets('en teléfono no desborda: $location', (tester) async {
      await _pump(tester, _Server(), location: location, width: 360);

      expect(tester.takeException(), isNull);
    });
  }
}
