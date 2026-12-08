import 'package:casca_app/app/app.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_auth_repository.dart';

void main() {
  testWidgets('los textos del sistema salen en español', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const CascaApp(),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(Navigator).first);
    final texts = MaterialLocalizations.of(context);

    expect(Localizations.localeOf(context), appLocale);
    expect(texts.copyButtonLabel, 'Copiar');
    expect(texts.pasteButtonLabel, 'Pegar');
  });
}
