import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/features/printers/presentation/providers/printer_scan_provider.dart';
import 'package:casca_app/features/printers/presentation/widgets/label_printer_tab.dart';
import 'package:casca_app/features/printers/presentation/widgets/ticket_printer_tab.dart';
import 'package:casca_app/shared/ui/casca_settings_page.dart';
import 'package:casca_app/shared/ui/casca_tabs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PrinterSettingsPage extends ConsumerStatefulWidget {
  const PrinterSettingsPage({super.key, this.initialTab = PrinterTab.tickets});

  final PrinterTab initialTab;

  @override
  ConsumerState<PrinterSettingsPage> createState() =>
      _PrinterSettingsPageState();
}

class _PrinterSettingsPageState extends ConsumerState<PrinterSettingsPage> {
  late PrinterTab _tab = widget.initialTab;

  void _selectTab(PrinterTab tab) {
    ref.invalidate(printerScanProvider);
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final printer = ref.watch(devicePrinterProvider);

    return CascaSettingsPage(
      title: 'Impresoras',
      subtitle: 'Administra tus impresoras y dispositivos de impresión.',
      tabs: printer.supported
          ? CascaTabs<PrinterTab>(
              tabs: const [
                CascaTab(value: PrinterTab.tickets, label: 'Tickets'),
                CascaTab(value: PrinterTab.labels, label: 'Etiquetas'),
              ],
              value: _tab,
              onChanged: _selectTab,
            )
          : null,
      children: [
        if (!printer.supported)
          Text(PrinterFailure.unsupported.message)
        else
          switch (_tab) {
            PrinterTab.tickets => const TicketPrinterTab(),
            PrinterTab.labels => const LabelPrinterTab(),
          },
      ],
    );
  }
}
