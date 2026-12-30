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
    if (line.options.modifiers.isNotEmpty)
      'modifierIds': line.options.modifierIds,
    'note': ?line.options.note,
  };
}

Map<String, dynamic> _comboRequest(CartLine line) {
  return {
    'productId': line.item.productId,
    'quantity': line.quantity.toInt(),
    'customPrice': line.customPrice,
    'priceListId': line.priceListId,
    'selections': [
      for (final piece in line.combo)
        {
          'comboPartId': piece.comboPartId,
          'sellableItemId': piece.sellableItemId,
          if (piece.options.modifiers.isNotEmpty)
            'modifierIds': piece.options.modifierIds,
          'note': ?piece.options.note,
        },
    ],
  };
}

Map<String, dynamic> _linesRequest(List<CartLine> lines) {
  final combos = comboLines(lines);
  return {
    'items': [for (final line in looseLines(lines)) _itemRequest(line)],
    if (combos.isNotEmpty)
      'combos': [for (final line in combos) _comboRequest(line)],
  };
}

Map<String, dynamic> previewRequest(List<CartLine> lines, String? priceListId) {
  return {..._linesRequest(lines), 'priceListId': priceListId};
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
    ..._linesRequest(lines),
    'priceListId': priceListId,
  };
}
