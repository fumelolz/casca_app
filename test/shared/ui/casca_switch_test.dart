import 'dart:ui' show Tristate;

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('cambia al tocarlo y anuncia su estado', (tester) async {
    var value = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: CascaTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => CascaSwitch(
              value: value,
              semanticLabel: 'Impresión automática',
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(CascaSwitch));
    await tester.pumpAndSettle();

    expect(value, isTrue);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Impresión automática'))
          .flagsCollection
          .isToggled,
      Tristate.isTrue,
    );
  });
}
