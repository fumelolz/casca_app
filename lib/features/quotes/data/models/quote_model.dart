double _amount(Object? value) => (value as num?)?.toDouble() ?? 0;

enum QuoteStatus {
  pending(0),
  converted(1),
  expired(2),
  cancelled(3);

  const QuoteStatus(this.code);

  final int code;

  static QuoteStatus fromCode(int code) {
    return values.firstWhere(
      (status) => status.code == code,
      orElse: () => cancelled,
    );
  }
}

class QuoteListItemModel {
  const QuoteListItemModel({
    required this.id,
    required this.quoteNumber,
    required this.status,
    required this.total,
    required this.createdAt,
    required this.expiresAt,
    this.customerName,
    this.saleNumber,
  });

  factory QuoteListItemModel.fromJson(Map<String, dynamic> json) {
    return QuoteListItemModel(
      id: json['id'] as String,
      quoteNumber: json['quoteNumber'] as String,
      status: QuoteStatus.fromCode(json['status'] as int),
      total: _amount(json['total']),
      createdAt: DateTime.parse(json['createdOnUtc'] as String),
      expiresAt: DateTime.parse(json['expiresOnUtc'] as String),
      customerName: json['customerName'] as String?,
      saleNumber: json['saleNumber'] as String?,
    );
  }

  final String id;
  final String quoteNumber;
  final QuoteStatus status;
  final double total;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String? customerName;
  final String? saleNumber;
}

class QuoteCustomerModel {
  const QuoteCustomerModel({required this.id, required this.name, this.phone});

  factory QuoteCustomerModel.fromJson(Map<String, dynamic> json) {
    return QuoteCustomerModel(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
    );
  }

  final String id;
  final String name;
  final String? phone;
}

class QuoteItemModel {
  const QuoteItemModel({
    required this.productId,
    required this.sellableItemId,
    required this.displayName,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
    this.productVariantId,
    this.sku,
  });

  factory QuoteItemModel.fromJson(Map<String, dynamic> json) {
    return QuoteItemModel(
      productId: json['productId'] as String,
      productVariantId: json['productVariantId'] as String?,
      sellableItemId: json['sellableItemId'] as String,
      displayName: json['displayName'] as String,
      unitPrice: _amount(json['unitPrice']),
      quantity: _amount(json['quantity']),
      lineTotal: _amount(json['lineTotal']),
      sku: json['sku'] as String?,
    );
  }

  final String productId;
  final String? productVariantId;
  final String sellableItemId;
  final String displayName;
  final double unitPrice;
  final double quantity;
  final double lineTotal;
  final String? sku;

  String get key => '$productId:${productVariantId ?? ''}:$sellableItemId';
}

class QuoteTotalsModel {
  const QuoteTotalsModel({
    required this.items,
    required this.subtotal,
    required this.ivaTotal,
    required this.iepsTotal,
    required this.roundingAdjustment,
    required this.total,
  });

  factory QuoteTotalsModel.fromJson(Map<String, dynamic> json) {
    return QuoteTotalsModel(
      items: [
        for (final item in json['items'] as List<Object?>)
          QuoteItemModel.fromJson(item as Map<String, dynamic>),
      ],
      subtotal: _amount(json['subtotal']),
      ivaTotal: _amount(json['ivaTotal']),
      iepsTotal: _amount(json['iepsTotal']),
      roundingAdjustment: _amount(json['roundingAdjustment']),
      total: _amount(json['total']),
    );
  }

  final List<QuoteItemModel> items;
  final double subtotal;
  final double ivaTotal;
  final double iepsTotal;
  final double roundingAdjustment;
  final double total;
}

class QuoteDetailModel {
  const QuoteDetailModel({
    required this.id,
    required this.quoteNumber,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    required this.totals,
    this.notes,
    this.saleNumber,
    this.saleId,
    this.customer,
  });

  factory QuoteDetailModel.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'] as Map<String, dynamic>?;
    return QuoteDetailModel(
      id: json['id'] as String,
      quoteNumber: json['quoteNumber'] as String,
      status: QuoteStatus.fromCode(json['status'] as int),
      createdAt: DateTime.parse(json['createdOnUtc'] as String),
      expiresAt: DateTime.parse(json['expiresOnUtc'] as String),
      totals: QuoteTotalsModel.fromJson(json),
      notes: json['notes'] as String?,
      saleNumber: json['saleNumber'] as String?,
      saleId: json['saleId'] as String?,
      customer: customer == null ? null : QuoteCustomerModel.fromJson(customer),
    );
  }

  final String id;
  final String quoteNumber;
  final QuoteStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;
  final QuoteTotalsModel totals;
  final String? notes;
  final String? saleNumber;
  final String? saleId;
  final QuoteCustomerModel? customer;
}

class QuoteProductModel {
  const QuoteProductModel({
    required this.productId,
    required this.sellableItemId,
    required this.displayName,
    required this.price,
    required this.sku,
    required this.allowsDecimalQuantity,
    this.productVariantId,
    this.thumbnailPaths = const [],
    this.requiresOptions = false,
    this.isCombo = false,
  });

  factory QuoteProductModel.fromJson(Map<String, dynamic> json) {
    final image = json['image'] as Map<String, dynamic>?;
    return QuoteProductModel(
      productId: json['productId'] as String,
      productVariantId: json['productVariantId'] as String?,
      sellableItemId: json['sellableItemId'] as String,
      displayName: json['displayName'] as String,
      price: _amount(json['price']),
      sku: json['sku'] as String? ?? '',
      allowsDecimalQuantity: json['allowsDecimalQuantity'] as bool,
      thumbnailPaths: [
        for (final key in ['webpThumbnailUrl', 'thumbnailUrl', 'webpUrl'])
          if (image?[key] case final String path when path.isNotEmpty) path,
      ],
      requiresOptions: (json['modifierGroups'] as List? ?? const []).any(
        (group) => ((group as Map)['minSelections'] as num? ?? 0) > 0,
      ),
      isCombo: json['combo'] != null,
    );
  }

  final String productId;
  final String? productVariantId;
  final String sellableItemId;
  final String displayName;
  final double price;
  final String sku;
  final bool allowsDecimalQuantity;
  final List<String> thumbnailPaths;
  final bool requiresOptions;
  final bool isCombo;

  String get key => '$productId:${productVariantId ?? ''}:$sellableItemId';
}
