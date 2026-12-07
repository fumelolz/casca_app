import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/domain/inventory_count_rules.dart';
import 'package:casca_app/features/inventory_counts/presentation/pages/inventory_count_detail_page.dart';
import 'package:casca_app/features/inventory_counts/presentation/pages/inventory_count_list_page.dart';
import 'package:casca_app/features/inventory_counts/presentation/pages/inventory_count_settings_page.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_editor_provider.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/fake_http_adapter.dart';
import '../../support/fake_auth_repository.dart';

const _item = InventoryCountItemModel(
  productId: 'p1',
  productVariantId: 'v1',
  productName: 'Anillo',
  expectedQuantity: 10,
  countedQuantity: 8,
  unitCost: 10,
);

class _Server {
  _Server({this.blind = false, this.threshold});

  final bool blind;
  final double? threshold;
  bool failSave = false;
  int counted = 8;
  final requests = <RequestOptions>[];

  List<RequestOptions> sent(String method, [String suffix = '']) => requests
      .where((r) => r.method == method && r.path.endsWith(suffix))
      .toList();

  Map<String, Object?> _detail({required bool reveal}) => {
    'id': 'c1',
    'status': 1,
    'startedAt': '2026-11-20T10:00:00Z',
    'isBlind': blind,
    'recountRound': 0,
    'startedByName': 'Daniel',
    'items': [
      {
        'productId': 'p1',
        'productVariantId': 'v1',
        'productName': 'Anillo',
        'expectedQuantity': reveal ? 10 : null,
        'countedQuantity': counted,
        'unitCost': reveal ? 10 : null,
      },
    ],
  };

