import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';

class ReturnTicket {
  const ReturnTicket({
    required this.returnNumber,
    required this.saleNumber,
    required this.createdAt,
    required this.items,
    required this.refunds,
    required this.total,
    required this.reason,
    this.customerName,
    this.createdBy,
  });

  final String returnNumber;
  final String saleNumber;
  final DateTime createdAt;
  final List<TicketItem> items;
  final List<TicketPayment> refunds;
  final double total;
  final String reason;
  final String? customerName;
  final String? createdBy;
}

List<TicketBlock> buildReturnTicket(
  TicketHeader header,
  ReturnTicket ticket, {
  DateTime? reprintedAt,
  bool duplicate = false,
}) {
  TicketText centered(
    String text, [
    TicketTextStyle style = TicketTextStyle.small,
  ]) => TicketText(text, style: style, centered: true);

  final tenant = _filled(header.tenantName);
  final customer = _filled(ticket.customerName);
  final attendedBy = _filled(ticket.createdBy);

  return [
    const TicketLogo(),
    if (tenant != null) centered(tenant, TicketTextStyle.brand),
    centered(header.storeName, TicketTextStyle.bold),
    const TicketSeparator(),
    centered('*** DEVOLUCIÓN ***', TicketTextStyle.bold),
    if (duplicate) centered('*** DUPLICADO ***', TicketTextStyle.bold),
    if (reprintedAt != null)
      centered('*** REIMPRESIÓN ***', TicketTextStyle.bold),
    TicketRow('Folio:', ticket.returnNumber),
    TicketRow('Venta:', ticket.saleNumber),
    TicketRow('Fecha:', formatDateTime(ticket.createdAt)),
    if (reprintedAt != null)
      TicketRow('Reimpreso:', formatDateTime(reprintedAt)),
    if (customer != null) TicketRow('Cliente:', customer),
    const TicketSeparator(),
    for (final item in ticket.items) ...[
      TicketText(item.name),
      TicketRow(
        '${formatQuantity(item.quantity)} x ${formatMoney(item.unitPrice)}',
        formatMoney(item.total),
      ),
    ],
    const TicketSeparator(),
    TicketRow(
      'TOTAL DEVUELTO:',
      formatMoney(ticket.total),
      style: TicketTextStyle.bold,
    ),
    const TicketSeparator(),
    const TicketText('Reembolso', style: TicketTextStyle.bold),
    for (final refund in ticket.refunds)
      TicketRow(
        '${salePaymentMethodLabel(refund.method)}:',
        formatMoney(refund.amount),
      ),
    const TicketSeparator(),
    const TicketText('Motivo', style: TicketTextStyle.bold),
    TicketText(ticket.reason, style: TicketTextStyle.small),
    const TicketSeparator(),
    centered(' '),
    centered('______________________________'),
    centered('Firma del cliente'),
    if (attendedBy != null) centered('Atendió: $attendedBy'),
  ];
}

String? _filled(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}
