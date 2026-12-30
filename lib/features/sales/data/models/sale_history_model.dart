import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/sales/sale_combo.dart';

double _amount(Object? value) => (value as num?)?.toDouble() ?? 0;

DateTime? _date(Object? value) {
  return value == null ? null : DateTime.parse(value as String);
}

List<T> _items<T>(Object? value, T Function(Map<String, dynamic>) fromJson) {
  return [
    for (final item in (value as List<Object?>?) ?? const [])
      fromJson(item as Map<String, dynamic>),
  ];
}

class SalePaymentModel {
  const SalePaymentModel({
    required this.method,
    required this.amount,
    this.cashReceived,
    this.changeGiven,
  });

  factory SalePaymentModel.fromJson(Map<String, dynamic> json) {
    return SalePaymentModel(
      method: json['method'] as int,
      amount: _amount(json['amount']),
      cashReceived: (json['cashReceived'] as num?)?.toDouble(),
      changeGiven: (json['changeGiven'] as num?)?.toDouble(),
    );
  }

  final int method;
  final double amount;
  final double? cashReceived;
  final double? changeGiven;
}

class SaleListItemModel {
  const SaleListItemModel({
    required this.id,
    required this.saleNumber,
    required this.status,
    required this.payments,
    required this.total,
    this.createdAt,
  });

  factory SaleListItemModel.fromJson(Map<String, dynamic> json) {
    return SaleListItemModel(
      id: json['id'] as String,
      saleNumber: json['saleNumber'] as String,
      status: json['status'] as int,
      payments: _items(json['payments'], SalePaymentModel.fromJson),
      total: _amount(json['totalAmount']),
      createdAt: _date(json['createdOnUtc']),
    );
  }

  final String id;
  final String saleNumber;
  final int status;
  final List<SalePaymentModel> payments;
  final double total;
  final DateTime? createdAt;
}

class SaleLineModel {
  const SaleLineModel({
    required this.id,
    required this.name,
    required this.unitName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    required this.total,
    this.returnedQuantity = 0,
    this.details = '',
    this.comboId,
  });

  factory SaleLineModel.fromJson(Map<String, dynamic> json) {
    return SaleLineModel(
      id: json['id'] as String,
      name: json['displayName'] as String,
      unitName: json['saleUnitName'] as String? ?? '',
      quantity: _amount(json['quantity']),
      unitPrice: _amount(json['unitPrice']),
      subtotal: _amount(json['subtotal']),
      total: _amount(json['total']),
      returnedQuantity: _amount(json['returnedQuantity']),
      details: [
        for (final modifier in TicketModifier.listFrom(json['modifiers']))
          modifier.label,
        if (json['note'] case final String note when note.isNotEmpty)
          'Nota: $note',
      ].join(' · '),
      comboId: json['saleComboId'] as String?,
    );
  }

  final String id;
  final String name;
  final String unitName;
  final double quantity;
  final double unitPrice;
  final double subtotal;
  final double total;
  final double returnedQuantity;
  final String details;
  final String? comboId;

  double get remainingQuantity => quantity - returnedQuantity;
}

class SaleReturnLineModel {
  const SaleReturnLineModel({
    required this.saleItemId,
    required this.name,
    required this.quantity,
    required this.refundAmount,
    required this.restock,
  });

  factory SaleReturnLineModel.fromJson(Map<String, dynamic> json) {
    return SaleReturnLineModel(
      saleItemId: json['saleItemId'] as String,
      name: json['displayName'] as String? ?? '',
      quantity: _amount(json['quantity']),
      refundAmount: _amount(json['refundAmount']),
      restock: json['restock'] as bool? ?? false,
    );
  }

  final String saleItemId;
  final String name;
  final double quantity;
  final double refundAmount;
  final bool restock;
}

class SaleRefundModel {
  const SaleRefundModel({required this.method, required this.amount});

  factory SaleRefundModel.fromJson(Map<String, dynamic> json) {
    return SaleRefundModel(
      method: json['method'] as int,
      amount: _amount(json['amount']),
    );
  }

  final int method;
  final double amount;
}

class SaleReturnModel {
  const SaleReturnModel({
    required this.returnNumber,
    required this.createdAt,
    required this.createdBy,
    required this.reason,
    required this.total,
    required this.items,
    required this.refunds,
  });

