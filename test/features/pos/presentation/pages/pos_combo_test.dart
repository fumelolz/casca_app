import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/data/saved_catalog_repository.dart';
import 'package:casca_app/features/pos/presentation/pages/pos_page.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_combo_panel.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_option_rows.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/combo_json.dart';
import '../../../../support/offline_app.dart';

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
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await _pump(tester);
  }

  for (final size in const [Size(1200, 1000), Size(360, 760)]) {
    testWidgets('elige lo del combo y lo agrega a ${size.width}', (
      tester,
    ) async {
      final server = OfflineServer()
        ..products = [wingsComboJson(), productJson('agua', 'Agua')];
      final container = await _open(tester, server, size: size);

      await tap(tester, _card('combo'));
      expect(find.byType(PosComboPanel), findsOneWidget);
      await tap(tester, find.text(r'Agregar · $159'));
      expect(find.byType(PosComboPanel), findsOneWidget);

      await tap(tester, find.text('BBQ').at(0));
      await tap(tester, find.text('Mango').at(1));
      await tap(tester, find.text(r'Agregar · $159'));
      expect(find.text('Elige una opción de Bebida'), findsOneWidget);
      await tap(tester, find.text('Cerveza'));
      expect(find.text('Elige una opción de Bebida'), findsNothing);
      await tap(tester, find.text('Agregar nota'));
      await tester.enterText(
        find.descendant(
          of: find.byType(PosNoteField),
          matching: find.byType(TextField),
        ),
        'Sin cebolla',
      );
      await tap(tester, find.text(r'Agregar · $174'));

      expect(find.byType(PosComboPanel), findsNothing);
      final line = container.read(cartProvider).lines.single;
      expect(line.unitPrice, 174);
      expect(line.combo.first.options.note, 'Sin cebolla');
      expect(line.combo.last.options.note, isNull);
      expect(
        [for (final piece in line.combo) piece.name],
        ['Orden de alitas', 'Orden de alitas', 'Cerveza'],
      );
      expect(tester.takeException(), isNull);
      await _close(tester, container);
    });
  }

  testWidgets('lo opcional empieza cerrado y resume lo elegido', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: CascaTheme.light,
        home: Scaffold(
          body: PosComboPanel(
            item: PosCatalogItemModel.fromJson(wingsComboJson()),
            unitPrice: 159,
          ),
        ),
      ),
    );
    expect(find.text('2 × Orden de alitas'), findsOneWidget);
    expect(find.text('Flan'), findsNothing);

    await tap(tester, find.text('Postre'));
    await tap(tester, find.text('Flan'));
    await tap(tester, find.text('Postre'));
    expect(find.text('Flan'), findsOneWidget);
    expect(find.text(r'+$30'), findsOneWidget);
    expect(find.text(r'Agregar · $189'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin internet no muestra los combos', (tester) async {
    final server = OfflineServer()
      ..products = [wingsComboJson(), productJson('agua', 'Agua')];
    final container = await _open(tester, server);
    expect(_card('combo'), findsOneWidget);

    server.online = false;
    container.read(connectionProvider.notifier).lost();
    await _pump(tester);

    expect(_card('combo'), findsNothing);
    expect(_card('agua'), findsOneWidget);
    await _close(tester, container);
  });

  testWidgets('anida las opciones y distingue una de varias', (tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final json = wingsComboJson();
    final parts = (json['combo'] as Map)['parts'] as List;
    ((parts[1] as Map)['choices'] as List)[1]['modifierGroups'] = [
      for (final (name, max, names) in [
        ('Tipo', 1, ['Clara', 'Oscura']),
        ('Con', 2, ['Hielo', 'Sal']),
      ])
        {
          'id': name,
          'name': name,
          'minSelections': 0,
          'maxSelections': max,
          'allowRepeat': false,
          'modifiers': [
            for (final option in names)
              {'id': option, 'name': option, 'price': 0},
          ],
        },
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: CascaTheme.light,
        home: Scaffold(
          body: PosComboPanel(
            item: PosCatalogItemModel.fromJson(json),
            unitPrice: 159,
          ),
        ),
      ),
    );
    expect(find.text('Clara'), findsNothing);

    await tap(tester, find.text('Cerveza'));
    expect(find.text('Clara'), findsNothing);
    await tap(tester, find.text('Tipo'));
    await tap(tester, find.text('Con'));
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Clara'), top('Oscura'));
    expect(top('Hielo'), top('Sal'));

    await tap(tester, find.text('Clara'));
    await tap(tester, find.text('Hielo'));
    final checked = tester
        .widgetList<PosChoiceMark>(find.byType(PosChoiceMark))
        .where((mark) => mark.checked);
    expect(checked.map((mark) => mark.onlyOne), [true, false]);
    expect(tester.takeException(), isNull);
  });
}
