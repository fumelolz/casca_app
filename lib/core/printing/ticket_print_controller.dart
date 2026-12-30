import 'dart:typed_data';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/escpos_encoder.dart';
import 'package:casca_app/core/printing/order_ticket.dart';
import 'package:casca_app/core/printing/print_queue.dart';
import 'package:casca_app/core/printing/return_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/core/printing/ticket_renderer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool opensCashDrawer(TicketPrinterSettings settings, SaleTicket sale) {
  return settings.openDrawer &&
      sale.payments.any((payment) => payment.method == PaymentMethod.cash.code);
}

String orderPrintId(String saleNumber) => 'comanda-$saleNumber';

class TicketPrintController extends Notifier<AsyncValue<bool>> {
  TicketPrintController(this.ticketId);

  final String ticketId;

  @override
  AsyncValue<bool> build() => const AsyncData(false);

  Future<void> printSale(
    SaleTicket sale, {
    bool reprint = false,
    bool openDrawer = false,
  }) {
    final header = _header(reprint: reprint);
    final reprintedAt = reprint ? DateTime.now() : null;
    final withDuplicate =
        !reprint && ref.read(ticketPrinterSettingsProvider).duplicate;

    return _print([
      buildSaleTicket(header, sale, reprintedAt: reprintedAt),
      if (withDuplicate) buildSaleTicket(header, sale, duplicate: true),
    ], openDrawer: openDrawer);
  }

  Future<void> printOrder(SaleTicket sale, {bool reprint = false}) {
    final settings = ref.read(ticketPrinterSettingsProvider);
    if (settings.orderDevice == null) return Future.value();
    return _print(
      [buildOrderTicket(sale, reprint: reprint)],
      device: settings.orderDevice,
      paper: settings.orderPaper,
    );
  }

  Future<void> printOrderTest() {
    return printOrder(
      SaleTicket(
        saleNumber: 'PRUEBA',
        createdAt: DateTime.now(),
        items: const [
          TicketItem(
            name: 'Hamburguesa',
            quantity: 2,
            unitPrice: 0,
            total: 0,
            modifiers: [
              TicketModifier(name: 'Término medio'),
              TicketModifier(name: 'Queso extra'),
            ],
            note: 'Sin cebolla',
          ),
        ],
        payments: const [],
        subtotal: 0,
        total: 0,
      ),
    );
  }

  Future<void> printReturn(
    ReturnTicket ticket, {
    bool reprint = false,
    bool openDrawer = false,
  }) {
    final header = _header(reprint: true);
    final reprintedAt = reprint ? DateTime.now() : null;
    final withDuplicate =
        !reprint && ref.read(ticketPrinterSettingsProvider).duplicate;

    return _print([
      buildReturnTicket(header, ticket, reprintedAt: reprintedAt),
      if (withDuplicate) buildReturnTicket(header, ticket, duplicate: true),
    ], openDrawer: openDrawer);
  }

  TicketHeader _header({required bool reprint}) {
    final session = ref.read(authControllerProvider).session;
    return TicketHeader(
      storeName: session?.activeStore.name ?? '',
      tenantName: session?.tenantName ?? session?.activeStore.tenantName,
      cashierName: reprint ? null : session?.account.name,
    );
  }

  Future<void> openCashDrawer({List<Duration> retryDelays = const []}) {
    return _print(const [], openDrawer: true, retryDelays: retryDelays);
  }

  Future<void> printTest() {
    return _print([
      buildSaleTicket(
        const TicketHeader(storeName: 'Ticket de prueba'),
        SaleTicket(
          saleNumber: 'PRUEBA',
          createdAt: DateTime.now(),
          items: const [
            TicketItem(
              name: 'Producto de ejemplo',
              quantity: 2,
              unitPrice: 12.5,
              total: 25,
            ),
          ],
          payments: const [
            TicketPayment(
              method: 0,
              amount: 25,
              cashReceived: 50,
              changeGiven: 25,
            ),
          ],
          subtotal: 25,
          total: 25,
        ),
      ),
    ]);
  }

  Future<void> _print(
    List<List<TicketBlock>> tickets, {
    bool openDrawer = false,
    List<Duration> retryDelays = const [],
    PrinterDevice? device,
    TicketPaper? paper,
  }) async {
    final settings = ref.read(ticketPrinterSettingsProvider);
    final target = device ?? settings.device;
    if (state.isLoading || target == null) return;

    final printer = ref.read(devicePrinterProvider);
    final encode = ref.read(ticketEncoderProvider);
    final queue = ref.read(printQueueProvider);
    final link = ref.keepAlive();
    state = const AsyncLoading();
    Future<void> send() => queue.add(() async {
      final jobs = [
        for (final blocks in tickets)
          await encode(blocks, paper ?? settings.paper),
      ];
      if (openDrawer && jobs.isEmpty) {
        jobs.add(Uint8List.fromList(escPosCashDrawerPulse));
      } else if (openDrawer) {
        jobs.first = Uint8List.fromList([
          ...escPosCashDrawerPulse,
          ...jobs.first,
        ]);
      }
      for (final job in jobs) {
        await printer.send(target.id, job);
      }
    });
    final result = await AsyncValue.guard(() async {
      for (final delay in retryDelays) {
        try {
          await send();
          return true;
        } catch (_) {
          await Future<void>.delayed(delay);
        }
      }
      await send();
      return true;
    });
    if (ref.mounted) state = result;
    link.close();
  }
}

final ticketPrintControllerProvider = NotifierProvider.autoDispose
    .family<TicketPrintController, AsyncValue<bool>, String>(
      TicketPrintController.new,
    );
