import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/fake_http_adapter.dart';

const cashierPermissions = ['sale.create', 'cashregister.close'];

Map<String, dynamic> sessionJson({
  String accountId = 'a1',
  String storeId = 's1',
  bool taxesEnabled = false,
  List<String> extraPermissions = const [],
}) => {
  'account': {'id': accountId, 'email': 'x@y.com', 'name': 'Caja'},
  'roles': <Object?>[],
  'permissions': [...cashierPermissions, ...extraPermissions],
  'store': {
    'id': storeId,
    'name': 'Centro',
    'taxesEnabled': taxesEnabled,
    'isDefault': true,
    'tenantId': 't1',
    'tenantName': 'Casca',
    'businessType': null,
  },
  'stores': <Object?>[],
};

Map<String, dynamic> productJson(
  String id,
  String name, {
  double price = 20,
  double stock = 8,
  String? product,
  String? variant,
  String? barcode,
  double factor = 1,
  bool base = true,
  int presentations = 1,
  Map<String, String> options = const {},
}) => {
  'id': id,
  'productId': product ?? 'p-$id',
  'productVariantId': variant ?? 'v-$id',
  'sellableItemId': 'u-$id',
  'displayName': name,
  'price': price,
  'sku': 'SKU-$id',
  'barcode': barcode,
  'quantity': stock,
  'conversionFactor': factor,
  'allowsDecimalQuantity': false,
  'affectsInventory': true,
  'isBaseUnit': base,
  'presentationCount': presentations,
  'productName': name,
  'image': null,
  'options': [
    for (final (index, option) in options.entries.indexed)
      {'name': option.key, 'value': option.value, 'optionPosition': index},
  ],
};

class OfflineServer {
  bool online = true;
  Map<String, dynamic> session = sessionJson();
  List<Map<String, dynamic>> products = [
    productJson('refresco', 'Refresco', barcode: '750'),
    productJson('gratis', 'Bolsa', price: 0),
  ];
  List<Map<String, dynamic>> referrers = [];
  Future<ResponseBody> Function(RequestOptions options)? onSale;
  Future<ResponseBody> Function(RequestOptions options)? onOfflineSale;
  Future<ResponseBody> Function(RequestOptions options)? onCatalog;
  late final adapter = FakeHttpAdapter(_handle);

  List<RequestOptions> sent(String path) =>
      adapter.requests.where((request) => request.path.endsWith(path)).toList();

  Future<ResponseBody> _handle(RequestOptions options) async {
    if (!online) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    final path = options.path;
    if (path.endsWith('/auth/me')) return jsonResponse({'data': session}, 200);
    if (path.endsWith('/cash-registers/active')) {
      return jsonResponse({
        'data': {
          'cashRegisterShiftId': 'turno',
          'cashRegisterName': 'Caja 1',
          'openedAt': '2026-12-24T09:00:00Z',
          'initialAmount': 0,
          'summary': <String, Object?>{},
        },
      }, 200);
    }
    if (path.endsWith('/pos/catalog')) {
      return onCatalog?.call(options) ??
          jsonResponse({
            'data': {'items': products, 'hasNextPage': false},
          }, 200);
    }
    if (path.endsWith('/referrers')) {
      return jsonResponse({'data': referrers}, 200);
    }
    if (path.endsWith('/sales/offline')) {
      return onOfflineSale?.call(options) ?? saleRegistered();
    }
    if (path.endsWith('/sales')) {
      return onSale?.call(options) ?? saleRegistered();
    }
    return jsonResponse({'data': <Object?>[]}, 200);
  }
}

ResponseBody saleRegistered() => jsonResponse({
  'data': {'id': 'venta', 'saleNumber': 'V01', 'totalAmount': 20},
}, 200);

ResponseBody rejected(int status, String description) => jsonResponse({
  'errors': [
    {'code': 'X', 'description': description},
  ],
}, status);

ProviderContainer offlineContainer(OfflineServer server) {
  final container = ProviderContainer(
    overrides: [cookieJarProvider.overrideWithValue(CookieJar())],
  );
  container.read(dioProvider).httpClientAdapter = server.adapter;
  return container;
}

Future<void> settle([int turns = 60]) async {
  for (var i = 0; i < turns; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<void> openApp(ProviderContainer container) async {
  container.listen(authControllerProvider, (_, _) {});
  await settle();
}
