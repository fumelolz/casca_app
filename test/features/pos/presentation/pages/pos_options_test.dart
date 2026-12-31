import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/features/pos/data/saved_catalog_repository.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/presentation/pages/pos_page.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_options_panel.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/offline_app.dart';

Map<String, dynamic> _group(
  String id,
  String name,
  Map<String, double> options, {
  int min = 0,
  int? max,
  bool repeat = false,
}) => {
  'id': id,
  'name': name,
  'minSelections': min,
  'maxSelections': max,
  'allowRepeat': repeat,
  'modifiers': [
    for (final option in options.entries)
      {'id': '$id-${option.key}', 'name': option.key, 'price': option.value},
  ],
};

final _burger = {
  ...productJson('burger', 'Hamburguesa', price: 80),
  'modifierGroups': [
    _group('t', 'Término', {'Medio': 0, 'Bien cocido': 0}, min: 1, max: 1),
    _group('e', 'Extras', {'Queso': 15, 'Tocino': 20}, max: 2),
  ],
};
final _fries = {
  ...productJson('papas', 'Papas', price: 40),
  'modifierGroups': [
    _group('s', 'Salsas', {'Catsup': 0}),
  ],
};

final _wings = {
  ...productJson('alitas', 'Alitas', price: 120),
  'modifierGroups': [
    _group(
      'sabor',
      'Sabor',
      {'BBQ': 0, 'Mango': 5},
      min: 2,
      max: 2,
      repeat: true,
    ),
  ],
};

Future<void> _pump(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> _open(
  WidgetTester tester,
  OfflineServer server, {
  Size size = const Size(1200, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = offlineContainer(server);

  Future<void> wait(Future<void> future) async {
    var done = false;
    future.whenComplete(() => done = true).ignore();
    for (var i = 0; i < 100 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(done, isTrue);
  }

  await wait(container.read(authControllerProvider.notifier).restoreSession());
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
        home: const Scaffold(body: PosPage()),
      ),
    ),
  );
  await _pump(tester);
  return container;
}

Future<void> _close(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox.shrink());
  container.dispose();
  await tester.pump(const Duration(seconds: 1));
}

Finder _card(String id) => find.byKey(ValueKey('pos-item-$id'));

void main() {
  late OfflineServer server;

  setUp(
    () =>
        server = OfflineServer()
          ..products = [_burger, _fries, _wings, productJson('agua', 'Agua')],
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await _pump(tester);
  }

  testWidgets('elige opciones, avisa lo obligatorio y suma los extras', (
    tester,
  ) async {
    final container = await _open(tester, server);

    await tap(tester, _card('burger'));
    expect(find.byType(PosOptionsPanel), findsOneWidget);
    expect(tester.getTopRight(find.byType(PosOptionsPanel)).dx, 1200);
    expect(find.text('Término · Elige 1'), findsOneWidget);
    expect(find.text('Queso'), findsNothing);

    await tap(tester, find.text('Agregar · \$80'));
    expect(find.text('Elige una opción de Término'), findsOneWidget);

    await tap(tester, find.text('Medio'));
    expect(find.text('Elige una opción de Término'), findsNothing);
    await tap(tester, find.text('Extras'));
    await tap(tester, find.text('Queso'));
    await tap(tester, find.text('Extras'));
    expect(find.text('Queso'), findsOneWidget);
    expect(find.text('+\$15'), findsOneWidget);
    await tap(tester, find.text('Agregar nota'));
    await tester.enterText(
      find.descendant(
        of: find.byType(PosOptionsPanel),
        matching: find.descendant(
          of: find.byType(CascaInput),
          matching: find.byType(TextField),
        ),
      ),
      'Sin cebolla',
    );
    await tap(
      tester,
      find.bySemanticsLabel('Aumentar cantidad de Hamburguesa'),
    );
    await tap(tester, find.text('Agregar · \$190'));

    final line = container.read(cartProvider).lines.single;
    expect(line.quantity, 2);
    expect(line.options.note, 'Sin cebolla');
    expect(find.text('Medio, Queso\nNota: Sin cebolla'), findsOneWidget);
    expect(find.text('Cobrar \$190.00'), findsOneWidget);

    await tap(tester, find.text('Medio, Queso\nNota: Sin cebolla'));
    await tap(tester, find.text('Extras'));
    await tap(tester, find.text('Tocino'));
    await tap(tester, find.text('Guardar · \$230'));
    expect(container.read(cartProvider).lines.single.unitPrice, 115);
    await _close(tester, container);
  });

  testWidgets('elige la misma opción dos veces en un teléfono', (tester) async {
    final container = await _open(tester, server, size: const Size(360, 700));
    await tap(tester, _card('alitas'));
    await tap(tester, find.bySemanticsLabel('Aumentar cantidad de Mango'));
    await tap(tester, find.text('Agregar · \$125'));
    expect(find.text('Elige al menos 2 opciones de Sabor'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Aumentar cantidad de Mango'));
    await tap(tester, find.bySemanticsLabel('Aumentar cantidad de BBQ'));
    await tap(tester, find.text('Agregar · \$130'));
    final options = container.read(cartProvider).lines.single.options;
    expect(options.modifierIds, ['sabor-Mango', 'sabor-Mango']);
    expect(tester.takeException(), isNull);
    await _close(tester, container);
  });

  testWidgets('sin opciones se agrega directo', (tester) async {
    final container = await _open(tester, server);
    await tap(tester, _card('agua'));
    expect(find.byType(PosOptionsPanel), findsNothing);
    expect(container.read(cartProvider).lines, hasLength(1));
    await _close(tester, container);
  });

  testWidgets('sin opciones la nota se agrega desde el menú', (tester) async {
    final container = await _open(tester, server);
    await tap(tester, _card('agua'));
    expect(find.text('Agregar nota'), findsNothing);

    await tap(tester, find.bySemanticsLabel('Acciones de Agua'));
    await tap(tester, find.text('Agregar nota'));
    await tester.enterText(
      find.descendant(
        of: find.byType(PosOptionsPanel),
        matching: find.descendant(
          of: find.byType(CascaInput),
          matching: find.byType(TextField),
        ),
      ),
      'Bien fría',
    );
    await tap(tester, find.textContaining('Guardar'));

    expect(container.read(cartProvider).lines.single.options.note, 'Bien fría');
    expect(find.text('Nota: Bien fría'), findsOneWidget);
    await _close(tester, container);
  });

  testWidgets('en teléfono el panel sube desde abajo sin desbordar', (
    tester,
  ) async {
    final container = await _open(tester, server, size: const Size(360, 700));
    await tap(tester, _card('burger'));
    expect(find.byType(PosOptionsPanel), findsOneWidget);
    expect(tester.getBottomLeft(find.byType(PosOptionsPanel)).dy, 700);
    expect(tester.takeException(), isNull);
    await _close(tester, container);
  });

  testWidgets('sin internet bloquea lo obligatorio y agrega lo opcional', (
    tester,
  ) async {
    final container = await _open(tester, server);
    server.online = false;
    container.read(connectionProvider.notifier).lost();
    await _pump(tester);

    await tap(tester, _card('burger'));
    expect(find.text(offlineRequiredOptionsMessage), findsOneWidget);
    expect(container.read(cartProvider).lines, isEmpty);

    await tap(tester, _card('papas'));
    expect(find.byType(PosOptionsPanel), findsNothing);
    expect(container.read(cartProvider).lines.single.options.isEmpty, isTrue);
    await _close(tester, container);
  });
}
