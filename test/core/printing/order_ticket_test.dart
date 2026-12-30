import 'dart:convert';
import 'dart:typed_data';

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/order_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/core/printing/ticket_print_button.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/core/printing/ticket_renderer.dart';
import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';

class _Printer implements DevicePrinter {
  final sent = <(String, String)>[];
  String? failing;

  @override
  bool get supported => true;

  @override
  PrinterTransport get transport => PrinterTransport.usb;

  @override
  Stream<PrinterDevice> scan() => const Stream.empty();

  @override
  Future<void> send(String deviceId, Uint8List data) async {
    if (deviceId == failing) {
      throw const PrinterException(PrinterFailure.bluetoothOff);
    }
    sent.add((deviceId, utf8.decode(data)));
  }
}

class _Storage extends PreferencesStorage {
  _Storage(this.preferences);

  final String preferences;

  @override
  Future<String?> read(String key) async => preferences;

  @override
  Future<void> write(String key, String value) async {}
}

String _texts(List<TicketBlock> blocks) => [
  for (final block in blocks)
    switch (block) {
      TicketText(:final text) => text,
      TicketRow(:final label, :final value) => '$label $value',
      _ => '',
    },
].join('\n');

final _sale = SaleTicket(
  saleNumber: 'V-15',
  createdAt: DateTime(2026, 12, 29, 14),
  items: const [
    TicketItem(
      name: 'Hamburguesa',
      quantity: 2,
      unitPrice: 95,
      total: 190,
      modifiers: [
        TicketModifier(name: 'Medio'),
        TicketModifier(name: 'Queso', price: 15, quantity: 2),
      ],
      note: 'Sin cebolla',
    ),
  ],
  payments: const [],
  subtotal: 190,
  total: 190,
);

Future<_Printer> _open(
  WidgetTester tester,
  TicketPrinterSettings settings, {
  String? failing,
}) async {
  final printer = _Printer()..failing = failing;
  final container = ProviderContainer(
    overrides: [
      devicePrinterProvider.overrideWithValue(printer),
      preferencesStorageProvider.overrideWithValue(_Storage(settings.encode())),
      ticketEncoderProvider.overrideWithValue(
        (blocks, paper) async => Uint8List.fromList(
          utf8.encode('${paper.widthMm}\n${_texts(blocks)}'),
        ),
      ),
      authRepositoryProvider.overrideWithValue(
        FakeAuthRepository(hasSession: true, session: fullAccessSession()),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(ticketPrinterSettingsProvider);
  await tester.pump();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CascaTheme.light,
        home: Scaffold(body: TicketPrintButton(sale: _sale, justSold: true)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return printer;
}

void main() {
  const tickets = PrinterDevice(id: 'tickets', name: 'Tickets');
  const kitchen = PrinterDevice(id: 'cocina', name: 'Cocina');

  test('la comanda lleva opciones y nota, sin precios', () {
    final text = _texts(buildOrderTicket(_sale));
    expect(
      text,
      contains('2 x Hamburguesa\n- Medio\n- 2 x Queso\nNota: Sin cebolla'),
    );
    expect(text, contains('V-15'));
    expect(text, isNot(contains(r'$')));
    expect(
      _texts(buildOrderTicket(_sale, reprint: true)),
      contains('REIMPRESIÓN'),
    );
  });

  test('el ticket muestra el precio solo de lo que cuesta', () {
    final text = _texts(
      buildSaleTicket(const TicketHeader(storeName: 'Centro'), _sale),
    );
    expect(text, contains('- Medio\n- 2 x Queso +\$30.00\nNota: Sin cebolla'));
  });

  test('guarda la impresora de la comanda', () {
    const settings = TicketPrinterSettings(
      device: tickets,
      printOrder: true,
      orderUsesOwnPrinter: true,
      ownOrderDevice: kitchen,
      ownOrderPaper: TicketPaper.mm58,
    );
    final restored = TicketPrinterSettings.decode(settings.encode());
    expect(restored.orderDevice?.id, 'cocina');
    expect(restored.orderPaper, TicketPaper.mm58);
    expect(
      restored.copyWith(orderUsesOwnPrinter: false).orderDevice?.id,
      'tickets',
    );
    expect(TicketPrinterSettings.decode('{}').printOrder, isFalse);
  });

  testWidgets('sale primero el ticket y luego la comanda en su impresora', (
    tester,
  ) async {
    final printer = await _open(
      tester,
      const TicketPrinterSettings(
        device: tickets,
        autoPrint: true,
        duplicate: true,
        printOrder: true,
        orderUsesOwnPrinter: true,
        ownOrderDevice: kitchen,
        ownOrderPaper: TicketPaper.mm58,
      ),
    );
    expect(
      [for (final job in printer.sent) job.$1],
      ['tickets', 'tickets', 'cocina'],
    );
    expect(printer.sent.last.$2, startsWith('58\nCOMANDA'));
  });

  testWidgets('la comanda sale aunque el ticket automático esté apagado', (
    tester,
  ) async {
    final printer = await _open(
      tester,
      const TicketPrinterSettings(device: tickets, printOrder: true),
    );
    expect(printer.sent.single.$2, contains('COMANDA'));
  });

  testWidgets('si la comanda falla lo avisa y se puede reintentar', (
    tester,
  ) async {
    final printer = await _open(
      tester,
      const TicketPrinterSettings(
        device: tickets,
        autoPrint: true,
        printOrder: true,
        orderUsesOwnPrinter: true,
        ownOrderDevice: kitchen,
      ),
      failing: 'cocina',
    );
    expect(printer.sent.single.$1, 'tickets');
    expect(
      find.textContaining('La venta se cobró, pero la comanda no se imprimió.'),
      findsOneWidget,
    );

    printer.failing = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(printer.sent.last.$1, 'cocina');
    expect(find.text('Se envió la comanda a la impresora.'), findsOneWidget);
  });

  testWidgets('sin impresora de comanda pide elegirla', (tester) async {
    final printer = await _open(
      tester,
      const TicketPrinterSettings(
        device: tickets,
        printOrder: true,
        orderUsesOwnPrinter: true,
      ),
    );
    expect(printer.sent, isEmpty);
    expect(
      find.textContaining('Elige la impresora de la comanda.'),
      findsOneWidget,
    );
  });
}
