import 'dart:convert';
import 'dart:typed_data';

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_repository.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/escpos_encoder.dart';
import 'package:casca_app/core/printing/marketing_qr.dart';
import 'package:casca_app/core/printing/return_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/core/printing/ticket_print_button.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/core/printing/ticket_renderer.dart';
import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';

const _json = <String, dynamic>{
  'saleNumber': 'V-15',
  'createdOnUtc': '2026-11-26T18:00:00Z',
  'customerName': null,
  'subtotal': 100,
  'ivaTotal': 16,
  'iepsTotal': 0,
  'totalAmount': 116,
  'roundingAdjustment': 0,
  'payments': [
    {'method': 0, 'amount': 116, 'cashReceived': 200, 'changeGiven': 84},
  ],
  'items': [
    {'displayName': 'Arroz', 'quantity': 2, 'unitPrice': 58, 'total': 116},
  ],
};

class _FakePrinter implements DevicePrinter {
  final sent = <Uint8List>[];

  @override
  bool get supported => true;

  @override
  PrinterTransport get transport => PrinterTransport.usb;

  @override
  Stream<PrinterDevice> scan() => const Stream.empty();

  @override
  Future<void> send(String deviceId, Uint8List data) async => sent.add(data);
}

class _Storage extends PreferencesStorage {
  _Storage([this.preferences = '']);

  final String preferences;

  @override
  Future<String?> read(String key) async {
    return key == PreferencesStorage.ticketPrinterKey
        ? '{"deviceId":"POS-80C","paperWidthMm":58$preferences}'
        : null;
  }
}

