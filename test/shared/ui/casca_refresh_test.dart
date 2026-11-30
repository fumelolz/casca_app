import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Future<void> Function() onRefresh) {
    return tester.pumpWidget(
      MaterialApp(
        theme: CascaTheme.light,
        home: Material(
          child: CascaRefresh(
            onRefresh: onRefresh,
            child: const SingleChildScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              child: Text('Contenido'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> pull(WidgetTester tester) async {
    await tester.fling(find.text('Contenido'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
  }

  testWidgets('al jalar actualiza aunque el contenido sea corto', (
    tester,
  ) async {
    var refreshes = 0;
    await pump(tester, () async => refreshes++);

    await pull(tester);

    expect(refreshes, 1);
    expect(find.text('No fue posible actualizar.'), findsNothing);
  });

  testWidgets('si falla conserva el contenido y avisa un momento', (
    tester,
  ) async {
    await pump(tester, () async => throw Exception('sin red'));

    await pull(tester);

    expect(find.text('Contenido'), findsOneWidget);
    expect(find.text('No fue posible actualizar.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('No fue posible actualizar.'), findsNothing);
  });
}
