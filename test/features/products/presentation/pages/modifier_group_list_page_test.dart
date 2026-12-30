import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/products/presentation/pages/modifier_group_form_page.dart';
import 'package:casca_app/features/products/presentation/pages/modifier_group_list_page.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/fake_http_adapter.dart';
import '../../../../support/fake_auth_repository.dart';

const _sauces = {
  'id': 'g1',
  'name': 'Salsas',
  'internalName': 'Salsas papas',
  'minSelections': 0,
  'maxSelections': 2,
  'isActive': true,
  'productCount': 3,
  'modifiers': [
    {'id': 'm1', 'name': 'Catsup', 'price': 0, 'isActive': true},
    {'id': 'm2', 'name': 'Queso', 'price': 15, 'isActive': true},
  ],
};

Future<FakeHttpAdapter> _pump(
  WidgetTester tester, {
  double width = 1200,
}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter(
    (options) async => jsonResponse({
      'data': options.method == 'GET' ? [_sauces] : _sauces,
    }, 200),
  );
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter;
  final router = GoRouter(
    initialLocation: AppRoutes.modifierGroups,
    routes: [
      GoRoute(
        path: AppRoutes.modifierGroups,
        builder: (_, _) => const Scaffold(body: ModifierGroupListPage()),
      ),
      GoRoute(
        path: AppRoutes.modifierGroupNew,
        builder: (_, _) => const Scaffold(body: ModifierGroupFormPage()),
      ),
      GoRoute(
        path: AppRoutes.modifierGroupEdit,
        builder: (_, state) => Scaffold(
          body: ModifierGroupFormPage(groupId: state.pathParameters['groupId']),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio, DefaultCookieJar())),
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            hasSession: true,
            session: fullAccessSession(
              permissions: const ['product.create', 'product.update'],
            ),
          ),
        ),
      ],
      child: MaterialApp.router(theme: CascaTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

Finder _fields() => find.descendant(
  of: find.byType(ModifierGroupFormPage),
  matching: find.byType(TextField),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('crea un grupo con sus opciones', (tester) async {
    final adapter = await _pump(tester);
    expect(find.text('Opcional, hasta 2'), findsOneWidget);
    expect(find.text('Catsup, Queso'), findsOneWidget);

    expect(find.text('Salsas papas'), findsOneWidget);
    expect(find.text('En la venta: Salsas'), findsOneWidget);

    await _tap(tester, find.text('Agregar opciones'));
    await _tap(tester, find.text('Guardar opciones'));
    expect(find.text('Escribe el nombre del grupo.'), findsOneWidget);

    await tester.enterText(_fields().at(0), 'Término');
    await tester.enterText(_fields().at(1), 'Medio');
    await tester.enterText(_fields().at(2), '10');
    await _tap(tester, find.text('Solo una'));
    await _tap(tester, find.bySemanticsLabel('Es obligatorio').last);
    expect(find.text('Puede repetir la misma'), findsNothing);
    expect(find.text('Término · Elige 1'), findsOneWidget);
    expect(find.text(r'$80.00'), findsNWidgets(2));
    await _tap(tester, find.text('Medio').last);
    expect(find.text(r'$90.00'), findsOneWidget);
    await _tap(tester, find.text('Guardar opciones'));

    final sent = adapter.requests.singleWhere((r) => r.method == 'POST');
    expect(sent.data, {
      'name': 'Término',
      'internalName': null,
      'minSelections': 1,
      'maxSelections': 1,
      'allowRepeat': false,
      'modifiers': [
        {'name': 'Medio', 'price': 10.0},
      ],
    });
    expect(find.byType(ModifierGroupFormPage), findsNothing);
  });

  testWidgets('pide nombre interno si ya existe y permite repetir', (
    tester,
  ) async {
    final adapter = await _pump(tester, width: 360);
    await _tap(tester, find.text('Agregar opciones'));
    expect(find.text('Nombre interno'), findsNothing);
    await tester.enterText(_fields().at(0), 'Salsas papas');
    await tester.enterText(_fields().at(1), 'Catsup');
    await _tap(tester, find.text('Guardar opciones'));
    expect(
      find.text(
        'Ya tienes un grupo «Salsas papas». Ponle un nombre interno para distinguirlo.',
      ),
      findsOneWidget,
    );

    await tester.enterText(_fields().at(1), 'Salsas alitas');
    await _tap(tester, find.bySemanticsLabel('Puede repetir la misma').last);
    await _tap(tester, find.text('Guardar opciones'));
    final sent = adapter.requests.singleWhere((r) => r.method == 'POST');
    expect(sent.data, containsPair('internalName', 'Salsas alitas'));
    expect(sent.data, containsPair('allowRepeat', true));
    expect(tester.takeException(), isNull);
  });

  testWidgets('en teléfono edita y apaga una opción sin borrarla', (
    tester,
  ) async {
    final adapter = await _pump(tester, width: 360);
    await _tap(tester, find.text('Salsas papas'));
    await _tap(tester, find.bySemanticsLabel('Opción 2 activa'));
    await _tap(tester, find.text('Guardar opciones'));

    final sent = adapter.requests.singleWhere((r) => r.method == 'PUT');
    expect((sent.data as Map)['modifiers'], [
      {'id': 'm1', 'name': 'Catsup', 'price': 0.0, 'isActive': true},
      {'id': 'm2', 'name': 'Queso', 'price': 15.0, 'isActive': false},
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('añade, ordena y quita opciones, con mínimo y máximo', (
    tester,
  ) async {
    final adapter = await _pump(tester);
    await _tap(tester, find.text('Agregar opciones'));
    await tester.enterText(_fields().at(0), 'Guarniciones');
    await tester.enterText(_fields().at(1), 'Arroz');
    for (final (index, name) in ['Papas', 'Ensalada'].indexed) {
      await _tap(tester, find.text('+ Añadir opción'));
      await tester.enterText(_fields().at(3 + index * 2), name);
    }
    await tester.pumpAndSettle();
    await tester.timedDrag(
      find.bySemanticsLabel('Mover la opción 1'),
      const Offset(0, 70),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.bySemanticsLabel('Quitar la opción 3'));
    await _tap(tester, find.bySemanticsLabel('Es obligatorio').last);
    await tester.enterText(_fields().at(5), '2');
    await tester.enterText(_fields().at(6), '3');
    await tester.pumpAndSettle();
    expect(find.text('Guarniciones · Elige de 2 a 3'), findsOneWidget);
    await _tap(tester, find.text('Guardar opciones'));

    final body = adapter.requests.singleWhere((r) => r.method == 'POST').data;
    expect(body, containsPair('minSelections', 2));
    expect(body, containsPair('maxSelections', 3));
    expect(
      [for (final item in (body as Map)['modifiers'] as List) item['name']],
      ['Papas', 'Arroz'],
    );
    expect(find.byType(ModifierGroupListPage), findsOneWidget);
  });
}
