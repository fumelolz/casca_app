import 'package:casca_app/core/auth/session_state.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/features/pos/data/pos_catalog_source.dart';
import 'package:casca_app/features/pos/data/saved_catalog_repository.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/variant_picker_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/network/fake_http_adapter.dart';
import '../../../support/offline_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OfflineServer server;
  late ProviderContainer container;

  Future<void> start() async {
    container = offlineContainer(server);
    addTearDown(container.dispose);
    await openApp(container);
  }

  Future<void> download() => container
      .read(savedCatalogRepositoryProvider)
      .download(stillValid: () => true);

  void goOffline() {
    server.online = false;
    container.read(connectionProvider.notifier).lost();
  }

  PosCatalogSource source() => container.read(posCatalogSourceProvider);

  setUp(() => server = OfflineServer());

  test('busca y escanea sin internet', () async {
    await start();
    await download();
    goOffline();

    final found = await source().catalog('refrésco', 1, grouped: false);
    expect(found.items.single.displayName, 'Refresco');
    expect((await source().findByCode('750')).id, 'refresco');
    await expectLater(
      source().findByCode('nada'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'estado', 404)),
    );
  });

  test('los referidores guardados se borran al cambiar de sucursal', () async {
    const juan = ReferrerModel(
      id: 'r1',
      name: 'Juan',
      ratePercent: 15,
      active: true,
    );
    await start();
    final storage = container.read(offlineStorageProvider);
    await storage.saveReferrers([juan], stillValid: () => false);
    expect(await storage.readReferrers(), isEmpty);
    await storage.saveReferrers([juan], stillValid: () => true);
    expect((await storage.readReferrers()).single.ratePercent, 15);

    await storage.saveSession(
      SessionState.fromJson(sessionJson(storeId: 's2')),
    );
    expect(await storage.readReferrers(), isEmpty);
  });

  test('usa lo guardado aunque la app aún crea que hay internet', () async {
    await start();
    await download();
    server.online = false;

    expect((await source().findByCode('750')).price, 20);
  });

  test('agrupa variantes y presentaciones como el servidor', () async {
    server.products = [
      productJson('roja', 'Playera Roja', product: 'pl', price: 150, stock: 2),
      productJson('azul', 'Playera Azul', product: 'pl', price: 170, stock: 3),
      productJson('h1', 'Huevo Pieza', variant: 'h', presentations: 2),
      productJson(
        'h30',
        'Huevo Caja',
        product: 'p-h1',
        variant: 'h',
        factor: 30,
        base: false,
        presentations: 2,
      ),
    ];
    await start();
    await download();
    goOffline();

    final items = (await source().catalog('', 1)).items;
    expect(items.map((item) => item.productId), ['p-h1', 'pl']);
    expect(items.last.variantCount, 2);
    expect(items.last.minPrice, 150);
    expect(items.last.maxPrice, 170);
    expect(items.last.productQuantity, 5);
    expect((await source().productVariants('pl')).map((item) => item.id), [
      'azul',
      'roja',
    ]);
    expect((await source().presentations('h')).map((item) => item.id), [
      'h1',
      'h30',
    ]);
  });

  test('pide y conserva color y talla para elegir sin internet', () async {
    server.products = [
      productJson(
        'roja',
        'Playera Roja M',
        product: 'pl',
        options: {'Color': 'Roja', 'Talla': 'M'},
      ),
      productJson(
        'azul',
        'Playera Azul M',
        product: 'pl',
        options: {'Color': 'Azul', 'Talla': 'M'},
      ),
    ];
    await start();
    await download();
    goOffline();

    final variants = await source().productVariants('pl');
    final groups = optionGroupsOf(variants);

    expect(
      server.sent('/pos/catalog').last.queryParameters['includeOptions'],
      isTrue,
    );
    expect(groups.map((group) => group.name), ['Color', 'Talla']);
    expect(groups.first.values, unorderedEquals(['Roja', 'Azul']));
    expect(variantsMatching(variants, {'Color': 'Roja'}).single.id, 'roja');
  });

  test('una descarga incompleta conserva la lista anterior', () async {
    await start();
    await download();
    server.onCatalog = (options) async => options.queryParameters['page'] == 1
        ? jsonResponse({
            'data': {
              'items': [productJson('nuevo', 'Nuevo')],
              'hasNextPage': true,
            },
          }, 200)
        : jsonResponse({'title': 'Error'}, 500);

    await expectLater(download(), throwsA(isA<ApiException>()));

    final items = await container.read(savedCatalogRepositoryProvider).items();
    expect(items.map((item) => item.id), ['refresco', 'gratis']);
  });

  test('las existencias bajan con lo vendido y no impiden vender', () async {
    await start();
    await download();
    goOffline();
    await source().findByCode('750');

    await container.read(pendingSalesRepositoryProvider).discountStock({
      'v-refresco': 3,
    });
    await settle(2);
    expect((await source().findByCode('750')).quantity, 5);

    await container.read(pendingSalesRepositoryProvider).discountStock({
      'v-refresco': 9,
    });
    await settle(2);
    final empty = await source().findByCode('750');
    expect(empty.quantity, 0);
    expect(isAvailable(empty), isTrue);
  });
}
