import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/database/app_database.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/offline_app.dart';

void main() {
  late AppDatabase database;
  late OfflineServer server;

  setUp(() {
    database = debugCascaDatabase!();
    server = OfflineServer();
  });
  tearDown(() => database.close());

  Future<ProviderContainer> open() async {
    final container = ProviderContainer(
      overrides: [
        cookieJarProvider.overrideWithValue(CookieJar()),
        appDatabaseProvider.overrideWithValue(database),
      ],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server.adapter;
    await openApp(container);
    return container;
  }

  Future<void> openShift(ProviderContainer container) async {
    container.listen(currentShiftProvider, (_, _) {});
    await settle();
  }

  test('abre sin internet con la sesión y el turno guardados', () async {
    await openShift(await open());
    server.online = false;

    final container = await open();
    await openShift(container);
    final auth = container.read(authControllerProvider);

    expect(auth.status, AuthStatus.authenticated);
    expect(auth.offline, isTrue);
    expect(auth.session!.account.id, 'a1');
    expect(container.read(offlineModeProvider), isTrue);
    expect(container.read(currentShiftProvider).value?.shiftId, 'turno');
    expect(container.read(connectionProvider.notifier).lastContact, isNotNull);

    server.online = true;
    await container.read(authControllerProvider.notifier).refreshSession();
    expect(container.read(authControllerProvider).offline, isFalse);
    expect(container.read(offlineModeProvider), isFalse);
  });

  test('sin turno guardado muestra el error de conexión', () async {
    await open();
    server.online = false;

    final container = await open();

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.connectionFailed,
    );
  });

  test('cerrar sesión borra la sesión guardada', () async {
    final first = await open();
    await openShift(first);
    await first.read(authControllerProvider.notifier).signOut();
    await settle();
    server.online = false;

    final container = await open();

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.connectionFailed,
    );
    expect(await OfflineStorage(() => database).readLastContact(), isNull);
  });

  test('una tienda con impuestos no guarda datos para vender', () async {
    server.session = sessionJson(taxesEnabled: true);
    await openShift(await open());

    final storage = OfflineStorage(() => database);
    expect(await storage.readSession(), isNull);
    expect(await storage.readShift(), isNull);
  });

  test('cambiar de sucursal borra los productos y el turno', () async {
    await openShift(await open());
    await database
        .into(database.savedProducts)
        .insert(
          SavedProductsCompanion.insert(
            id: 'x',
            stockId: 'v',
            quantity: 1,
            data: '{}',
          ),
        );
    server.session = sessionJson(storeId: 's2');

    await open();

    expect(await database.select(database.savedProducts).get(), isEmpty);
    expect(await OfflineStorage(() => database).readShift(), isNull);
  });
}
