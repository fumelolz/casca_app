import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, VoidCallback? onTap) {
    return tester.pumpWidget(
      MaterialApp(
        theme: CascaTheme.light,
        home: Center(
          child: CascaPressable(onTap: onTap, child: const Text('Tocar')),
        ),
      ),
    );
  }

  double opacityOf(WidgetTester tester) {
    return tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(CascaPressable),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
  }

  testWidgets('se atenúa al presionar y se recupera al soltar', (tester) async {
    var taps = 0;
    await pump(tester, () => taps++);

    final gesture = await tester.press(find.text('Tocar'));
    await tester.pump(kPressTimeout);
    await tester.pumpAndSettle();
    expect(opacityOf(tester), lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(opacityOf(tester), 1);
    expect(taps, 1);
  });

  testWidgets('un toque rápido alcanza a mostrarse', (tester) async {
    await pump(tester, () {});

    await tester.tap(find.text('Tocar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 45));
    expect(opacityOf(tester), lessThan(1));

    await tester.pumpAndSettle();
    expect(opacityOf(tester), 1);
  });

  testWidgets('sin acción no reacciona', (tester) async {
    await pump(tester, null);

    final gesture = await tester.press(find.text('Tocar'));
    await tester.pump(kPressTimeout);
    await tester.pumpAndSettle();
    expect(opacityOf(tester), 1);

    await gesture.up();
  });
}
