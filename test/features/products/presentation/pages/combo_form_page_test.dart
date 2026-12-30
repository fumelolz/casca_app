import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/routing/unsaved_changes.dart';
import 'package:casca_app/features/products/data/category_endpoints.dart';
import 'package:casca_app/features/products/data/combo_repository.dart';
import 'package:casca_app/features/products/presentation/pages/combo_form_page.dart';
import 'package:casca_app/features/products/presentation/pages/product_form_page.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_part_card.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_pricing_card.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_product_modal.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/fake_http_adapter.dart';
import '../../../../support/combo_json.dart';
import '../../../../support/fake_auth_repository.dart';
import '../../../../support/offline_app.dart';

final _combo = <String, dynamic>{
  'id': 'k1',
  'name': 'Combo de alitas',
  'categoryId': 'c1',
  'categoryName': 'Comida',
  'price': 159,
  'isActive': true,
  'isArchived': false,
  'version': 7,
  'parts': [
    for (final (id, name) in [('x', 'Alitas'), ('y', 'Bebida')])
      {
        'id': id,
        'name': name,
        'quantity': 1,
        'isRequired': true,
        'choices': [
          {
            'sellableItemId': 's-$id',
            'name': 'Producto $name',
            'price': 90,
            'extraPrice': 0,
            'isActive': id == 'x',
          },
        ],
      },
  ],
};

class _Server {
  final requests = <RequestOptions>[];
  int saveStatus = 200;
  List<String> withoutCost = [];

  List<RequestOptions> saved(String method) => [
    for (final request in requests)
      if (request.method == method && !request.path.endsWith('/preview'))
        request,
  ];

