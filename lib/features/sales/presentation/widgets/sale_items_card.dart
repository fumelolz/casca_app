import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/printing/ticket_print_button.dart';
import 'package:casca_app/core/printing/ticket_print_controller.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/domain/sale_return_rules.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_action_menu.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_more_button.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _imageSize = 48;
const double _compactAmountWidth = 112;
const int _quantityFlex = 2;
const int _descriptionFlex = 6;
const int _moneyFlex = 2;
const String _missingSku = 'SKU: —';
const double _totalsMaxWidth = 320;

CascaTableColumn<SaleLineModel> _amountColumn({int flex = 1, double? width}) {
  return CascaTableColumn(
    id: 'amount',
    header: 'Importe',
    flex: flex,
    width: width,
    align: CascaTableAlign.end,
    showOnCompact: true,
    cellBuilder: (context, item) => Text(
      formatMoney(item.total),
      style: Theme.of(context).textTheme.titleSmall,
    ),
  );
}

final _wideColumns = <CascaTableColumn<SaleLineModel>>[
  CascaTableColumn(
    id: 'quantity',
    header: 'Cant.',
    flex: _quantityFlex,
    cellBuilder: (context, item) => CascaTableTwoLineCell(
      title: formatQuantity(item.quantity),
      subtitle: item.unitName,
    ),
  ),
  CascaTableColumn(
    id: 'description',
    header: 'Descripción',
    flex: _descriptionFlex,
    cellBuilder: (context, item) => _Product(item.name),
  ),
  CascaTableColumn(
    id: 'price',
    header: 'Precio',
    flex: _moneyFlex,
    align: CascaTableAlign.end,
    cellBuilder: (context, item) => Text(
      formatMoney(item.unitPrice),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  ),
  _amountColumn(flex: _moneyFlex),
];

final _compactColumns = <CascaTableColumn<SaleLineModel>>[
  CascaTableColumn(
    id: 'description',
    header: 'Descripción',
    showOnCompact: true,
    cellBuilder: (context, item) => _Product(
      item.name,
      detail:
          '${formatQuantity(item.quantity)} ${item.unitName} × '
          '${formatMoney(item.unitPrice)}',
    ),
  ),
  _amountColumn(width: _compactAmountWidth),
];

class SaleItemsCard extends StatelessWidget {
  const SaleItemsCard({super.key, required this.sale});

  final SaleDetailModel sale;

  @override
  Widget build(BuildContext context) {
    final refunds = sale.returns.fold<double>(
      0,
      (total, saleReturn) => total + saleReturn.total,
    );
    final hasReturns = sale.returns.isNotEmpty;
    final kept = keptLines(sale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space5,
      children: [
        if (kept.isNotEmpty || !hasReturns)
          _Section(
            title: 'Productos vendidos',
            subtitle: hasReturns ? 'Lo que conserva el cliente' : null,
            chip: const CascaStatusChip(
              label: 'Vendidos',
              tone: CascaChipTone.success,
            ),
            table: LayoutBuilder(
              builder: (context, constraints) => CascaTable<SaleLineModel>(
                columns: constraints.maxWidth >= cascaTableCompactBreakpoint
                    ? _wideColumns
                    : _compactColumns,
                rows: kept,
                framed: false,
                rowKey: (item) => item.id,
                emptyTitle: 'La venta no tiene productos.',
              ),
            ),
          ),
        for (final saleReturn in sale.returns)
          _ReturnSection(sale: sale, saleReturn: saleReturn),
        CascaCard(
          child: Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _totalsMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CascaSpacing.space2,
                children: [
                  _TotalRow('Subtotal', sale.subtotal),
                  _TotalRow(
                    hasReturns ? 'Total inicial' : 'Total',
                    sale.total,
                    strong: true,
                  ),
                  if (hasReturns) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: CascaSpacing.space2,
                      ),
                      child: Divider(color: context.casca.border, height: 1),
                    ),
                    _TotalRow('Reembolsos', refunds),
                    _TotalRow(
                      'Total actualizado',
                      sale.total - refunds,
                      strong: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.chip,
    required this.table,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget chip;
  final Widget table;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    final action = this.action;

    return CascaCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CascaSpacing.space5,
              CascaSpacing.space5,
              CascaSpacing.space5,
              CascaSpacing.space3,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: CascaSpacing.space1,
                    children: [
                      chip,
                      const SizedBox(height: CascaSpacing.space1),
                      Text(title, style: textTheme.titleMedium),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                ?action,
              ],
            ),
          ),
          table,
        ],
      ),
    );
  }
}

class _ReasonModal extends StatelessWidget {
  const _ReasonModal({required this.saleReturn});

  final SaleReturnModel saleReturn;

