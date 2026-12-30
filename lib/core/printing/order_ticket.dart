import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

List<TicketBlock> buildOrderTicket(SaleTicket sale, {bool reprint = false}) {
  return [
    const TicketText('COMANDA', style: TicketTextStyle.brand, centered: true),
    if (reprint)
      const TicketText(
        '*** REIMPRESIÓN ***',
        style: TicketTextStyle.bold,
        centered: true,
      ),
    TicketText(sale.saleNumber, style: TicketTextStyle.bold, centered: true),
    TicketText(formatDateTime(sale.createdAt), centered: true),
    const TicketSeparator(),
    for (final item in sale.orderItems) ...[
      TicketText(
        '${formatQuantity(item.quantity)} x ${item.name}',
        style: TicketTextStyle.bold,
      ),
      for (final modifier in item.modifiers) TicketText('- ${modifier.label}'),
      if (item.note case final note?)
        TicketText('Nota: $note', style: TicketTextStyle.bold),
      const TicketSeparator(),
    ],
  ];
}
