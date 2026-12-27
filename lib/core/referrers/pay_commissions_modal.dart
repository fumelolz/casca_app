import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/commission_breakdown.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_providers.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_segmented_control.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PayCommissionsModal extends ConsumerStatefulWidget {
  const PayCommissionsModal({
    super.key,
    required this.referrerId,
    required this.commissionIds,
  });

  final String referrerId;
  final Set<String> commissionIds;

  @override
  ConsumerState<PayCommissionsModal> createState() =>
      _PayCommissionsModalState();
}

class _PayCommissionsModalState extends ConsumerState<PayCommissionsModal> {
  final _formKey = GlobalKey<FormState>();
  final _reference = TextEditingController();
  PaymentMethod _method = PaymentMethod.cash;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _pay(CommissionPayout payout) async {
    if (!(_formKey.currentState?.validate() ?? true)) return;
    final transfer = payout.totalCents > 0 && _method != PaymentMethod.cash;
    await ref
        .read(
          commissionSettlementControllerProvider(widget.referrerId).notifier,
        )
        .pay(
          payout,
          method: transfer ? _method : PaymentMethod.cash,
          reference: transfer ? _reference.text.trim() : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(
      commissionSettlementControllerProvider(widget.referrerId),
    );
    final settlement = action.value;
    if (settlement != null) {
      return CascaModal(
        title: 'Comisión pagada',
        actions: [
          CascaButton(
            label: 'Listo',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
        child: CommissionReceipt(settlement: settlement),
      );
    }

    final account = ref.watch(referrerAccountProvider(widget.referrerId));
    final value = account.value;
    final payout = value == null
        ? null
        : CommissionPayout([
            for (final commission in value.commissions)
              if (widget.commissionIds.contains(commission.id)) commission,
          ], value.adjustments);
    final shift = ref.watch(currentShiftProvider);
    final needsCash =
        payout != null &&
        payout.totalCents > 0 &&
        _method == PaymentMethod.cash;
    final ready =
        payout != null &&
        payout.canPay &&
        !account.isLoading &&
        (!needsCash || shift.value != null);

    return PopScope(
      canPop: !action.isLoading,
      child: CascaModal(
        title: 'Pagar comisión',
        actions: [
          CascaButton(
            label: 'Cancelar',
            variant: CascaButtonVariant.secondary,
            onPressed: action.isLoading
                ? null
                : () => Navigator.of(context).pop(),
          ),
          CascaButton(
            label: payout == null || !payout.canPay
                ? 'Pagar'
                : payout.totalCents == 0
                ? 'Cerrar en ${formatMoney(0)}'
                : 'Pagar ${formatMoney(payout.totalCents / 100)}',
            loading: action.isLoading,
            onPressed: ready ? () => _pay(payout) : null,
          ),
        ],
        child: payout == null
            ? _unavailable(context, account.error)
            : _content(
                context,
                value!.referrer,
                payout,
                busy: action.isLoading,
                shiftLoading: shift.isLoading,
                cashRegisterName: shift.value?.cashRegisterName,
                error: action.error,
              ),
      ),
    );
  }

  Widget _unavailable(BuildContext context, Object? error) {
    if (error == null) return const CascaSkeleton(height: CascaSpacing.space8);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space3,
      children: [
        _message(
          context,
          apiErrorMessage(
            error,
            'No fue posible obtener las comisiones.',
            forbidden: 'No tienes permiso para pagar comisiones.',
          ),
        ),
        CascaButton(
          label: 'Reintentar',
          variant: CascaButtonVariant.secondary,
          onPressed: () =>
              ref.invalidate(referrerAccountProvider(widget.referrerId)),
        ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    ReferrerModel referrer,
    CommissionPayout payout, {
    required bool busy,
    required bool shiftLoading,
    required String? cashRegisterName,
    required Object? error,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final owes = payout.totalCents < 0;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Text(referrer.name, style: textTheme.titleMedium),
          if (payout.commissions.isEmpty)
            Text(
              'Estas comisiones ya no están pendientes.',
              style: textTheme.bodyMedium,
            )
          else ...[
            CommissionBreakdown(
              commissions: payout.commissions,
              adjustments: payout.adjustments,
              total: owes ? 0 : payout.totalCents / 100,
              totalLabel: 'A pagar',
            ),
            if (owes)
              Text(
                'Faltan ${formatMoney(-payout.totalCents / 100)} por descontar de sus próximas comisiones.',
                style: textTheme.bodyMedium,
              ),
            if (payout.totalCents > 0) ...[
              CascaSegmentedControl<PaymentMethod>(
                enabled: !busy,
                segments: const [
                  CascaSegment(value: PaymentMethod.cash, label: 'Efectivo'),
                  CascaSegment(
                    value: PaymentMethod.transfer,
                    label: 'Transferencia',
                  ),
                ],
                value: _method,
                onChanged: (method) => setState(() => _method = method),
              ),
              if (_method != PaymentMethod.cash)
                CascaField(
                  label: 'Referencia',
                  child: CascaInput(
                    controller: _reference,
                    enabled: !busy,
                    maxLength: maxPaymentReferenceLength,
                    hintText: 'Por ejemplo: SPEI 123456',
                    validator: (text) => (text ?? '').trim().isEmpty
                        ? 'Escribe la referencia'
                        : null,
                  ),
                )
              else if (cashRegisterName != null)
                Text(
                  'El efectivo sale de $cashRegisterName.',
                  style: textTheme.bodyMedium,
                )
              else if (!shiftLoading)
                _message(
                  context,
                  'Abre tu turno de caja para pagar en efectivo.',
                ),
            ],
          ],
          if (error != null)
            _message(
              context,
              apiErrorMessage(
                error,
                'No fue posible pagar la comisión.',
                forbidden: 'No tienes permiso para pagar comisiones.',
              ),
            ),
        ],
      ),
    );
  }

  Widget _message(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.casca.danger),
    );
  }
}
