import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/cash_registers/current_shift_repository.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/cash_registers/shift_money_field.dart';
import 'package:casca_app/core/printing/device_printer.dart';
import 'package:casca_app/core/printing/ticket_print_controller.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const int _maxNotesLength = 500;
const String _drawerId = 'cajon-movimiento';
const List<Duration> _drawerRetryDelays = [
  Duration(seconds: 1),
  Duration(seconds: 2),
];

class CashMovementModal extends ConsumerStatefulWidget {
  const CashMovementModal({
    super.key,
    required this.shiftId,
    required this.type,
  });

  final String shiftId;
  final CashMovementType type;

  @override
  ConsumerState<CashMovementModal> createState() => _CashMovementModalState();
}

class _CashMovementModalState extends ConsumerState<CashMovementModal> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  double? _registeredAmount;

  bool get _isDeposit => widget.type == CashMovementType.deposit;

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = parseAmount(_amount.text)!;
    final saved = await ref
        .read(shiftActionControllerProvider.notifier)
        .addMovement(
          widget.shiftId,
          widget.type,
          amount: amount,
          notes: _notes.text.trim(),
        );
    if (!saved || !mounted) return;

    final drawerOpened = await _openCashDrawer();
    if (!mounted) return;
    if (drawerOpened) {
      Navigator.of(context).pop();
    } else {
      setState(() => _registeredAmount = amount);
    }
  }

  Future<bool> _openCashDrawer() async {
    if (!ref.read(ticketPrinterSettingsProvider).openDrawer) return true;
    final drawer = ticketPrintControllerProvider(_drawerId);
    await ref
        .read(drawer.notifier)
        .openCashDrawer(retryDelays: _drawerRetryDelays);
    return !mounted || !ref.read(drawer).hasError;
  }

  Future<void> _retryCashDrawer() async {
    if (await _openCashDrawer() && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(ticketPrinterSettingsProvider);
    final drawer = ref.watch(ticketPrintControllerProvider(_drawerId));
    final action = ref.watch(shiftActionControllerProvider);
    final saving = action.isLoading || drawer.isLoading;
    final error = action.error;
    final title = _isDeposit ? 'Ingresar dinero' : 'Retirar dinero';
    final registered = _registeredAmount;

    if (registered != null) {
      return _DrawerFailure(
        title: title,
        registered:
            '${_isDeposit ? 'Ingreso' : 'Retiro'} de ${formatMoney(registered)} registrado',
        error: drawer.error,
        retrying: drawer.isLoading,
        onRetry: _retryCashDrawer,
      );
    }

    return CascaModal(
      title: title,
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: saving ? null : () => Navigator.of(context).pop(),
        ),
        CascaButton(label: title, loading: saving, onPressed: _save),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space4,
          children: [
            CascaField(
              label: 'Cantidad',
              child: ShiftMoneyInput(
                controller: _amount,
                autofocus: true,
                validator: (text) => (parseAmount(text ?? '') ?? 0) <= 0
                    ? 'Ingresa una cantidad mayor a cero'
                    : null,
              ),
            ),
            CascaField(
              label: 'Motivo',
              child: CascaInput(
                controller: _notes,
                lines: 3,
                maxLength: _maxNotesLength,
                hintText: _isDeposit
                    ? 'Motivo del ingreso de efectivo'
                    : 'Motivo del retiro de efectivo',
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? 'Escribe el motivo' : null,
              ),
            ),
            if (error != null)
              Text(
                apiErrorMessage(
                  error,
                  _isDeposit
                      ? 'No fue posible registrar el ingreso de efectivo.'
                      : 'No fue posible registrar el retiro de efectivo.',
                  forbidden: 'No tienes permiso para mover efectivo.',
                ),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: context.casca.danger),
              ),
          ],
        ),
      ),
    );
  }
}

class _DrawerFailure extends StatelessWidget {
  const _DrawerFailure({
    required this.title,
    required this.registered,
    required this.error,
    required this.retrying,
    required this.onRetry,
  });

  final String title;
  final String registered;
  final Object? error;
  final bool retrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final failure = error;

    return CascaModal(
      title: title,
      actions: [
        CascaButton(
          label: 'Cerrar',
          onPressed: retrying ? null : () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Row(
            spacing: CascaSpacing.space2,
            children: [
              CascaIcon(
                CascaIcons.circleCheck,
                size: CascaSpacing.space5,
                color: colors.success,
              ),
              Expanded(child: Text(registered, style: textTheme.titleSmall)),
            ],
          ),
          Divider(height: 1, color: colors.border),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space1,
            children: [
              Text(
                'No se pudo enviar la orden de apertura',
                style: textTheme.titleSmall?.copyWith(color: colors.warning),
              ),
              if (failure != null)
                Text(printerErrorMessage(failure), style: textTheme.bodySmall),
              Text(
                'Si no abre, usa la llave del cajón o pide ayuda a quien la tenga.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          CascaButton(
            label: 'Reintentar apertura',
            variant: CascaButtonVariant.secondary,
            fullWidth: true,
            loading: retrying,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
