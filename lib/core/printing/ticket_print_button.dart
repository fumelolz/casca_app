import 'dart:async';

import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/return_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/ticket_print_controller.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TicketPrintButton extends ConsumerStatefulWidget {
  const TicketPrintButton({
    super.key,
    required this.sale,
    this.justSold = false,
  });

  final SaleTicket sale;
  final bool justSold;

  @override
  ConsumerState<TicketPrintButton> createState() => _TicketPrintButtonState();
}

class _TicketPrintButtonState extends ConsumerState<TicketPrintButton> {
  bool _saleHandled = false;

  String get _drawerId => 'cajon-${widget.sale.saleNumber}';
  String get _orderId => orderPrintId(widget.sale.saleNumber);

  void _print({bool openDrawer = false}) {
    unawaited(
      ref
          .read(ticketPrintControllerProvider(widget.sale.saleNumber).notifier)
          .printSale(widget.sale, openDrawer: openDrawer),
    );
  }

  void _printOrder() {
    unawaited(
      ref
          .read(ticketPrintControllerProvider(_orderId).notifier)
          .printOrder(widget.sale),
    );
  }

  void _completeSale(TicketPrinterSettings settings) {
    _saleHandled = true;
    final openDrawer = opensCashDrawer(settings, widget.sale);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (settings.device != null && settings.autoPrint) {
        _print(openDrawer: openDrawer);
      } else if (settings.device != null && openDrawer) {
        unawaited(
          ref
              .read(ticketPrintControllerProvider(_drawerId).notifier)
              .openCashDrawer(),
        );
      }
      if (settings.printOrder) _printOrder();
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(ticketPrinterSettingsProvider);
    final configured = settings.device != null;
    final printing = ref.watch(
      ticketPrintControllerProvider(widget.sale.saleNumber),
    );
    final drawer = ref.watch(ticketPrintControllerProvider(_drawerId));
    final printsOrder = widget.justSold && settings.printOrder;
    if (widget.justSold &&
        (configured || settings.printOrder) &&
        !_saleHandled) {
      _completeSale(settings);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CascaButton(
          label: 'Imprimir ticket',
          variant: CascaButtonVariant.secondary,
          fullWidth: true,
          loading: printing.isLoading,
          onPressed: configured ? () => _print() : null,
        ),
        TicketPrintStatus(ticketId: widget.sale.saleNumber),
        if (drawer.error case final error?)
          _StatusMessage(
            'No se pudo abrir el cajón. ${printerErrorMessage(error)}',
            context.casca.danger,
          ),
        if (printsOrder)
          OrderPrintStatus(
            saleNumber: widget.sale.saleNumber,
            failureTitle: 'La venta se cobró, pero la comanda no se imprimió.',
            onRetry: _printOrder,
          ),
      ],
    );
  }
}

class OrderPrintStatus extends ConsumerWidget {
  const OrderPrintStatus({
    super.key,
    required this.saleNumber,
    required this.onRetry,
    this.failureTitle = 'La comanda no se imprimió.',
  });

  final String saleNumber;
  final VoidCallback onRetry;
  final String failureTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final configured =
        ref.watch(ticketPrinterSettingsProvider).orderDevice != null;
    final printing = ref.watch(
      ticketPrintControllerProvider(orderPrintId(saleNumber)),
    );
    final failure = !configured
        ? 'Elige la impresora de la comanda.'
        : switch (printing.error) {
            final error? => printerErrorMessage(error),
            _ => null,
          };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failure != null) ...[
          _StatusMessage('$failureTitle $failure', colors.danger),
          if (configured)
            CascaButton(
              label: 'Reintentar',
              variant: CascaButtonVariant.text,
              loading: printing.isLoading,
              onPressed: onRetry,
            ),
        ] else if (!printing.isLoading && printing.value == true)
          _StatusMessage('Se envió la comanda a la impresora.', colors.success),
      ],
    );
  }
}

class ReturnTicketPrintButton extends ConsumerStatefulWidget {
  const ReturnTicketPrintButton({
    super.key,
    required this.ticket,
    this.justReturned = false,
  });

  final ReturnTicket ticket;
  final bool justReturned;

  @override
  ConsumerState<ReturnTicketPrintButton> createState() =>
      _ReturnTicketPrintButtonState();
}

class _ReturnTicketPrintButtonState
    extends ConsumerState<ReturnTicketPrintButton> {
  bool _handled = false;

  String get _id => widget.ticket.returnNumber;

  void _print({bool openDrawer = false}) {
    unawaited(
      ref
          .read(ticketPrintControllerProvider(_id).notifier)
          .printReturn(widget.ticket, openDrawer: openDrawer),
    );
  }

  void _complete(TicketPrinterSettings settings) {
    _handled = true;
    final openDrawer =
        settings.openDrawer &&
        widget.ticket.refunds.any(
          (refund) => refund.method == PaymentMethod.cash.code,
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (settings.autoPrint) return _print(openDrawer: openDrawer);
      if (!openDrawer) return;
      unawaited(
        ref
            .read(ticketPrintControllerProvider('cajon-$_id').notifier)
            .openCashDrawer(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(ticketPrinterSettingsProvider);
    final configured = settings.device != null;
    final printing = ref.watch(ticketPrintControllerProvider(_id));
    if (widget.justReturned && configured && !_handled) _complete(settings);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CascaButton(
          label: 'Imprimir ticket',
          variant: CascaButtonVariant.secondary,
          fullWidth: true,
          loading: printing.isLoading,
          onPressed: configured ? () => _print() : null,
        ),
        TicketPrintStatus(ticketId: _id),
      ],
    );
  }
}

class TicketPrintStatus extends ConsumerWidget {
  const TicketPrintStatus({super.key, required this.ticketId});

  final String ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final configured = ref.watch(ticketPrinterSettingsProvider).device != null;
    final printing = ref.watch(ticketPrintControllerProvider(ticketId));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!configured)
          _StatusMessage(
            'Configura la impresora de tickets en Impresoras.',
            colors.textSecondary,
          ),
        if (printing.error case final error?)
          _StatusMessage(printerErrorMessage(error), colors.danger),
        if (!printing.isLoading && printing.value == true)
          _StatusMessage('Se envió el ticket a la impresora.', colors.success),
      ],
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: CascaSpacing.space2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
      ),
    );
  }
}
