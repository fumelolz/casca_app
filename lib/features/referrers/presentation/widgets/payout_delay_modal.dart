import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/features/referrers/presentation/providers/referrer_providers.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PayoutDelayModal extends ConsumerStatefulWidget {
  const PayoutDelayModal({super.key, required this.days});

  final int days;

  @override
  ConsumerState<PayoutDelayModal> createState() => _PayoutDelayModalState();
}

class _PayoutDelayModalState extends ConsumerState<PayoutDelayModal> {
  final _formKey = GlobalKey<FormState>();
  late bool _waits = widget.days > 0;
  late final _days = TextEditingController(
    text: widget.days > 0 ? '${widget.days}' : null,
  );

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await ref
        .read(payoutDelayControllerProvider.notifier)
        .save(_waits ? int.parse(_days.text) : 0);
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(payoutDelayControllerProvider);

    return CascaModal(
      title: '¿Cuándo se paga la comisión?',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: state.isLoading ? null : () => Navigator.of(context).pop(),
        ),
        CascaButton(
          label: 'Guardar',
          loading: state.isLoading,
          onPressed: _save,
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space3,
          children: [
            CascaSelect<bool>(
              enabled: !state.isLoading,
              value: _waits,
              options: const [
                CascaSelectOption(
                  value: false,
                  label: 'En el momento de la venta',
                ),
                CascaSelectOption(value: true, label: 'Después de unos días'),
              ],
              onChanged: (waits) => setState(() => _waits = waits),
            ),
            if (_waits) ...[
              CascaField(
                label: 'Días de espera',
                child: CascaInput(
                  controller: _days,
                  enabled: !state.isLoading,
                  hintText: 'Por ejemplo: 7',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (text) {
                    final days = int.tryParse(text ?? '') ?? 0;
                    return days < 1 || days > maxPayoutDelayDays
                        ? 'Escribe entre 1 y $maxPayoutDelayDays días'
                        : null;
                  },
                ),
              ),
              Text(
                'Esperar evita pagar comisiones de ventas que después se cancelan o se devuelven.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
            Text(
              'El cambio solo aplica a ventas nuevas.',
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
            if (state.error case final error?)
              Text(
                apiErrorMessage(
                  error,
                  'No fue posible guardar la configuración.',
                  forbidden: 'No tienes permiso para cambiarla.',
                ),
                style: textTheme.bodyMedium?.copyWith(color: colors.danger),
              ),
          ],
        ),
      ),
    );
  }
}
