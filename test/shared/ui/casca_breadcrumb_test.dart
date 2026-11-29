import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<List<String>> _pump(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final taps = <String>[];

  await tester.pumpWidget(
    MaterialApp(
      theme: CascaTheme.light,
      home: Scaffold(
        body: CascaBreadcrumb(
          parent: CascaCrumb(
            label: 'Conteos de inventario',
            onTap: () => taps.add('padre'),
          ),
          title: 'Detalle del conteo',
        ),
      ),
    ),
  );
  return taps;
}

void main() {
  testWidgets('en pantalla ancha muestra el padre y la pantalla actual', (
    tester,
  ) async {
    await _pump(tester, 1200);

    expect(find.text('Conteos de inventario'), findsOneWidget);
    expect(find.text('Detalle del conteo'), findsOneWidget);
  });

  testWidgets('en teléfono muestra solo la actual y regresa al tocarla', (
    tester,
  ) async {
    final taps = await _pump(tester, 360);

    expect(find.text('Conteos de inventario'), findsNothing);
    await tester.tap(find.text('Detalle del conteo'));

    expect(taps, ['padre']);
    expect(tester.takeException(), isNull);
  });
}
