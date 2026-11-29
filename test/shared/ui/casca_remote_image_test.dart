import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(List<String> paths) => MaterialApp(
  theme: CascaTheme.light,
  home: Center(
    child: SizedBox.square(
      dimension: 100,
      child: CascaRemoteImage(paths: paths),
    ),
  ),
);

void main() {
  testWidgets('mientras carga muestra un esqueleto del tamaño del recuadro', (
    tester,
  ) async {
    await tester.pumpWidget(_app(['/images/foto.webp']));

    expect(tester.getSize(find.byType(CascaSkeleton)), const Size(100, 100));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sin imagen muestra el ícono sin esqueleto', (tester) async {
    await tester.pumpWidget(_app(const []));

    expect(find.byType(CascaIcon), findsOneWidget);
    expect(find.byType(CascaSkeleton), findsNothing);
  });
}