  Future<ResponseBody> handle(RequestOptions options) async {
    requests.add(options);
    final path = options.path;
    final method = options.method;

    if (path.endsWith('/approval-threshold')) {
      return jsonResponse({
        'data': {'threshold': threshold},
      }, 200);
    }
    if (path.endsWith('/quantity')) {
      if (failSave) return jsonResponse({'message': 'Cantidad rechazada'}, 400);
      counted = ((options.data as Map)['quantity'] as num).toInt();
      return jsonResponse({'data': null}, 200);
    }
    if (path.endsWith('/review')) {
      return jsonResponse({'data': _detail(reveal: true)}, 200);
    }
    if (path.endsWith('/uncounted')) {
      return jsonResponse({'data': <Object>[]}, 200);
    }
    if (path.endsWith('/inventory-counts/c1')) {
      return jsonResponse({'data': _detail(reveal: !blind)}, 200);
    }
    if (path.endsWith('/categories')) {
      return jsonResponse({
        'data': {'items': <Object>[]},
      }, 200);
    }
    if (path.endsWith('/inventory-counts') && method == 'GET') {
      return jsonResponse({
        'data': {
          'items': [
            {
              'id': 'c1',
              'status': 1,
              'startedAt': '2026-11-20T10:00:00Z',
              'startedByName': 'Daniel',
            },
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
    if (path.endsWith('/inventory-counts')) {
      return jsonResponse({
        'data': {'id': 'c1'},
      }, 201);
    }
    return jsonResponse({'data': null}, 200);
  }
}

const _counterPermissions = ['inventory.count'];
const _reviewerPermissions = [
  'inventory.view',
  'inventory.update',
  'inventory.review',
];

Future<GoRouter> _pump(
  WidgetTester tester,
  _Server server, {
  String location = '/inventory-counts/c1',
  double width = 1200,
  List<String> permissions = _reviewerPermissions,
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
        path: AppRoutes.inventoryCounts,
        builder: (_, _) => const Scaffold(body: InventoryCountListPage()),
      ),
      GoRoute(
        path: AppRoutes.inventoryCountDetail,
        builder: (_, state) => Scaffold(
          body: InventoryCountDetailPage(
            countId: state.pathParameters['countId']!,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.inventoryCountSettings,
        builder: (_, _) => const Scaffold(body: InventoryCountSettingsPage()),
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

Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Finder get _quantity => find.descendant(
  of: find.byKey(const ValueKey('p1:v1')),
  matching: find.byType(TextField),
);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_quantity, text);
  await tester.pump();
  await tester.pump(countAutosaveDelay);
  await tester.pumpAndSettle();
}

void main() {
  group('reglas', () {
    test('la diferencia usa la cantidad pendiente', () {
      final pending = withPendingQuantity({}, _item, 12);

      expect(differenceOf(_item, pending), 2);
      expect(differenceOf(_item, {}), -2);
    });

    test('volver a la cantidad guardada quita el pendiente', () {
      final pending = withPendingQuantity({}, _item, 12);

      expect(withPendingQuantity(pending, _item, 8), isEmpty);
    });

    test('conserva el pendiente que cambió mientras se guardaba', () {
      final pending = withPendingQuantity({}, _item, 12);

      expect(
        withoutSavedChanges(pending, const [QuantityChange(_item, 11)]),
        pending,
      );
    });

    test('valúa faltantes y pide aprobación solo al superar el umbral', () {
      final summary = summarizeDifferences([_item], {});

      expect(summary.shortages, 1);
      expect(summary.shortageValue, 20);
      expect(needsApproval(20, null), isFalse);
      expect(needsApproval(20, 20), isFalse);
      expect(needsApproval(20.01, 20), isTrue);
    });
  });

  testWidgets('la lista avisa del conteo en progreso y lo abre', (
    tester,
  ) async {
    await _pump(tester, _Server(), location: AppRoutes.inventoryCounts);

    expect(find.textContaining('Hay un conteo en progreso'), findsOneWidget);
    await _tap(tester, 'En progreso');

    expect(find.byType(InventoryCountDetailPage), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('inicia un conteo ciego de toda la sucursal', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: AppRoutes.inventoryCounts);

    await _tap(tester, 'Iniciar conteo');
    await _tap(tester, 'Conteo ciego');
    await _tap(tester, 'Iniciar conteo');

    expect(server.sent('POST').single.data, {
      'isBlind': true,
      'categoryId': null,
    });
    expect(find.byType(InventoryCountDetailPage), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('guarda la cantidad automáticamente', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await _type(tester, '12');

    expect(server.sent('PATCH', '/items/p1/quantity').single.data, {
      'quantity': 12.0,
      'variantId': 'v1',
    });
    expect(find.text('+2'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('si el guardado falla muestra el motivo y recupera el valor', (
    tester,
  ) async {
    final server = _Server()..failSave = true;
    await _pump(tester, server);

    await _type(tester, '12');

    expect(find.text('Cantidad rechazada'), findsOneWidget);
    expect(tester.widget<TextField>(_quantity).controller!.text, '8');
    await _leave(tester);
  });

  testWidgets('al salir antes del autoguardado envía lo pendiente', (
    tester,
  ) async {
    final server = _Server();
    final router = await _pump(tester, server);

    await tester.enterText(_quantity, '15');
    await tester.pump();
    router.go(AppRoutes.inventoryCounts);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    expect(server.sent('PATCH').single.data, {
      'quantity': 15.0,
      'variantId': 'v1',
    });
  });

  testWidgets('quien solo cuenta no puede cerrar ni cancelar', (tester) async {
    await _pump(tester, _Server(), permissions: _counterPermissions);

    expect(_quantity, findsOneWidget);
    expect(find.text('Completar conteo'), findsNothing);
    expect(find.text('Cancelar conteo'), findsNothing);
    await _leave(tester);
  });

  testWidgets('el conteo ciego oculta la existencia hasta revisar', (
    tester,
  ) async {
    final server = _Server(blind: true);
    await _pump(tester, server);

    expect(find.text('Existencia'), findsNothing);
    expect(find.text('Ocultas hasta completar'), findsNWidgets(2));
    await _tap(tester, 'Completar conteo');

    expect(server.sent('GET', '/review'), hasLength(1));
    expect(find.text('Faltante'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('completa enviando la decisión sobre lo no contado', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server);

    await _tap(tester, 'Completar conteo');
    await _tap(tester, 'Completar conteo');

    expect(server.sent('POST', '/complete').single.data, {
      'countMissingAsZero': false,
      'defaultLossReason': null,
      'itemLossReasons': <Object>[],
    });
    await _leave(tester);
  });

  testWidgets('sin permiso de aprobar no completa sobre el umbral', (
    tester,
  ) async {
    final server = _Server(threshold: 5);
    await _pump(tester, server);

    await _tap(tester, 'Completar conteo');

    expect(find.textContaining('supera el umbral'), findsOneWidget);
    await _tap(tester, 'Completar conteo');
    expect(server.sent('POST', '/complete'), isEmpty);
    await _leave(tester);
  });

  testWidgets('en teléfono el detalle no desborda', (tester) async {
    await _pump(tester, _Server(), width: 360);

    expect(tester.takeException(), isNull);
    expect(_quantity, findsOneWidget);
    await _leave(tester);
  });

  testWidgets('guarda el umbral de aprobación', (tester) async {
    final server = _Server();
    await _pump(
      tester,
      server,
      location: AppRoutes.inventoryCountSettings,
      permissions: const ['inventory.approve', 'inventory.review'],
    );

    await tester.enterText(find.byType(TextField), '500');
    await _tap(tester, 'Guardar');

    expect(server.sent('PUT').single.data, {'threshold': 500.0});
    expect(find.textContaining('Umbral guardado'), findsOneWidget);
  });
}
