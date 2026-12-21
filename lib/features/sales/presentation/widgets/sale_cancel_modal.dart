import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/presentation/providers/sales_providers.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const int _maxReasonLength = 500;
const String _externalRefundLabel =
    'Devolveré por fuera de Casca los pagos con transferencia o tarjeta de débito.';

class SaleCancelModal extends ConsumerStatefulWidget {
  const SaleCancelModal({super.key, required this.saleId, required this.sale});

  final String saleId;
  final SaleDetailModel sale;

  @override
  ConsumerState<SaleCancelModal> createState() => _SaleCancelModalState();
}

class _SaleCancelModalState extends ConsumerState<SaleCancelModal> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  bool _refundConfirmed = false;

  bool get _needsExternalRefund =>
      widget.sale.payments.any((payment) => payment.method != 0);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate()) return;

    final cancelled = await ref
        .read(saleCancelControllerProvider.notifier)
        .cancel(
          widget.saleId,
          _reason.text.trim(),
          externalRefundConfirmed: _needsExternalRefund && _refundConfirmed,
        );
    if (cancelled && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final action = ref.watch(saleCancelControllerProvider);
    final error = action.error;

    return PopScope(
      canPop: !action.isLoading,
      child: CascaModal(
        title: 'Cancelar venta ${widget.sale.saleNumber}',
        actions: [
          CascaButton(
            label: 'Volver',
            variant: CascaButtonVariant.secondary,
            onPressed: action.isLoading
                ? null
                : () => Navigator.of(context).pop(),
          ),
          CascaButton(
            label: 'Confirmar cancelación',
            variant: CascaButtonVariant.danger,
            loading: action.isLoading,
            onPressed: _needsExternalRefund && !_refundConfirmed
                ? null
                : _confirm,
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
                'Los productos regresarán al inventario y la venta saldrá de los totales del turno. Esta acción no se puede deshacer.',
                style: textTheme.bodyMedium,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CascaSpacing.space2,
                children: [
                  Text('Devuelve al cliente', style: textTheme.titleSmall),
                  for (final payment in widget.sale.payments)
                    Row(
                      spacing: CascaSpacing.space3,
                      children: [
                        Expanded(
                          child: Text(
                            salePaymentMethodLabel(payment.method),
                            style: textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          formatMoney(payment.amount),
                          style: textTheme.titleSmall,
                        ),
                      ],
                    ),
                  if (_needsExternalRefund)
                    Row(
                      spacing: CascaSpacing.space2,
                      children: [
                        CascaCheckbox(
                          value: _refundConfirmed,
                          semanticLabel: _externalRefundLabel,
                          onChanged: action.isLoading
                              ? null
                              : (value) =>
                                    setState(() => _refundConfirmed = value),
                        ),
                        Expanded(
                          child: Text(
                            _externalRefundLabel,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              CascaField(
                label: 'Motivo',
                child: CascaInput(
                  controller: _reason,
                  lines: 3,
                  maxLength: _maxReasonLength,
                  hintText: '¿Por qué se cancela la venta?',
                  validator: (text) =>
                      (text ?? '').trim().isEmpty ? 'Escribe el motivo' : null,
                ),
              ),
              if (error != null)
                Text(
                  apiErrorMessage(
                    error,
                    'No fue posible cancelar la venta.',
                    forbidden: 'No tienes permiso para cancelar esta venta.',
                  ),
                  style: textTheme.bodyMedium?.copyWith(color: colors.danger),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