  factory SaleReturnModel.fromJson(Map<String, dynamic> json) {
    return SaleReturnModel(
      returnNumber: json['returnNumber'] as String,
      createdAt: DateTime.parse(json['createdOnUtc'] as String),
      createdBy: json['createdByUserName'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      total: _amount(json['total']),
      items: _items(json['items'], SaleReturnLineModel.fromJson),
      refunds: _items(json['refunds'], SaleRefundModel.fromJson),
    );
  }

  final String returnNumber;
  final DateTime createdAt;
  final String createdBy;
  final String reason;
  final double total;
  final List<SaleReturnLineModel> items;
  final List<SaleRefundModel> refunds;
}

class SaleHistoryEntryModel {
  const SaleHistoryEntryModel({
    required this.type,
    required this.occurredAt,
    required this.userName,
    this.location,
    this.amount,
    this.method,
    this.reference,
  });

  factory SaleHistoryEntryModel.fromJson(Map<String, dynamic> json) {
    return SaleHistoryEntryModel(
      type: json['type'] as String,
      occurredAt: DateTime.parse(json['occurredOnUtc'] as String),
      userName: json['userName'] as String? ?? '',
      location: json['location'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      method: json['method'] as int?,
      reference: json['reference'] as String?,
    );
  }

  final String type;
  final DateTime occurredAt;
  final String userName;
  final String? location;
  final double? amount;
  final int? method;
  final String? reference;
}

class SaleDetailModel {
  const SaleDetailModel({
    required this.saleNumber,
    required this.status,
    required this.payments,
    required this.subtotal,
    required this.total,
    required this.createdAt,
    required this.items,
    this.modifiedAt,
    this.notes,
    this.customerName,
    this.ticket,
    this.cancelledBy,
    this.cancelledAt,
    this.cancellationReason,
    this.canCancel = false,
    this.cancelUnavailableReason,
    this.returns = const [],
    this.canReturn = false,
    this.returnUnavailableReason,
    this.refundable = const [],
    this.history = const [],
    this.commission,
    this.canAddReferrer = false,
    this.combos = const [],
  });

  factory SaleDetailModel.fromJson(Map<String, dynamic> json) {
    return SaleDetailModel(
      saleNumber: json['saleNumber'] as String,
      status: json['status'] as int,
      payments: _items(json['payments'], SalePaymentModel.fromJson),
      subtotal: _amount(json['subtotal']),
      total: _amount(json['totalAmount']),
      createdAt: DateTime.parse(json['createdOnUtc'] as String),
      modifiedAt: _date(json['modifiedOnUtc']),
      notes: json['notes'] as String?,
      customerName: json['customerName'] as String?,
      items: _items(json['items'], SaleLineModel.fromJson),
      ticket: SaleTicket.tryParse(json),
      cancelledBy: json['cancelledByUserName'] as String?,
      cancelledAt: _date(json['cancelledOnUtc']),
      cancellationReason: json['cancellationReason'] as String?,
      canCancel: json['canCancel'] as bool? ?? false,
      cancelUnavailableReason: json['cancelUnavailableReason'] as String?,
      returns: _items(json['returns'], SaleReturnModel.fromJson),
      canReturn: json['canReturn'] as bool? ?? false,
      returnUnavailableReason: json['returnUnavailableReason'] as String?,
      refundable: _items(json['refundableByMethod'], SaleRefundModel.fromJson),
      history: _items(json['history'], SaleHistoryEntryModel.fromJson),
      commission: SaleCommissionModel.tryParse(json['commission']),
      canAddReferrer: json['canAddReferrer'] as bool? ?? false,
      combos: SaleComboModel.listFrom(json),
    );
  }

  final String saleNumber;
  final int status;
  final List<SalePaymentModel> payments;
  final double subtotal;
  final double total;
  final DateTime createdAt;
  final DateTime? modifiedAt;
  final String? notes;
  final String? customerName;
  final List<SaleLineModel> items;
  final List<SaleComboModel> combos;
  final SaleTicket? ticket;
  final String? cancelledBy;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final bool canCancel;
  final String? cancelUnavailableReason;
  final List<SaleReturnModel> returns;
  final bool canReturn;
  final String? returnUnavailableReason;
  final List<SaleRefundModel> refundable;
  final List<SaleHistoryEntryModel> history;
  final SaleCommissionModel? commission;
  final bool canAddReferrer;
}
