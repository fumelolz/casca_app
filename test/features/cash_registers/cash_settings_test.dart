import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/features/cash_registers/presentation/pages/cash_settings_page.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/fake_http_adapter.dart';

void main() {
  testWidgets('activa el corte ciego', (tester) async {
    var enabled = false;
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        requests.add(options);
        if (options.method == 'PUT') {
          enabled = (options.data as Map)['blindClose'] as bool;
          return jsonResponse({'data': null}, 200);
        }
        return jsonResponse({
          'data': {'blindClose': enabled},
        }, 200);
      });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(
            ApiClient(dio, DefaultCookieJar()),
          ),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: const Scaffold(body: CashSettingsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CascaCheckbox));
    await tester.pumpAndSettle();

    expect(requests.where((r) => r.method == 'PUT').single.data, {
      'blindClose': true,
    });
    expect(
      tester.widget<CascaCheckbox>(find.byType(CascaCheckbox)).value,
      isTrue,
    );
  });
}