void main() {
  test('marca el ticket de una venta cancelada', () {
    bool marked(Map<String, dynamic> json) =>
        buildSaleTicket(
          const TicketHeader(storeName: 'Centro'),
          SaleTicket.tryParse(json)!,
        ).whereType<TicketText>().any(
          (line) => line.text == '*** VENTA CANCELADA ***',
        );

    expect(marked({..._json, 'status': 1}), isTrue);
    expect(marked({..._json, 'status': 0}), isFalse);
  });

  test('arma el ticket con productos, totales y cambio', () {
    final blocks = buildSaleTicket(
      const TicketHeader(storeName: 'Centro', cashierName: 'Ana'),
      SaleTicket.tryParse(_json)!,
    );
    final rows = {
      for (final row in blocks.whereType<TicketRow>()) row.label: row.value,
    };
    final texts = blocks.whereType<TicketText>().map((block) => block.text);

    expect(rows['2 x \$58.00'], r'$116.00');
    expect(rows['IVA:'], r'$16.00');
    expect(rows.containsKey('IEPS:'), isFalse);
    expect(rows['Efectivo:'], r'$116.00');
    expect(rows['Cambio:'], r'$84.00');
    expect(texts, containsAll(['Centro', 'Arroz', 'Atendió: Ana']));
    expect(texts, isNot(contains('*** REIMPRESIÓN ***')));
  });

  test('una respuesta sin partidas no genera ticket', () {
    expect(SaleTicket.tryParse({..._json, 'items': const []}), isNull);
    expect(SaleTicket.tryParse(const {'saleNumber': 'V-1'}), isNull);
  });

  test('convierte la imagen a comandos ESC/POS raster', () {
    final pixels = Uint8List(16 * 2 * 4)..fillRange(0, 16 * 2 * 4, 255);
    pixels.fillRange(0, 3, 0);
    final writer = EscPosWriter()..image(pixels, width: 16);

    expect(writer.finish(), [
      0x1B,
      0x40,
      0x1C,
      0x2E,
      0x1B,
      0x74,
      0x02,
      0x1D,
      0x76,
      0x30,
      0x00,
      2,
      0,
      2,
      0,
      0x80,
      0,
      0,
      0,
      0x1B,
      0x64,
      0x04,
      0x1D,
      0x56,
      0x42,
      0x03,
    ]);
  });

  test('codifica acentos y eñes en la página PC850', () {
    expect(encodePc850('· BBQ'), [0xFA, ...' BBQ'.codeUnits]);
    expect(encodePc850('Atendió: Ñoño ¡€'), [
      ...'Atendi'.codeUnits,
      0xA2,
      ...': '.codeUnits,
      0xA5,
      0x6F,
      0xA4,
      0x6F,
      0x20,
      0xAD,
      0x3F,
    ]);
  });

  test('parte el texto en palabras al ancho del papel', () {
    expect(wrapTicketText('Arroz blanco super extra', 12), [
      'Arroz blanco',
      'super extra',
    ]);
    expect(wrapTicketText('ABCDEFGHIJ', 4), ['ABCD', 'EFGH', 'IJ']);
  });

  test('alinea el importe a la derecha de la fila', () {
    expect(ticketRowLines('TOTAL:', r'$116.00', 20), [r'TOTAL:       $116.00']);
    expect(ticketRowLines('Efectivo recibido:', r'$1,000.00', 20), [
      'Efectivo recibido:',
      r'           $1,000.00',
    ]);
  });

  testWidgets('imprime el ticket como texto con el ancho del papel', (
    tester,
  ) async {
    final blocks = buildSaleTicket(
      const TicketHeader(storeName: 'Centro'),
      SaleTicket.tryParse(_json)!,
    );

    final bytes = await tester.runAsync(
      () => encodeTicket(blocks, TicketPaper.mm58),
    );
    final printed = latin1.decode(bytes!, allowInvalid: true);

    expect(printed, contains('-' * 32));
    expect(printed, contains('Arroz'));
    expect(bytes.sublist(bytes.length - 4), [0x1D, 0x56, 0x42, 0x03]);
  });

  testWidgets('solo el total y el cambio salen a doble altura', (tester) async {
    final bytes = await tester.runAsync(
      () => encodeTicket(const [
        TicketText('Casca Administracion', style: TicketTextStyle.brand),
        TicketText(
          'Abarrotes y Novedades La Esperanza',
          style: TicketTextStyle.brand,
        ),
        TicketText('Centro', style: TicketTextStyle.bold),
        TicketRow('TOTAL:', r'$1', style: TicketTextStyle.bold),
      ], TicketPaper.mm80),
    );

    List<int> sizeBefore(String text) {
      final printed = latin1.decode(bytes!, allowInvalid: true);
      final start = printed.indexOf(text);
      return bytes.sublist(start - 3, start);
    }

    expect(sizeBefore('Casca Administracion'), [0x1D, 0x21, 0x11]);
    expect(sizeBefore('Abarrotes y Novedades'), [0x1D, 0x21, 0x01]);
    expect(sizeBefore('Centro'), [0x1D, 0x21, 0x00]);
    expect(sizeBefore('TOTAL:'), [0x1D, 0x21, 0x01]);
  });

  test('dibuja el QR de la página módulo por módulo', () {
    const moduleDots = 6;
    final size = marketingQrModules.length * moduleDots;
    final bytesPerRow = (size + 7) ~/ 8;

    final packed = qrBitmap(marketingQrModules, moduleDots);
    final printed = [
      for (var row = 0; row < marketingQrModules.length; row++)
        [
          for (var column = 0; column < marketingQrModules.length; column++)
            () {
              final x = column * moduleDots + moduleDots ~/ 2;
              final y = row * moduleDots + moduleDots ~/ 2;
              final byte = packed[y * bytesPerRow + (x >> 3)];
              return byte & (0x80 >> (x & 7)) != 0 ? '#' : '.';
            }(),
        ].join(),
    ];

    expect(printed, marketingQrModules);
  });

  testWidgets('al cobrar en efectivo abre el cajón antes del ticket', (
    tester,
  ) async {
    final printer = _FakePrinter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          devicePrinterProvider.overrideWithValue(printer),
          preferencesStorageProvider.overrideWithValue(
            _Storage(',"autoPrint":true,"openDrawer":true'),
          ),
          ticketEncoderProvider.overrideWithValue(
            (blocks, paper) async => Uint8List.fromList([7]),
          ),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: Scaffold(
            body: TicketPrintButton(
              sale: SaleTicket.tryParse(_json)!,
              justSold: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(printer.sent.single, [...escPosCashDrawerPulse, 7]);
  });

  testWidgets('sin impresión automática solo abre el cajón', (tester) async {
    final printer = _FakePrinter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          devicePrinterProvider.overrideWithValue(printer),
          preferencesStorageProvider.overrideWithValue(
            _Storage(',"openDrawer":true'),
          ),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: Scaffold(
            body: TicketPrintButton(
              sale: SaleTicket.tryParse(_json)!,
              justSold: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(printer.sent.single, escPosCashDrawerPulse);
  });

  testWidgets('al vender imprime solo, con su duplicado marcado', (
    tester,
  ) async {
    final printer = _FakePrinter();
    final printed = <List<TicketBlock>>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          devicePrinterProvider.overrideWithValue(printer),
          preferencesStorageProvider.overrideWithValue(
            _Storage(',"autoPrint":true,"duplicate":true'),
          ),
          ticketEncoderProvider.overrideWithValue((blocks, paper) async {
            printed.add(blocks);
            return Uint8List(1);
          }),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: Scaffold(
            body: TicketPrintButton(
              sale: SaleTicket.tryParse(_json)!,
              justSold: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    bool isDuplicate(List<TicketBlock> blocks) => blocks
        .whereType<TicketText>()
        .any((block) => block.text == '*** DUPLICADO ***');

    expect(printer.sent, hasLength(2));
    expect(printed.map(isDuplicate), [false, true]);
  });

  testWidgets('el botón imprime en la impresora guardada', (tester) async {
    final printer = _FakePrinter();
    List<TicketBlock>? printed;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          devicePrinterProvider.overrideWithValue(printer),
          preferencesStorageProvider.overrideWithValue(_Storage()),
          ticketEncoderProvider.overrideWithValue((blocks, paper) async {
            printed = blocks;
            return Uint8List.fromList([paper.widthMm]);
          }),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: Scaffold(
            body: TicketPrintButton(sale: SaleTicket.tryParse(_json)!),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CascaButton));
    await tester.pumpAndSettle();

    expect(printer.sent.single, [58]);
    expect(
      printed!.whereType<TicketText>().map((block) => block.text),
      isNot(contains('*** REIMPRESIÓN ***')),
    );
    expect(find.text('Se envió el ticket a la impresora.'), findsOneWidget);
  });

  test('la comisión solo sale en la copia de la tienda', () {
    final sale = SaleTicket.tryParse({
      ..._json,
      'commission': {
        'id': 'k1',
        'referrerId': 'r1',
        'referrerName': 'Juan Pérez',
        'ratePercent': 12.5,
        'amount': 14.5,
        'discounted': 0,
        'status': 1,
      },
    })!;
    List<String> lines({bool duplicate = false, DateTime? reprintedAt}) => [
      for (final block in buildSaleTicket(
        const TicketHeader(storeName: 'Centro'),
        sale,
        duplicate: duplicate,
        reprintedAt: reprintedAt,
      ))
        if (block is TicketText)
          block.text
        else if (block is TicketRow)
          '${block.label} ${block.value}',
    ];

    final store = lines(duplicate: true);
    expect(store, contains('*** COPIA TIENDA ***'));
    expect(store, isNot(contains('*** DUPLICADO ***')));
    expect(store, contains('Referidor: Juan Pérez'));
    expect(store, contains(r'Comisión (12.5 %): $14.50'));

    for (final customer in [lines(), lines(reprintedAt: DateTime(2026))]) {
      final text = customer.join('\n');
      expect(text, isNot(contains('Juan Pérez')));
      expect(text, isNot(contains('Comisión')));
      expect(text, isNot(contains('COPIA TIENDA')));
    }
  });

  test('el ticket de devolución muestra folios, reembolso, motivo y firma', () {
    final ticket = ReturnTicket(
      returnNumber: 'D0000000001',
      saleNumber: 'V-15',
      createdAt: DateTime(2026, 12, 22, 10),
      reason: 'Llegó roto',
      total: 58,
      createdBy: 'Ana',
      items: const [
        TicketItem(name: 'Arroz', quantity: 1, unitPrice: 58, total: 58),
      ],
      refunds: const [TicketPayment(method: 0, amount: 58)],
    );
    final blocks = buildReturnTicket(
      const TicketHeader(storeName: 'Centro'),
      ticket,
      duplicate: true,
    );
    final texts = blocks.whereType<TicketText>().map((block) => block.text);
    final rows = {
      for (final row in blocks.whereType<TicketRow>()) row.label: row.value,
    };

    expect(texts, containsAll(['*** DEVOLUCIÓN ***', '*** DUPLICADO ***']));
    expect(
      texts,
      containsAll(['Llegó roto', 'Firma del cliente', 'Atendió: Ana']),
    );
    expect(rows['Folio:'], 'D0000000001');
    expect(rows['Venta:'], 'V-15');
    expect(rows['TOTAL DEVUELTO:'], r'$58.00');
    expect(rows['Efectivo:'], r'$58.00');
  });
}
