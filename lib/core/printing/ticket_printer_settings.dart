import 'dart:async';
import 'dart:convert';

import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/storage/preferences_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TicketPaper {
  mm58(58, 384, 32),
  mm80(80, 576, 48);

  const TicketPaper(this.widthMm, this.dots, this.columns);

  final int widthMm;
  final int dots;
  final int columns;
}

class TicketPrinterSettings {
  const TicketPrinterSettings({
    this.device,
    this.paper = TicketPaper.mm80,
    this.autoPrint = false,
    this.duplicate = false,
    this.openDrawer = false,
    this.printOrder = false,
    this.orderUsesOwnPrinter = false,
    this.ownOrderDevice,
    this.ownOrderPaper = TicketPaper.mm80,
  });

  factory TicketPrinterSettings.decode(String? raw) {
    if (raw == null) return const TicketPrinterSettings();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;

      return TicketPrinterSettings(
        device: _device(json['deviceId'], json['deviceName']),
        paper: _paper(json['paperWidthMm']),
        autoPrint: json['autoPrint'] == true,
        duplicate: json['duplicate'] == true,
        openDrawer: json['openDrawer'] == true,
        printOrder: json['printOrder'] == true,
        orderUsesOwnPrinter: json['orderUsesOwnPrinter'] == true,
        ownOrderDevice: _device(json['orderDeviceId'], json['orderDeviceName']),
        ownOrderPaper: _paper(json['orderPaperWidthMm']),
      );
    } catch (_) {
      return const TicketPrinterSettings();
    }
  }

  static PrinterDevice? _device(Object? id, Object? name) =>
      id is String ? PrinterDevice(id: id, name: name as String? ?? id) : null;

  static TicketPaper _paper(Object? widthMm) => TicketPaper.values.firstWhere(
    (paper) => paper.widthMm == widthMm,
    orElse: () => TicketPaper.mm80,
  );

  final PrinterDevice? device;
  final TicketPaper paper;
  final bool autoPrint;
  final bool duplicate;
  final bool openDrawer;
  final bool printOrder;
  final bool orderUsesOwnPrinter;
  final PrinterDevice? ownOrderDevice;
  final TicketPaper ownOrderPaper;

  PrinterDevice? get orderDevice =>
      orderUsesOwnPrinter ? ownOrderDevice : device;

  TicketPaper get orderPaper => orderUsesOwnPrinter ? ownOrderPaper : paper;

  TicketPrinterSettings copyWith({
    TicketPaper? paper,
    bool? autoPrint,
    bool? duplicate,
    bool? openDrawer,
    bool? printOrder,
    bool? orderUsesOwnPrinter,
    TicketPaper? ownOrderPaper,
  }) {
    return _with(
      device: device,
      ownOrderDevice: ownOrderDevice,
      paper: paper,
      autoPrint: autoPrint,
      duplicate: duplicate,
      openDrawer: openDrawer,
      printOrder: printOrder,
      orderUsesOwnPrinter: orderUsesOwnPrinter,
      ownOrderPaper: ownOrderPaper,
    );
  }

  TicketPrinterSettings withDevice(PrinterDevice? device) =>
      _with(device: device, ownOrderDevice: ownOrderDevice);

  TicketPrinterSettings withOrderDevice(PrinterDevice? device) =>
      _with(device: this.device, ownOrderDevice: device);

  TicketPrinterSettings _with({
    required PrinterDevice? device,
    required PrinterDevice? ownOrderDevice,
    TicketPaper? paper,
    bool? autoPrint,
    bool? duplicate,
    bool? openDrawer,
    bool? printOrder,
    bool? orderUsesOwnPrinter,
    TicketPaper? ownOrderPaper,
  }) {
    return TicketPrinterSettings(
      device: device,
      paper: paper ?? this.paper,
      autoPrint: autoPrint ?? this.autoPrint,
      duplicate: duplicate ?? this.duplicate,
      openDrawer: openDrawer ?? this.openDrawer,
      printOrder: printOrder ?? this.printOrder,
      orderUsesOwnPrinter: orderUsesOwnPrinter ?? this.orderUsesOwnPrinter,
      ownOrderDevice: ownOrderDevice,
      ownOrderPaper: ownOrderPaper ?? this.ownOrderPaper,
    );
  }

  String encode() {
    return jsonEncode({
      'deviceId': device?.id,
      'deviceName': device?.name,
      'paperWidthMm': paper.widthMm,
      'autoPrint': autoPrint,
      'duplicate': duplicate,
      'openDrawer': openDrawer,
      'printOrder': printOrder,
      'orderUsesOwnPrinter': orderUsesOwnPrinter,
      'orderDeviceId': ownOrderDevice?.id,
      'orderDeviceName': ownOrderDevice?.name,
      'orderPaperWidthMm': ownOrderPaper.widthMm,
    });
  }
}

class TicketPrinterSettingsController extends Notifier<TicketPrinterSettings> {
  bool _changed = false;

  @override
  TicketPrinterSettings build() {
    _restore();
    return const TicketPrinterSettings();
  }

  void selectDevice(PrinterDevice? device) {
    _save(state.withDevice(device));
  }

  void selectPaper(TicketPaper paper) {
    _save(state.copyWith(paper: paper));
  }

  void setAutoPrint(bool autoPrint) {
    _save(state.copyWith(autoPrint: autoPrint));
  }

  void setDuplicate(bool duplicate) {
    _save(state.copyWith(duplicate: duplicate));
  }

  void setOpenDrawer(bool openDrawer) {
    _save(state.copyWith(openDrawer: openDrawer));
  }

  void setPrintOrder(bool printOrder) {
    _save(state.copyWith(printOrder: printOrder));
  }

  void setOrderUsesOwnPrinter(bool ownPrinter) {
    _save(state.copyWith(orderUsesOwnPrinter: ownPrinter));
  }

  void selectOrderDevice(PrinterDevice? device) {
    _save(state.withOrderDevice(device));
  }

  void selectOrderPaper(TicketPaper paper) {
    _save(state.copyWith(ownOrderPaper: paper));
  }

  void _save(TicketPrinterSettings settings) {
    _changed = true;
    state = settings;
    unawaited(
      ref
          .read(preferencesStorageProvider)
          .write(PreferencesStorage.ticketPrinterKey, settings.encode()),
    );
  }

  Future<void> _restore() async {
    final stored = await ref
        .read(preferencesStorageProvider)
        .read(PreferencesStorage.ticketPrinterKey);
    if (!ref.mounted || _changed) return;
    state = TicketPrinterSettings.decode(stored);
  }
}

final ticketPrinterSettingsProvider =
    NotifierProvider<TicketPrinterSettingsController, TicketPrinterSettings>(
      TicketPrinterSettingsController.new,
    );
