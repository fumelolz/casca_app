import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/core/payments/payment_rules.dart';

Map<String, dynamic> _itemRequest(CartLine line) {
  return {
    'productId': line.item.productId,
    'productVariantId': line.item.productVariantId,
    'sellableItemId': line.item.sellableItemId,
    'quantity': line.quantity,
    'customPrice': line.customPrice,
    'priceListId': line.priceListId,
    'metalPrice': ?line.metalPrice,
  };
}

Map<String, dynamic> previewRequest(List<CartLine> lines, String? priceListId) {
  return {
    'items': [for (final line in lines) _itemRequest(line)],
    'priceListId': priceListId,
  };
}

Map<String, dynamic> saleRequest(
  List<CartLine> lines,
  Payment payment, {
  String? priceListId,
  String? customerId,
  String? referrerId,
}) {
  return {
    'customerId': customerId,
    'referrerId': ?referrerId,
    'payments': paymentRequest(payment),
    'notes': '',
    'items': [for (final line in lines) _itemRequest(line)],
    'priceListId': priceListId,
  };
}