  Future<ResponseBody> handle(RequestOptions options) async {
    requests.add(options);
    final path = options.path;
    if (path == '$combosEndpoint/preview') {
      return jsonResponse({
        'data': {
          'separatePriceMin': 180,
          'separatePriceMax': 200,
          'savingsMin': 21,
          'savingsMax': 41,
          'profitMin': 70,
          'profitMax': 70,
          'productsWithoutCost': withoutCost,
        },
      }, 200);
    }
    if (path.startsWith(combosEndpoint)) {
      return options.method != 'GET' && saveStatus >= 400
          ? jsonResponse({'message': 'Ese código ya existe.'}, saveStatus)
          : jsonResponse({'data': _combo}, 200);
    }
    if (path.endsWith('/pos/catalog')) {
      return jsonResponse({
        'data': {
          'items': [
            productJson('alitas', 'Alitas'),
            productJson('coca', 'Coca'),
            productJson('papas', 'Papas'),
            wingsComboJson(),
            {
              ...productJson('queso', 'Queso por kilo'),
              'allowsDecimalQuantity': true,
            },
          ],
        },
      }, 200);
    }
    if (path == CategoryEndpoints.list) {
      return jsonResponse({
        'data': {
          'items': [
            {'id': 'c1', 'name': 'Comida'},
          ],
          'page': 1,
          'pageSize': 100,
          'totalCount': 1,
          'totalPages': 1,
          'hasNextPage': false,
          'hasPreviousPage': false,
        },
      }, 200);
    }
    if (path.endsWith('/gallery')) {
      return jsonResponse({'data': <Object?>[]}, 200);
    }
    return jsonResponse({
      'data': {
        'id': 'k1',
        'name': 'Combo de alitas',
        'productType': 2,
        'version': 7,
        'category': {'id': 'c1', 'name': 'Comida'},
        'defaultTaxRate': 0,
        'defaultIepsTaxRate': 0,
        'satUnitCode': 0,
        'averageCost': 0,
        'stock': 0,
        'variants': <Object?>[],
        'saleUnits': <Object?>[],
      },
    }, 200);
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _Server server, {
  Widget page = const ComboFormPage(),
  double width = 1200,
}) async {
  tester.view.physicalSize = Size(width, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = FakeHttpAdapter(server.handle);
  final container = ProviderContainer(
    overrides: [
      apiClientProvider.overrideWithValue(ApiClient(dio, DefaultCookieJar())),
      authRepositoryProvider.overrideWithValue(
        FakeAuthRepository(hasSession: true, session: fullAccessSession()),
      ),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: '/form',
    routes: [
      GoRoute(
        path: '/form',
        builder: (_, _) => Scaffold(body: page),
      ),
      GoRoute(
        path: '${AppRoutes.products}/:productId',
        builder: (_, state) =>
            Text('detalle ${state.pathParameters['productId']}'),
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
  return container;
}

Finder _field(String label) {
  final fields = find.widgetWithText(CascaField, label);
  return find.descendant(of: fields.first, matching: find.byType(TextField));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openPicker(WidgetTester tester, String option) async {
  await _tap(tester, find.text('Agregar'));
  await _tap(tester, find.text(option));
}

Future<void> _addProducts(
  WidgetTester tester,
  List<String> names, {
  String option = 'Producto siempre incluido',
}) async {
  if (option == '+ Añadir alternativa') {
    await _tap(tester, find.text(option));
  } else {
    await _openPicker(tester, option);
  }
  final modal = find.byType(ComboProductModal);
  for (final excluded in ['Combo de alitas', 'Queso por kilo']) {
    expect(
      find.descendant(of: modal, matching: find.text(excluded)),
      findsNothing,
    );
  }
  for (final name in names) {
    await _tap(tester, find.bySemanticsLabel('Agregar $name').last);
  }
  await _tap(
    tester,
    find.descendant(
      of: modal,
      matching: find.text(
        option == 'Producto siempre incluido' ? 'Agregar al combo' : 'Agregar',
      ),
    ),
  );
}

void main() {
  testWidgets('arma un combo, ve el resumen y lo guarda', (tester) async {
    final server = _Server();
    final container = await _pump(tester, server);

    await _tap(tester, find.text('Guardar combo'));
    expect(find.text('Escribe el nombre del combo.'), findsWidgets);
    expect(server.saved('POST'), isEmpty);

    await tester.enterText(_field('Nombre del combo'), 'Combo nuevo');
    await tester.enterText(
      find.descendant(
        of: find.byType(ComboPricingCard),
        matching: find.byType(TextField),
      ),
      '159',
    );
    await _tap(
      tester,
      find.widgetWithText(CascaSelect<String>, 'Selecciona una categoría'),
    );
    await _tap(tester, find.text('Comida').last);
    expect(find.text('Combo nuevo'), findsNWidgets(2));
    await _addProducts(tester, ['Alitas']);
    expect(find.text('1 pieza · Siempre incluido'), findsOneWidget);
    expect(find.text('Incluye Alitas'), findsOneWidget);
    await _addProducts(tester, [
      'Alitas',
      'Coca',
    ], option: 'Productos a elegir');
    expect(find.text('Lo que elige el cliente'), findsOneWidget);
    expect(find.text('1 opción a elegir'), findsOneWidget);
    await _tap(tester, find.text('Listo'));
    await _tap(tester, find.text('Guardar combo'));
    expect(
      find.text('Ponle nombre a lo que elige el cliente, como «Bebida».'),
      findsOneWidget,
    );
    await _tap(tester, find.bySemanticsLabel('Editar 1 opción a elegir'));
    await tester.enterText(_field('Qué elige'), 'Bebida');
    await tester.enterText(find.byType(TextField).last, '15');
    await _tap(tester, find.text('Listo'));
    expect(find.text('1 bebida a elegir'), findsOneWidget);
    expect(find.text(r'+$15'), findsNWidgets(2));
    await _tap(tester, find.text('Coca').last);
    expect(find.text(r'$174.00'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text(r'$21 – $41'), findsOneWidget);
    expect(find.text(r'$70'), findsOneWidget);
    expect(container.read(unsavedChangesProvider).pending, isTrue);

    await _tap(tester, find.text('Guardar combo'));
    final body = server.saved('POST').single.data as Map;
    expect(body['categoryId'], 'c1');
    expect(body['price'], 159);
    expect((body['parts'] as List).first, {
      'name': 'Alitas',
      'quantity': 1,
      'isRequired': true,
      'choices': [
        {'sellableItemId': 'u-alitas', 'extraPrice': 0.0},
      ],
    });
    expect(find.text('detalle k1'), findsOneWidget);
  });

  testWidgets('elige varios productos con sus piezas y filtra por categoría', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server, width: 390);
    await _openPicker(tester, 'Producto siempre incluido');
    expect(find.text('Elige los productos'), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('Agregar Alitas'));
    await _tap(
      tester,
      find.bySemanticsLabel('Aumentar cantidad de Alitas').last,
    );
    await _tap(tester, find.text('Comida').last);
    expect(
      server.requests.last.queryParameters,
      containsPair('categoryId', 'c1'),
    );
    expect(
      server.requests.last.queryParameters,
      containsPair('forCombo', true),
    );
    await _tap(tester, find.bySemanticsLabel('Agregar Coca'));
    expect(find.text('2 productos seleccionados'), findsOneWidget);
    expect(find.text(r'Por separado: $60.00'), findsOneWidget);
    await _tap(tester, find.text('Agregar al combo'));

    final parts = tester.widgetList<ComboPartCard>(find.byType(ComboPartCard));
    expect([for (final card in parts) card.part.quantity], [2, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editar conserva las partes, su orden y la versión', (
    tester,
  ) async {
    final server = _Server();
    final container = await _pump(
      tester,
      server,
      page: const ComboFormPage(comboId: 'k1'),
    );
    expect(find.text('1 pieza · Siempre incluido · Inactivo'), findsOneWidget);
    expect(container.read(unsavedChangesProvider).pending, isFalse);

    await tester.timedDrag(
      find.bySemanticsLabel('Mover Producto Alitas'),
      const Offset(0, 120),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(container.read(unsavedChangesProvider).pending, isTrue);
    await _tap(tester, find.text('Guardar combo'));

    final body = server.saved('PUT').single.data as Map;
    expect(body['version'], 7);
    expect(
      [for (final part in body['parts'] as List) (part as Map)['id']],
      ['y', 'x'],
    );
    expect(find.text('detalle k1'), findsOneWidget);
  });

  testWidgets('muestra el motivo si el servidor no lo guarda', (tester) async {
    final server = _Server()..saveStatus = 409;
    await _pump(tester, server, page: const ComboFormPage(comboId: 'k1'));
    await _tap(tester, find.text('Guardar combo'));
    expect(find.text('Ese código ya existe.'), findsOneWidget);
    expect(find.text('detalle k1'), findsNothing);
  });

  testWidgets('añade una alternativa, la quita y quita lo que se elige', (
    tester,
  ) async {
    await _pump(
      tester,
      _Server(),
      page: const ComboFormPage(comboId: 'k1'),
      width: 360,
    );
    await _openPicker(tester, 'Productos a elegir');
    await _tap(tester, find.bySemanticsLabel('Agregar Alitas').last);
    expect(find.text('Elige al menos 2 productos'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Agregar Coca').last);
    await _tap(tester, find.text('Agregar').last);
    expect(find.bySemanticsLabel('Quitar Coca'), findsNothing);
    await _tap(tester, find.text('Listo'));

    await _addProducts(tester, ['Papas'], option: '+ Añadir alternativa');
    await _tap(tester, find.bySemanticsLabel('Editar 1 opción a elegir'));
    await _tap(tester, find.bySemanticsLabel('Quitar Papas'));
    await _tap(tester, find.text('+ Añadir alternativa').last);
    await _tap(tester, find.bySemanticsLabel('Agregar Papas').last);
    await _tap(tester, find.text('Agregar').last);
    expect(find.text('Lo que elige el cliente'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Quitar Papas'));
    await _tap(tester, find.text('Listo'));
    expect(find.text('Papas'), findsNothing);
    await _tap(tester, find.bySemanticsLabel('Quitar 1 opción a elegir'));
    expect(find.byType(ComboPartCard), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dice a qué productos les falta costo', (tester) async {
    final server = _Server()..withoutCost = ['Producto Alitas'];
    await _pump(tester, server, page: const ComboFormPage(comboId: 'k1'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('No disponible'), findsOneWidget);
    await _tap(tester, find.text('Ver cuáles'));
    expect(find.text('• Producto Alitas'), findsOneWidget);
  });

  testWidgets('la foto se agrega desde la vista previa', (tester) async {
    await _pump(tester, _Server());
    expect(find.text('Código de barras'), findsNothing);
    await _tap(tester, find.text('Agregar foto'));
    expect(find.text('Código de barras'), findsOneWidget);
  });

  testWidgets('la edición de producto abre el combo en su formulario', (
    tester,
  ) async {
    await _pump(
      tester,
      _Server(),
      page: const ProductFormPage(productId: 'k1'),
    );
    expect(find.text('Editar combo'), findsOneWidget);
  });
}
