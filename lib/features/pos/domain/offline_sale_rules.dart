import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';

const String offlineCashOnlyMessage =
    'Sin internet solo puedes cobrar en efectivo.';
const String offlinePublicPriceMessage =
    'Quita la lista de precios o el precio personalizado para cobrar sin internet.';
const String offlineCustomerMessage =
    'Quita el cliente para cobrar sin internet.';
const String offlineComboMessage = 'Necesitas internet para vender combos.';
const String offlineNoPriceMessage =
    'Este producto no tiene precio. No se puede vender sin internet.';
const String offlineNoMetalPriceMessage =
    'No hay un precio de la plata guardado. Conéctate a internet para vender este producto.';
const String offlineRequiredOptionsMessage =
    'Necesitas internet para elegir las opciones de este producto.';
const String offlineOptionsMessage =
    'Quita las opciones y las notas para cobrar sin internet.';
const String offlineRequiredOptionsInCartMessage =
    'Quita los productos con opciones obligatorias para cobrar sin internet.';
const String offlinePriceChangedMessage =
    'El precio cambió. Quita el producto y vuelve a agregarlo para cobrar sin internet.';
const String offlineSaveError =
    'No fue posible guardar la venta en este dispositivo. Inténtalo de nuevo.';

bool hasPublicPrice(CartLine line) =>
    line.customPrice == null &&
    line.priceListId == null &&
    line.metalPrice == null &&
    !line.item.fromPriceList;

String? offlineSaleBlock(
  List<CartLine> lines, {
  required String? priceListId,
  required bool hasCustomer,
  required Duration timeLeft,
}) {
  if (timeLeft <= Duration.zero) return offlineExpiredMessage;
  if (hasCustomer) return offlineCustomerMessage;
  if (lines.any((line) => line.isCombo)) return offlineComboMessage;
  if (lines.any((line) => requiresOptions(line.item.modifierGroups))) {
    return offlineRequiredOptionsInCartMessage;
  }
  if (lines.any((line) => !line.options.isEmpty)) return offlineOptionsMessage;
  if (priceListId != null || !lines.every(hasPublicPrice)) {
    return offlinePublicPriceMessage;
  }
  if (lines.any((line) => line.item.metalPriceMissing)) {
    return offlineNoMetalPriceMessage;
  }
  if (lines.any((line) => line.item.price <= 0)) return offlineNoPriceMessage;
  return null;
}

bool isCashPayment(Payment payment) =>
    payment.receivedCents != null &&
    payment.lines.every((line) => line.method == PaymentMethod.cash);

List<Map<String, dynamic>> offlineSaleItems(List<CartLine> lines) => [
  for (final line in lines)
    {
      'productId': line.item.productId,
      'productVariantId': line.item.productVariantId,
      'sellableItemId': line.item.sellableItemId,
      'quantity': line.quantity,
      'unitPrice': line.item.price,
    },
];

Map<String, double> soldStock(List<CartLine> lines) {
  final sold = <String, double>{};
  for (final line in lines) {
    if (!line.item.affectsInventory) continue;
    sold.update(
      line.item.productVariantId ?? line.item.productId,
      (quantity) => quantity + baseQuantityFor(line.item, line.quantity),
      ifAbsent: () => baseQuantityFor(line.item, line.quantity),
    );
  }
  return sold;
}

SaleCommissionModel? offlineCommission(
  ReferrerModel? referrer, {
  required String saleKey,
  required double total,
}) {
  if (referrer == null) return null;
  return SaleCommissionModel(
    id: saleKey,
    referrerId: referrer.id,
    referrerName: referrer.name,
    ratePercent: referrer.ratePercent,
    amount: referralCommissionCents(total, referrer.ratePercent) / 100,
    status: pendingCommissionStatus,
  );
}

SaleTicket offlineTicket(
  List<CartLine> lines,
  Payment payment, {
  required String offlineNumber,
  required DateTime soldOn,
  SaleCommissionModel? commission,
}) {
  final preview = untaxedPreview(lines);
  return SaleTicket(
    saleNumber: offlineNumber,
    provisional: true,
    createdAt: soldOn,
    items: [
      for (final (index, line) in lines.indexed)
        TicketItem(
          name: line.item.displayName,
          quantity: line.quantity,
          unitPrice: line.item.price,
          total: preview.items[index].lineTotal,
        ),
    ],
    payments: [
      for (final part in payment.lines)
        TicketPayment(
          method: part.method.code,
          amount: part.amountCents / 100,
          cashReceived: payment.receivedCents! / 100,
          changeGiven: (payment.changeCents ?? 0) / 100,
        ),
    ],
    subtotal: preview.subtotal,
    total: preview.finalTotal,
    commission: commission,
  );
}
