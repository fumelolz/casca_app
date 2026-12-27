import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/ticket_print_controller.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/features/printers/presentation/widgets/printer_section.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_segmented_control.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const String _testTicketId = 'prueba';
const String _drawerTestId = 'prueba-cajon';
const double _paperControlWidth = 168;

class TicketPrinterTab extends ConsumerWidget {
  const TicketPrinterTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(ticketPrinterSettingsProvider);
    final controller = ref.read(ticketPrinterSettingsProvider.notifier);
    final test = ticketPrintControllerProvider(_testTicketId);
    final printing = ref.watch(test);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space5,
      children: [
        PrinterSection(
          label: 'Impresora de tickets',
          language: 'ESC/POS',
          device: settings.device,
          printing: printing.isLoading,
          error: printing.error,
          successMessage: !printing.isLoading && printing.value == true
              ? 'Se envió el ticket de prueba a la impresora.'
              : null,
          onSelect: controller.selectDevice,
          onTest: () => ref.read(test.notifier).printTest(),
          rows: [
            CascaSettingsRow(
              title: 'Ancho del papel',
              description: 'Tamaño del rollo térmico.',
              trailing: SizedBox(
                width: _paperControlWidth,
                child: CascaSegmentedControl<TicketPaper>(
                  segments: [
                    for (final paper in TicketPaper.values)
                      CascaSegment(value: paper, label: '${paper.widthMm} mm'),
                  ],
                  value: settings.paper,
                  onChanged: controller.selectPaper,
                ),
              ),
              stackTrailing: true,
            ),
          ],
        ),
        CascaSettingsGroup(
          label: 'Preferencias de impresión',
          rows: [
            CascaSettingsRow(
              title: 'Impresión automática',
              onTap: () => controller.setAutoPrint(!settings.autoPrint),
              description: 'Imprimir un ticket al finalizar cada venta.',
              trailing: CascaSwitch(
                value: settings.autoPrint,
                semanticLabel: 'Impresión automática',
                onChanged: controller.setAutoPrint,
              ),
            ),
            CascaSettingsRow(
              title: 'Imprimir duplicado',
              onTap: () => controller.setDuplicate(!settings.duplicate),
              description: 'Generar una copia adicional del ticket. Si la venta tiene referidor, sale como copia de la tienda con su comisión.',
              trailing: CascaSwitch(
                value: settings.duplicate,
                semanticLabel: 'Imprimir duplicado',
                onChanged: controller.setDuplicate,
              ),
            ),
          ],
        ),
        const _CashDrawerGroup(),
      ],
    );
  }
}

class _CashDrawerGroup extends ConsumerWidget {
  const _CashDrawerGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final settings = ref.watch(ticketPrinterSettingsProvider);
    final drawer = ticketPrintControllerProvider(_drawerTestId);
    final opening = ref.watch(drawer);
    final style = Theme.of(context).textTheme.bodySmall;
    final error = opening.error;
    final sent = !opening.isLoading && opening.value == true;

    return CascaSettingsGroup(
      label: 'Periféricos',
      rows: [
        CascaSettingsRow(
          icon: CascaIcons.cashRegister,
          title: 'Cajón de dinero',
          description: 'Conexión RJ11 mediante impresora.',
          footer: error != null
              ? Text(
                  printerErrorMessage(error),
                  style: style?.copyWith(color: colors.danger),
                )
              : sent
              ? Text(
                  'Se envió la orden de abrir el cajón.',
                  style: style?.copyWith(color: colors.success),
                )
              : null,
          trailing: CascaButton(
            label: 'Probar apertura',
            variant: CascaButtonVariant.secondary,
            loading: opening.isLoading,
            onPressed: settings.device == null
                ? null
                : () => ref.read(drawer.notifier).openCashDrawer(),
          ),
          stackTrailing: true,
        ),
        CascaSettingsRow(
          title: 'Apertura automática',
          onTap: () => ref
              .read(ticketPrinterSettingsProvider.notifier)
              .setOpenDrawer(!settings.openDrawer),
          description: 'Abrir el cajón al cobrar en efectivo y al ingresar o retirar dinero.',
          trailing: CascaSwitch(
            value: settings.openDrawer,
            semanticLabel: 'Apertura automática',
            onChanged: ref
                .read(ticketPrinterSettingsProvider.notifier)
                .setOpenDrawer,
          ),
        ),
      ],
    );
  }
}
