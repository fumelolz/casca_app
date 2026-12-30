import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/features/printers/presentation/providers/printer_scan_provider.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_action_menu.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _menuSize = CascaSpacing.space8;

class PrinterSection extends ConsumerWidget {
  const PrinterSection({
    super.key,
    required this.label,
    required this.language,
    required this.device,
    required this.printing,
    required this.error,
    required this.successMessage,
    required this.onSelect,
    required this.onTest,
    this.testLabel = 'Imprimir prueba',
    this.rows = const [],
  });

  final String label;
  final String language;
  final PrinterDevice? device;
  final bool printing;
  final Object? error;
  final String? successMessage;
  final ValueChanged<PrinterDevice?> onSelect;
  final VoidCallback onTest;
  final String testLabel;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final activeScan = ref.watch(printerScanProvider);
    final scan = activeScan.requester == label
        ? activeScan
        : const PrinterScanState();
    final scanner = ref.read(printerScanProvider.notifier);
    final usb =
        ref.watch(devicePrinterProvider).transport == PrinterTransport.usb;
    final connection = 'Conexión ${usb ? 'USB' : 'Bluetooth'} · $language';
    final selected = device;
    final searching = scan.scanning || scan.searched;
    Text message(String text, Color color) =>
        Text(text, style: textTheme.bodySmall?.copyWith(color: color));

    void search() => scanner.start(label);

    void choose(PrinterDevice found) {
      ref.invalidate(printerScanProvider);
      onSelect(found);
    }

    final status = [
      if (error case final error?)
        message(printerErrorMessage(error), colors.danger),
      if (successMessage case final success?) message(success, colors.success),
    ];

    return CascaSettingsGroup(
      label: label,
      rows: [
        if (selected != null)
          CascaSettingsRow(
            icon: CascaIcons.print,
            title: selected.name,
            description: connection,
            footer: status.isEmpty
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: status,
                  ),
            trailing: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CascaButton(
                  label: testLabel,
                  variant: CascaButtonVariant.secondary,
                  loading: printing,
                  onPressed: () {
                    scanner.stop();
                    onTest();
                  },
                ),
                _PrinterMenu(
                  enabled: !printing,
                  onChange: search,
                  onRemove: () => onSelect(null),
                ),
              ],
            ),
            stackTrailing: true,
          )
        else
          CascaSettingsRow(
            icon: CascaIcons.print,
            title: 'Sin impresora',
            description: usb
                ? 'Aparecen las impresoras USB instaladas en Windows.'
                : 'Cierra otras apps conectadas a la impresora; solo atiende '
                      'una a la vez.',
            trailing: searching
                ? null
                : CascaButton(label: 'Buscar impresoras', onPressed: search),
            stackTrailing: true,
          ),
        if (searching) ...[
          _SearchResults(
            scan: scan,
            onRetry: search,
            onCancel: () => ref.invalidate(printerScanProvider),
          ),
          for (final found in scan.devices)
            CascaSettingsRow(
              title: found.name,
              description: connection,
              trailing: CascaButton(
                label: found.id == selected?.id ? 'Seleccionada' : 'Usar',
                variant: CascaButtonVariant.secondary,
                onPressed: found.id == selected?.id
                    ? null
                    : () => choose(found),
              ),
            ),
        ],
        ...rows,
      ],
    );
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.scan,
    required this.onRetry,
    required this.onCancel,
  });

  final PrinterScanState scan;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final error = scan.error;

    return CascaSettingsRow(
      title: scan.scanning ? 'Buscando impresoras…' : 'Impresoras encontradas',
      description: scan.foundNothing ? 'No se encontraron impresoras.' : null,
      footer: error == null
          ? null
          : Text(
              printerErrorMessage(error),
              style: textTheme.bodySmall?.copyWith(color: colors.danger),
            ),
      trailing: Wrap(
        spacing: CascaSpacing.space2,
        runSpacing: CascaSpacing.space2,
        children: [
          if (!scan.scanning)
            CascaButton(
              label: 'Buscar de nuevo',
              variant: CascaButtonVariant.secondary,
              onPressed: onRetry,
            ),
          CascaButton(
            label: 'Cancelar',
            variant: CascaButtonVariant.secondary,
            onPressed: onCancel,
          ),
        ],
      ),
      stackTrailing: true,
    );
  }
}

class _PrinterMenu extends StatelessWidget {
  const _PrinterMenu({
    required this.enabled,
    required this.onChange,
    required this.onRemove,
  });

  final bool enabled;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return CascaActionMenu(
      semanticLabel: 'Más acciones de la impresora',
      sections: [
        CascaActionMenuSection(
          items: [
            CascaActionMenuItem(
              id: 'change',
              label: 'Cambiar impresora',
              icon: CascaIcons.shuffle,
              disabled: !enabled,
              onSelected: onChange,
            ),
            CascaActionMenuItem(
              id: 'remove',
              label: 'Quitar',
              icon: CascaIcons.trash,
              danger: true,
              disabled: !enabled,
              onSelected: onRemove,
            ),
          ],
        ),
      ],
      child: SizedBox.square(
        dimension: _menuSize,
        child: Center(
          child: CascaIcon(
            CascaIcons.dotsThreeVertical,
            size: CascaSpacing.space5,
            color: context.casca.textSecondary,
          ),
        ),
      ),
    );
  }
}