  @override
  Widget build(BuildContext context) {
    return CascaModal(
      title: 'Motivo de la devolución ${saleReturn.returnNumber}',
      actions: [
        CascaButton(
          label: 'Entendido',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Text(
        saleReturn.reason,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _ReturnSection extends ConsumerWidget {
  const _ReturnSection({required this.sale, required this.saleReturn});

  final SaleDetailModel sale;
  final SaleReturnModel saleReturn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketId = saleReturn.returnNumber;
    final printer = ref.watch(ticketPrinterSettingsProvider).device;
    final printing = ref.watch(ticketPrintControllerProvider(ticketId));
    final lines = {for (final line in sale.items) line.id: line};
    String detail(SaleReturnLineModel item) {
      final line = lines[item.saleItemId];
      return line == null
          ? formatQuantity(item.quantity)
          : '${formatQuantity(item.quantity)} ${line.unitName} × ${formatMoney(line.unitPrice)}';
    }

    String destination(SaleReturnLineModel item) =>
        item.restock ? 'Regresó a inventario' : 'Dañado';

    final amount = CascaTableColumn<SaleReturnLineModel>(
      id: 'amount',
      header: 'Reembolso',
      width: _compactAmountWidth,
      align: CascaTableAlign.end,
      showOnCompact: true,
      cellBuilder: (context, item) => Text(
        formatMoney(item.refundAmount),
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
    final wide = <CascaTableColumn<SaleReturnLineModel>>[
      CascaTableColumn(
        id: 'quantity',
        header: 'Cant.',
        flex: _quantityFlex,
        cellBuilder: (context, item) => CascaTableTwoLineCell(
          title: formatQuantity(item.quantity),
          subtitle: lines[item.saleItemId]?.unitName ?? '',
        ),
      ),
      CascaTableColumn(
        id: 'description',
        header: 'Descripción',
        flex: _descriptionFlex,
        cellBuilder: (context, item) =>
            _Product(item.name, detail: destination(item)),
      ),
      amount,
    ];
    final compact = <CascaTableColumn<SaleReturnLineModel>>[
      CascaTableColumn(
        id: 'description',
        header: 'Descripción',
        showOnCompact: true,
        cellBuilder: (context, item) => _Product(
          item.name,
          detail: '${detail(item)} · ${destination(item)}',
        ),
      ),
      amount,
    ];

    return _Section(
      title: 'Devolución ${saleReturn.returnNumber}',
      subtitle:
          '${formatRelativeDateTime(saleReturn.createdAt)} · ${saleReturn.createdBy}',
      chip: const CascaStatusChip(label: 'Devueltos'),
      table: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => CascaTable<SaleReturnLineModel>(
              columns: constraints.maxWidth >= cascaTableCompactBreakpoint
                  ? wide
                  : compact,
              rows: saleReturn.items,
              framed: false,
              rowKey: (item) => item.saleItemId,
              emptyTitle: 'La devolución no tiene productos.',
            ),
          ),
          if (printer != null && (printing.hasError || printing.value == true))
            Padding(
              padding: const EdgeInsets.fromLTRB(
                CascaSpacing.space5,
                0,
                CascaSpacing.space5,
                CascaSpacing.space4,
              ),
              child: TicketPrintStatus(ticketId: ticketId),
            ),
        ],
      ),
      action: CascaActionMenu(
        semanticLabel: 'Acciones de la devolución ${saleReturn.returnNumber}',
        sections: [
          CascaActionMenuSection(
            items: [
              CascaActionMenuItem(
                id: 'reprint',
                label: 'Reimprimir ticket',
                icon: CascaIcons.print,
                disabled: printer == null || printing.isLoading,
                onSelected: () => ref
                    .read(ticketPrintControllerProvider(ticketId).notifier)
                    .printReturn(
                      returnTicketFor(sale, saleReturn),
                      reprint: true,
                    ),
              ),
              CascaActionMenuItem(
                id: 'reason',
                label: 'Ver motivo',
                icon: CascaIcons.clipboardList,
                onSelected: () => showCascaModal<void>(
                  context: context,
                  builder: (_) => _ReasonModal(saleReturn: saleReturn),
                ),
              ),
            ],
          ),
        ],
        child: const CascaMoreButton(),
      ),
    );
  }
}

class _Product extends StatelessWidget {
  const _Product(this.name, {this.detail});

  final String name;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    final detail = this.detail;

    return Row(
      spacing: CascaSpacing.space3,
      children: [
        Semantics(
          label: 'Sin foto',
          child: Container(
            width: _imageSize,
            height: _imageSize,
            decoration: BoxDecoration(
              color: colors.surfaceHover,
              borderRadius: CascaRadius.md,
            ),
            child: const CascaRemoteImage(paths: []),
          ),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space1,
            children: [
              Text(name, style: textTheme.bodyMedium),
              Text(_missingSku, style: muted),
              if (detail != null) Text(detail, style: muted),
            ],
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow(this.label, this.amount, {this.strong = false});

  final String label;
  final double amount;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = strong ? textTheme.titleMedium : textTheme.bodyMedium;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      spacing: CascaSpacing.space4,
      children: [
        Flexible(
          child: Text(label, style: style, textAlign: TextAlign.end),
        ),
        Flexible(
          child: Text(
            formatMoney(amount),
            style: style,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
