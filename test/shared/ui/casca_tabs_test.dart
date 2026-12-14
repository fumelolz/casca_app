import 'dart:ui' show Tristate;

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('cambia de pestaña y marca la elegida', (tester) async {
    var value = 'tickets';
    await tester.pumpWidget(
      MaterialApp(
        theme: CascaTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => CascaTabs<String>(
              tabs: const [
                CascaTab(value: 'tickets', label: 'Tickets'),
                CascaTab(value: 'labels', label: 'Etiquetas'),
              ],
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Etiquetas'));
    await tester.pumpAndSettle();

    expect(value, 'labels');
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Etiquetas'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
  });
}
