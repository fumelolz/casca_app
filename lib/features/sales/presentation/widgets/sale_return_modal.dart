import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/cash_registers/shift_money_field.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/payments/payment_widgets.dart';
import 'package:casca_app/core/printing/return_ticket.dart';
import 'package:casca_app/core/printing/ticket_print_button.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/data/models/sale_return_request.dart';
import 'package:casca_app/features/sales/domain/sale_return_rules.dart';
import 'package:casca_app/features/sales/presentation/providers/sales_providers.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const int _maxReasonLength = 500;
const double _stackedBelow = 420;
const double _modeIconBox = 40;
const double _modeIconSize = 20;
const double _refundInputWidth = 140;

enum _Step { choose, products, refund, done }

class SaleReturnModal extends ConsumerStatefulWidget {
  const SaleReturnModal({super.key, required this.saleId, required this.sale});

  final String saleId;
  final SaleDetailModel sale;

  @override
  ConsumerState<SaleReturnModal> createState() => _SaleReturnModalState();
}

class _SaleReturnModalState extends ConsumerState<SaleReturnModal> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final Map<String, double> _quantities = {};
  final Map<String, bool> _restock = {};
  late final Map<int, TextEditingController> _refunds = {
    for (final refund in widget.sale.refundable)
      refund.method: TextEditingController(),
  };
  _Step _step = _Step.choose;
  ReturnTicket? _ticket;
  bool _returnAll = false;
  bool _restockAll = true;

  late final List<ReturnableLine> _lines = returnableLines(widget.sale);

  Map<String, double> get _itemQuantities =>
      returnItemQuantities(_lines, _quantities);

  int get _totalCents => returnTotalCents(widget.sale, _itemQuantities);

  Map<int, int> get _refundCents => {
    for (final entry in _refunds.entries)
      entry.key: toCents(parseAmount(entry.value.text) ?? 0),
  };

  @override
  void dispose() {
    _reason.dispose();
    for (final controller in _refunds.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setQuantity(SaleLineModel line, double quantity) {
    setState(() {
      _quantities[line.id] = quantity.clamp(0, line.remainingQuantity);
      _suggestRefunds();
    });
  }

  void _suggestRefunds() {
    final suggested = suggestedRefunds(_totalCents, widget.sale.refundable);
    for (final entry in _refunds.entries) {
      final cents = suggested[entry.key] ?? 0;
      entry.value.text = cents == 0 ? '' : amountText(fromCents(cents));
    }
  }

  void _start({required bool returnAll}) {
    setState(() {
      _step = _Step.products;
      _returnAll = returnAll;
      _quantities.clear();
      if (returnAll) {
        for (final ReturnableLine(:line) in _lines) {
          _quantities[line.id] = line.remainingQuantity;
        }
      }
      _suggestRefunds();
    });
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _step = _Step.refund);
  }

  Future<void> _confirm() async {
    final refunds = _refundCents;
    final quantities = _itemQuantities;

    final request = SaleReturnRequest(
      reason: _reason.text.trim(),
      lines: [
        for (final MapEntry(key: itemId, value: quantity) in quantities.entries)
          if (quantity > 0)
            SaleReturnLineRequest(
              saleItemId: itemId,
              quantity: quantity,
              restock: _returnAll ? _restockAll : (_restock[itemId] ?? true),
            ),
      ],
      refunds: [
        for (final entry in refunds.entries)
          if (entry.value > 0)
            SaleReturnRefundRequest(
              method: entry.key,
              amount: fromCents(entry.value),
            ),
      ],
      externalRefundConfirmed: needsExternalRefund(refunds),
    );

    final updated = await ref
        .read(saleReturnControllerProvider.notifier)
        .register(widget.saleId, request);
    if (updated == null || !mounted) return;
    final created = newestReturn(widget.sale, updated);
    if (created == null) return Navigator.of(context).pop();
    setState(() {
      _ticket = returnTicketFor(updated, created);
      _step = _Step.done;
    });
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(saleReturnControllerProvider);

    if (_ticket case final ticket? when _step == _Step.done) {
      return _ReturnDone(ticket: ticket);
    }

    if (_step == _Step.choose) {
      return CascaModal(
        title: '¿Cómo quieres devolver la venta?',
        child: _ReturnModeChooser(
          onTotal: () => _start(returnAll: true),
          onPartial: () => _start(returnAll: false),
        ),
      );
    }

    return PopScope(
      canPop: !action.isLoading,
      child: _step == _Step.products
          ? _productsStep(action.isLoading)
          : _refundStep(action),
    );
  }

  Widget _productsStep(bool busy) {
    final textTheme = Theme.of(context).textTheme;
    final totalCents = _totalCents;

    return CascaModal(
      title: 'Devolución de la venta ${widget.sale.saleNumber}',
      actions: [
        CascaButton(
          label: 'Volver',
          variant: CascaButtonVariant.secondary,
          onPressed: () => setState(() => _step = _Step.choose),
        ),
        CascaButton(
          label: 'Continuar',
          onPressed: totalCents > 0 ? _continue : null,
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space4,
          children: [
            Text(
              _returnAll
                  ? 'Se devuelve todo lo que queda de la venta. La venta original no cambia.'
                  : 'Elige qué productos regresa el cliente y si vuelven al inventario. La venta original no cambia.',
              style: textTheme.bodyMedium,
            ),
            if (_returnAll) ...[
              _ReturnAllSummary(
                lines: [for (final returnable in _lines) returnable.line],
              ),
              CascaField(
                label: '¿Qué pasa con los productos?',
                child: _DestinationSelect(
                  value: _restockAll,
                  enabled: !busy,
                  onChanged: (value) => setState(() => _restockAll = value),
                ),
              ),
            ] else
              for (final returnable in _lines)
                _ReturnLineTile(
                  returnable: returnable,
                  quantity: _quantities[returnable.line.id] ?? 0,
                  restock: (itemId) => _restock[itemId] ?? true,
                  enabled: !busy,
                  onQuantity: (quantity) =>
                      _setQuantity(returnable.line, quantity),
                  onRestock: (itemId, value) =>
                      setState(() => _restock[itemId] = value),
                ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total a reembolsar',
                    style: textTheme.titleSmall,
                  ),
                ),
                Text(
                  formatMoney(fromCents(totalCents)),
                  style: textTheme.titleMedium,
                ),
              ],
            ),
            CascaField(
              label: 'Motivo',
              child: CascaInput(
                controller: _reason,
                lines: 3,
                maxLength: _maxReasonLength,
                hintText: '¿Por qué regresa el producto?',
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? 'Escribe el motivo' : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _refundStep(AsyncValue<SaleDetailModel?> action) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final error = action.error;
    final totalCents = _totalCents;
    final refunds = _refundCents;
    final problem = refundError(totalCents, refunds, widget.sale.refundable);
    final single = widget.sale.refundable.length == 1;

    return CascaModal(
      title: 'Reembolsar',
      showCloseButton: !action.isLoading,
      actions: [
        CascaButton(
          label: 'Volver',
          variant: CascaButtonVariant.secondary,
          onPressed: action.isLoading
              ? null
              : () => setState(() => _step = _Step.products),
        ),
        CascaButton(
          label: 'Reembolsar ${formatMoney(fromCents(totalCents))}',
          loading: action.isLoading,
          onPressed: problem == null ? _confirm : null,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: PaymentHeaderAmount(
                label: 'Total a reembolsar',
                amount: formatMoney(fromCents(totalCents)),
              ),
            ),
          ),
          if (problem != null && !single)
            Text(
              problem,
              textAlign: TextAlign.center,
              style: textTheme.titleSmall?.copyWith(color: colors.danger),
            ),
          _RefundMethods(
            refundable: widget.sale.refundable,
            controllers: _refunds,
            enabled: !action.isLoading,
            onChanged: () => setState(() {}),
          ),
          if (needsExternalRefund(refunds))
            Text(
              'Al reembolsar confirmas que devolviste por fuera de Casca lo de transferencia o tarjeta.',
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          if (error != null)
            Text(
              apiErrorMessage(
                error,
                'No fue posible registrar la devolución.',
                forbidden: 'No tienes permiso para registrar devoluciones.',
              ),
              style: textTheme.bodyMedium?.copyWith(color: colors.danger),
            ),
        ],
      ),
    );
  }
}

class _ReturnLineTile extends StatelessWidget {
  const _ReturnLineTile({
    required this.returnable,
    required this.quantity,
    required this.restock,
    required this.enabled,
    required this.onQuantity,
    required this.onRestock,
  });

  final ReturnableLine returnable;
  final double quantity;
  final bool Function(String itemId) restock;
  final bool enabled;
  final ValueChanged<double> onQuantity;
  final void Function(String itemId, bool restock) onRestock;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final line = returnable.line;
    final decimals = line.quantity != line.quantity.roundToDouble();
    final step = decimals ? 0.5 : 1.0;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space3),
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: CascaRadius.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space2,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: CascaSpacing.space3,
            runSpacing: CascaSpacing.space2,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.name, style: textTheme.titleSmall),
                  if (line.details.isNotEmpty)
                    Text(
                      line.details,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  Text(
                    'Quedan ${formatQuantity(line.remainingQuantity)} de ${formatQuantity(line.quantity)} ${line.unitName}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              IgnorePointer(
                ignoring: !enabled,
                child: CascaQuantityStepper(
                  value: quantity,
                  subject: line.name,
                  decimals: decimals,
                  onChanged: (typed) {
                    final accepted = typed
                        .clamp(0, line.remainingQuantity)
                        .toDouble();
                    onQuantity(accepted);
                    return accepted;
                  },
                  onDecrease: () =>
                      onQuantity((quantity - step).clamp(0, double.infinity)),
                  onIncrease: quantity < line.remainingQuantity
                      ? () => onQuantity(quantity + step)
                      : null,
                ),
              ),
            ],
          ),
          if (quantity > 0)
            for (final item in returnable.items) ...[
              if (returnable.items.length > 1)
                Text(item.line.name, style: textTheme.bodySmall),
              _DestinationSelect(
                key: ValueKey('destino-${item.line.id}'),
                value: restock(item.line.id),
                enabled: enabled,
                onChanged: (value) => onRestock(item.line.id, value),
              ),
            ],
        ],
      ),
    );
  }
}

