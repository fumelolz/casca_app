import 'dart:convert';
import 'dart:typed_data';

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:casca_app/features/printers/presentation/pages/printer_settings_page.dart';
import 'package:casca_app/features/printers/presentation/providers/printer_scan_provider.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakePrinter implements DevicePrinter {
  final sent = <(String, String)>[];
  PrinterFailure? failure;

  @override
  bool get supported => true;

  @override
  PrinterTransport get transport => PrinterTransport.bluetooth;

  @override
  Stream<PrinterDevice> scan() {
    return Stream.value(const PrinterDevice(id: 'a1', name: 'RP425-1234'));
  }

  @override
  Future<void> send(String deviceId, Uint8List data) async {
    final failure = this.failure;
    if (failure != null) throw PrinterException(failure);
    sent.add((deviceId, utf8.decode(data)));
  }
}

class _MemoryStorage extends PreferencesStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(CascaButton, label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('busca, guarda la impresora e imprime la prueba', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final printer = _FakePrinter();
    final storage = _MemoryStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          devicePrinterProvider.overrideWithValue(printer),
          preferencesStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: const Scaffold(
            body: PrinterSettingsPage(initialTab: PrinterTab.labels),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(CascaButton, 'Buscar impresoras'));
    await tester.pump();
    await tester.pump();
    await _tap(tester, 'Usar');

    expect(find.text('Usar'), findsNothing);
    await _tap(tester, 'Imprimir prueba');

    expect(storage.values[PreferencesStorage.labelPrinterKey], contains('a1'));
    expect(printer.sent.single.$1, 'a1');
    expect(printer.sent.single.$2, contains('Etiqueta de prueba'));
    expect(find.text('Se envió la etiqueta a la impresora.'), findsOneWidget);

    printer.failure = PrinterFailure.bluetoothOff;
    await _tap(tester, 'Imprimir prueba');

    expect(find.text(PrinterFailure.bluetoothOff.message), findsOneWidget);
  });

  testWidgets('en teléfono la pestaña de tickets no desborda', (tester) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = _MemoryStorage()
      ..values[PreferencesStorage.ticketPrinterKey] =
          '{"deviceId":"a1","deviceName":"POS-80 Nueva con nombre largo"}';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          devicePrinterProvider.overrideWithValue(_FakePrinter()),
          preferencesStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: const Scaffold(
            body: PrinterSettingsPage(initialTab: PrinterTab.tickets),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('POS-80 Nueva con nombre largo'), findsOneWidget);
    expect(find.widgetWithText(CascaButton, 'Probar apertura'), findsOneWidget);
    expect(find.text('80 mm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('configura otra impresora para la comanda', (tester) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = _MemoryStorage()
      ..values[PreferencesStorage.ticketPrinterKey] =
          '{"deviceId":"t1","deviceName":"Tickets"}';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          devicePrinterProvider.overrideWithValue(_FakePrinter()),
          preferencesStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: const Scaffold(
            body: PrinterSettingsPage(initialTab: PrinterTab.tickets),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Otra impresora'), findsNothing);

    await tester.tap(find.text('Imprimir comanda'));
    await tester.pumpAndSettle();
    expect(find.text('Imprimir comanda de prueba'), findsOneWidget);

    await tester.tap(find.text('Otra impresora'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CascaButton, 'Buscar impresoras'));
    await tester.pump();
    await tester.pump();
    expect(find.text('RP425-1234'), findsOneWidget);
    await _tap(tester, 'Usar');

    final saved =
        jsonDecode(storage.values[PreferencesStorage.ticketPrinterKey]!) as Map;
    expect(saved['deviceId'], 't1');
    expect(saved['orderDeviceId'], 'a1');
    expect(saved['printOrder'], isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('elige una medida común o una personalizada', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = _MemoryStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          devicePrinterProvider.overrideWithValue(_FakePrinter()),
          preferencesStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: CascaTheme.light,
          home: const Scaffold(
            body: PrinterSettingsPage(initialTab: PrinterTab.labels),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('51 × 25 mm'), findsOneWidget);
    expect(find.text('Ancho'), findsNothing);

    await tester.tap(find.text('51 × 25 mm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('40 × 30 mm').last);
    await tester.pumpAndSettle();

    expect(storage.values[PreferencesStorage.labelPrinterKey], contains('40'));

    await tester.tap(find.text('40 × 30 mm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personalizado…').last);
    await tester.pumpAndSettle();

    expect(find.text('Medida personalizada'), findsOneWidget);

    await tester.enterText(find.byType(CascaInput).first, '200');
    await tester.tap(find.widgetWithText(CascaButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('25 a 108 mm'), findsOneWidget);

    await tester.enterText(find.byType(CascaInput).first, '60');
    await tester.tap(find.widgetWithText(CascaButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Medida personalizada'), findsNothing);
    expect(storage.values[PreferencesStorage.labelPrinterKey], contains('60'));
    expect(find.text('Personalizado (60 × 30 mm)'), findsOneWidget);
    expect(find.text('Editar medida'), findsOneWidget);
  });
}
