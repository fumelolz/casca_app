import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/sales/sale_combo.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

double _amount(Object? value) => (value as num?)?.toDouble() ?? 0;

class TicketModifier {
  const TicketModifier({required this.name, this.price = 0, this.quantity = 1});

  static List<TicketModifier> listFrom(Object? value) => [
    for (final modifier in value as List? ?? const [])
      if (modifier case {'name': final String name})
        TicketModifier(
          name: name,
          price: _amount(modifier['price']),
          quantity: (modifier['quantity'] as num?)?.toInt() ?? 1,
        ),
  ];

  final String name;
  final double price;
  final int quantity;

  String get label => formatCounted(quantity, name);

  double get total => price * quantity;
}

class TicketItem {
  const TicketItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.total,
    this.modifiers = const [],
    this.note,
  });

  factory TicketItem.fromJson(Map<String, dynamic> json) {
    return TicketItem(
      name: json['displayName'] as String? ?? '',
      quantity: _amount(json['quantity']),
      unitPrice: _amount(json['unitPrice']),
      total: _amount(json['total']),
      modifiers: TicketModifier.listFrom(json['modifiers']),
      note: json['note'] as String?,
    );
  }

  final String name;
  final double quantity;
  final double unitPrice;
  final double total;
  final List<TicketModifier> modifiers;
  final String? note;
}

class TicketPayment {
  const TicketPayment({
    required this.method,
    required this.amount,
    this.cashReceived,
    this.changeGiven,
  });

  final int method;
  final double amount;
  final double? cashReceived;
  final double? changeGiven;
}

class SaleTicket {
  const SaleTicket({
    required this.saleNumber,
    required this.createdAt,
    required this.items,
    required this.payments,
    required this.subtotal,
    required this.total,
    this.ivaTotal = 0,
    this.iepsTotal = 0,
    this.roundingAdjustment = 0,
    this.customerName,
    this.notes,
    this.cancelled = false,
    this.provisional = false,
    this.commission,
    List<TicketItem>? orderItems,
  }) : orderItems = orderItems ?? items;

  static SaleTicket? tryParse(Map<String, dynamic> json) {
    final createdAt = DateTime.tryParse(json['createdOnUtc'] as String? ?? '');
    final items = json['items'] as List<Object?>?;
    if (createdAt == null || items == null || items.isEmpty) return null;
    final payments = json['payments'] as List<Object?>? ?? const [];

    final combos = SaleComboModel.listFrom(json);
    final sold = items.cast<Map<String, dynamic>>();

    return SaleTicket(
      saleNumber: '${json['saleNumber']}',
      createdAt: createdAt,
      items: [
        for (final item in sold)
          if (item['saleComboId'] == null) TicketItem.fromJson(item),
        for (final combo in combos) combo.ticketItem,
      ],
      orderItems: [for (final item in sold) TicketItem.fromJson(item)],
      payments: [
        for (final payment in payments.cast<Map<String, dynamic>>())
          TicketPayment(
            method: payment['method'] as int,
            amount: _amount(payment['amount']),
            cashReceived: (payment['cashReceived'] as num?)?.toDouble(),
            changeGiven: (payment['changeGiven'] as num?)?.toDouble(),
          ),
      ],
      subtotal: _amount(json['subtotal']),
      ivaTotal: _amount(json['ivaTotal']),
      iepsTotal: _amount(json['iepsTotal']),
      roundingAdjustment: _amount(json['roundingAdjustment']),
      total: _amount(json['totalAmount']),
      customerName: json['customerName'] as String?,
      notes: json['notes'] as String?,
      cancelled: json['status'] == 1,
      commission: SaleCommissionModel.tryParse(json['commission']),
    );
  }

  final String saleNumber;
  final DateTime createdAt;
  final List<TicketItem> items;
  final List<TicketItem> orderItems;
  final List<TicketPayment> payments;
  final double subtotal;
  final double ivaTotal;
  final double iepsTotal;
  final double roundingAdjustment;
  final double total;
  final String? customerName;
  final String? notes;
  final bool cancelled;
  final bool provisional;
  final SaleCommissionModel? commission;
}