class _ReturnModeChooser extends StatelessWidget {
  const _ReturnModeChooser({required this.onTotal, required this.onPartial});

  final VoidCallback onTotal;
  final VoidCallback onPartial;

  @override
  Widget build(BuildContext context) {
    final options = [
      _ReturnModeOption(
        title: 'Devolución total',
        description: 'Devuelve todo lo que queda de la venta al cliente.',
        filled: true,
        onTap: onTotal,
      ),
      _ReturnModeOption(
        title: 'Devolución parcial',
        description: 'Elige los productos y cantidades a devolver.',
        filled: false,
        onTap: onPartial,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < _stackedBelow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CascaSpacing.space3,
              children: options,
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CascaSpacing.space3,
                children: [
                  for (final option in options) Expanded(child: option),
                ],
              ),
            ),
    );
  }
}

class _ReturnModeOption extends StatelessWidget {
  const _ReturnModeOption({
    required this.title,
    required this.description,
    required this.filled,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: title,
      child: CascaPressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(CascaSpacing.space5),
          decoration: BoxDecoration(
            border: Border.all(color: colors.border),
            borderRadius: CascaRadius.md,
          ),
          child: Column(
            spacing: CascaSpacing.space2,
            children: [
              Container(
                width: _modeIconBox,
                height: _modeIconBox,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? colors.primarySoft : null,
                  border: Border.all(color: colors.primary),
                ),
                child: Center(
                  child: CascaIcon(
                    CascaIcons.arrowLeft,
                    size: _modeIconSize,
                    color: colors.primary,
                  ),
                ),
              ),
              Text(
                title,
                style: textTheme.titleSmall,
                textAlign: TextAlign.center,
              ),
              Text(
                description,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationSelect extends StatelessWidget {
  const _DestinationSelect({
    super.key,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CascaSelect<bool>(
      value: value,
      enabled: enabled,
      onChanged: onChanged,
      options: const [
        CascaSelectOption(value: true, label: 'Regresan al inventario'),
        CascaSelectOption(value: false, label: 'Dañados, no regresan'),
      ],
    );
  }
}

class _ReturnAllSummary extends StatelessWidget {
  const _ReturnAllSummary({required this.lines});

  final List<SaleLineModel> lines;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space3),
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: CascaRadius.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space2,
        children: [
          for (final line in lines)
            Row(
              spacing: CascaSpacing.space3,
              children: [
                Expanded(
                  child: Text(
                    line.details.isEmpty
                        ? line.name
                        : '${line.name} (${line.details})',
                    style: textTheme.bodyMedium,
                  ),
                ),
                Text(
                  '${formatQuantity(line.remainingQuantity)} ${line.unitName}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RefundMethods extends StatelessWidget {
  const _RefundMethods({
    required this.refundable,
    required this.controllers,
    required this.enabled,
    required this.onChanged,
  });

  final List<SaleRefundModel> refundable;
  final Map<int, TextEditingController> controllers;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final single = refundable.length == 1;

    return PaymentCard(
      padded: false,
      child: Column(
        children: [for (final refund in refundable) _methodRow(refund, single)],
      ),
    );
  }

  Widget _methodRow(SaleRefundModel refund, bool single) {
    final (icon, tone) = switch (refund.method) {
      cashPaymentMethod => (CascaIcons.money, PaymentTone.blue),
      1 => (CascaIcons.arrowRight, PaymentTone.orange),
      3 => (CascaIcons.creditCard, PaymentTone.indigo),
      4 => (CascaIcons.creditCard, PaymentTone.yellow),
      _ => (CascaIcons.wallet, PaymentTone.teal),
    };
    final where = refund.method == cashPaymentMethod
        ? 'Sale de tu caja'
        : 'Devuélvelo por fuera de Casca';

    return PaymentMethodRow(
      icon: icon,
      tone: tone,
      label: salePaymentMethodLabel(refund.method),
      subtitle: single ? where : 'Pagó ${formatMoney(refund.amount)} · $where',
      trailing: single
          ? null
          : SizedBox(
              width: _refundInputWidth,
              child: ShiftMoneyInput(
                controller: controllers[refund.method]!,
                enabled: enabled,
                onChanged: (_) => onChanged(),
              ),
            ),
    );
  }
}

class _ReturnDone extends StatelessWidget {
  const _ReturnDone({required this.ticket});

  final ReturnTicket ticket;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final cash = ticket.refunds
        .where((refund) => refund.method == cashPaymentMethod)
        .fold(0.0, (sum, refund) => sum + refund.amount);

    return CascaModal(
      title: 'Devolución registrada',
      actions: [
        CascaButton(
          label: 'Listo',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          Center(
            child: CascaIcon(
              CascaIcons.circleCheck,
              size: CascaSpacing.space8,
              color: colors.success,
            ),
          ),
          Text(
            '¡Devolución registrada!',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          Text(
            'Ticket ${ticket.returnNumber}',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: PaymentHeaderAmount(
                label: 'Total devuelto',
                amount: formatMoney(ticket.total),
              ),
            ),
          ),
          if (cash > 0) ...[
            Divider(color: colors.border),
            Row(
              spacing: CascaSpacing.space3,
              children: [
                Expanded(
                  child: Text(
                    'Efectivo a entregar',
                    style: textTheme.titleMedium,
                  ),
                ),
                Text(formatMoney(cash), style: textTheme.titleMedium),
              ],
            ),
          ],
          ReturnTicketPrintButton(ticket: ticket, justReturned: true),
        ],
      ),
    );
  }
}
