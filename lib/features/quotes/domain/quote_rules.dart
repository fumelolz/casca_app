import 'package:casca_app/features/quotes/data/models/quote_model.dart';

const List<int> quoteValidityDays = [7, 15, 30];
const int defaultValidityDays = 15;
const int expiringSoonDays = 3;

class QuoteDraftLine {
  const QuoteDraftLine({
    required this.productId,
    required this.sellableItemId,
    required this.type,
    required this.name,
    required this.quantity,
    this.productVariantId,
    this.sku,
    this.allowsDecimals = true,
    this.thumbnailPaths = const [],
  });

  factory QuoteDraftLine.fromProduct(QuoteProductModel product) {
    return QuoteDraftLine(
      productId: product.productId,
      productVariantId: product.productVariantId,
      sellableItemId: product.sellableItemId,
      type: product.type,
      name: product.displayName,
      sku: product.sku,
      quantity: 1,
      allowsDecimals: product.allowsDecimalQuantity,
      thumbnailPaths: product.thumbnailPaths,
    );
  }

  factory QuoteDraftLine.fromItem(QuoteItemModel item) {
    return QuoteDraftLine(
      productId: item.productId,
      productVariantId: item.productVariantId,
      sellableItemId: item.sellableItemId,
      type: item.type,
      name: item.displayName,
      sku: item.sku,
      quantity: item.quantity,
    );
  }

  final String productId;
  final String? productVariantId;
  final String sellableItemId;
  final int type;
  final String name;
  final String? sku;
  final double quantity;
  final bool allowsDecimals;
  final List<String> thumbnailPaths;

  String get key => '$productId:${productVariantId ?? ''}:$sellableItemId';

  QuoteDraftLine withQuantity(double quantity) {
    return QuoteDraftLine(
      productId: productId,
      productVariantId: productVariantId,
      sellableItemId: sellableItemId,
      type: type,
      name: name,
      sku: sku,
      quantity: double.parse(quantity.toStringAsFixed(3)),
      allowsDecimals: allowsDecimals,
      thumbnailPaths: thumbnailPaths,
    );
  }
}

List<QuoteDraftLine> addToLines(
  List<QuoteDraftLine> lines,
  QuoteProductModel product,
) {
  if (!lines.any((line) => line.key == product.key)) {
    return [...lines, QuoteDraftLine.fromProduct(product)];
  }
  return [
    for (final line in lines)
      line.key == product.key ? line.withQuantity(line.quantity + 1) : line,
  ];
}

List<Map<String, Object?>> quoteItemsRequest(List<QuoteDraftLine> lines) {
  return [
    for (final line in lines)
      {
        'productId': line.productId,
        'productVariantId': line.productVariantId,
        'sellableItemId': line.sellableItemId,
        'type': line.type,
        'quantity': line.quantity,
      },
  ];
}

DateTime expirationFor(int days, DateTime now) {
  return DateTime(now.year, now.month, now.day + days, 23, 59, 59);
}

int daysUntil(DateTime date, DateTime now) {
  final local = date.toLocal();
  return DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
}

String expirationText(DateTime expiresAt, DateTime now) {
  final days = daysUntil(expiresAt, now);
  return switch (days) {
    0 => expiresAt.isBefore(now) ? 'Venció hoy' : 'Vence hoy',
    1 => 'Vence mañana',
    -1 => 'Venció ayer',
    > 1 => 'Vence en $days días',
    _ => 'Venció hace ${-days} días',
  };
}

bool isExpiringSoon(QuoteStatus status, DateTime expiresAt, DateTime now) {
  return status == QuoteStatus.pending &&
      daysUntil(expiresAt, now) <= expiringSoonDays;
}

String quoteStatusLabel(QuoteStatus status) {
  return switch (status) {
    QuoteStatus.pending => 'Vigente',
    QuoteStatus.converted => 'Convertida',
    QuoteStatus.expired => 'Vencida',
    QuoteStatus.cancelled => 'Cancelada',
  };
}
