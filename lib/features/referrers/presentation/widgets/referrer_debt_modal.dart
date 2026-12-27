import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/cash_registers/shift_money_field.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/features/referrers/presentation/providers/referrer_providers.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ReferrerDebtModal extends ConsumerStatefulWidget {
  const ReferrerDebtModal({
    super.key,
    required this.referrer,
    required this.debt,
    required this.action,
  });

  final ReferrerModel referrer;
  final double debt;
  final DebtAction action;

  @override
  ConsumerState<ReferrerDebtModal> createState() => _ReferrerDebtModalState();
}

class _ReferrerDebtModalState extends ConsumerState<ReferrerDebtModal> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: amountText(widget.debt));
  final _reason = TextEditingController();

  bool get _forgives => widget.action == DebtAction.forgive;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  String? _validateAmount(String? text) {
    final cents = parseMoneyToCents(text ?? '') ?? 0;
    if (cents <= 0) return 'Escribe un importe mayor que 0';
    return cents > toCents(widget.debt)
        ? 'Debe ${formatMoney(widget.debt)}. Escribe ese importe o menos'
        : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await ref
        .read(referrerDebtControllerProvider(widget.referrer.id).notifier)
        .adjust(
          widget.action,
          parseMoneyToCents(_amount.text)!,
          _forgives ? _reason.text.trim() : null,
        );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(referrerDebtControllerProvider(widget.referrer.id));
    final shift = _forgives ? null : ref.watch(currentShiftProvider);
    final cashRegisterName = shift?.value?.cashRegisterName;
    final danger = textTheme.bodyMedium?.copyWith(color: colors.danger);

    return PopScope(
      canPop: !state.isLoading,
      child: CascaModal(
        title: widget.action.label,
        actions: [
          CascaButton(
            label: 'Cancelar',
            variant: CascaButtonVariant.secondary,
            onPressed: state.isLoading
                ? null
                : () => Navigator.of(context).pop(),
          ),
          CascaButton(
            label: _forgives ? 'Perdonar' : 'Recibir',
            loading: state.isLoading,
            onPressed: _forgives || cashRegisterName != null ? _save : null,
          ),
        ],
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space3,
            children: [
              Text(
                '${widget.referrer.name} debe ${formatMoney(widget.debt)}.',
                style: textTheme.bodyMedium,
              ),
              CascaField(
                label: 'Importe',
                child: ShiftMoneyInput(
                  controller: _amount,
                  enabled: !state.isLoading,
                  validator: _validateAmount,
                ),
              ),
              if (_forgives)
                CascaField(
                  label: 'Motivo',
                  child: CascaInput(
                    controller: _reason,
                    enabled: !state.isLoading,
                    hintText: 'Por ejemplo: Ya no trabaja con nosotros',
                    maxLength: maxDebtReasonLength,
                    validator: (text) => (text ?? '').trim().isEmpty
                        ? 'Escribe el motivo'
                        : null,
                  ),
                )
              else if (cashRegisterName != null)
                Text(
                  'El efectivo entra a $cashRegisterName.',
                  style: textTheme.bodyMedium,
                )
              else if (!(shift?.isLoading ?? false))
                Text(
                  'Abre tu turno de caja para recibir el efectivo.',
                  style: danger,
                ),
              if (state.error case final error?)
                Text(
                  apiErrorMessage(
                    error,
                    'No fue posible guardar el cambio.',
                    forbidden: 'No tienes permiso para cambiar la deuda.',
                  ),
                  style: danger,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
