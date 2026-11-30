import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/cash_registers/data/models/current_shift_model.dart';
import 'package:casca_app/features/cash_registers/domain/close_shift_rules.dart';
import 'package:casca_app/features/cash_registers/presentation/providers/current_shift_providers.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/close_shift_steps.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/shift_money_field.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class CloseShiftModal extends ConsumerStatefulWidget {
  const CloseShiftModal({super.key, required this.shift});

  final CurrentShiftModel shift;

  @override
  ConsumerState<CloseShiftModal> createState() => _CloseShiftModalState();
}

class _CloseShiftModalState extends ConsumerState<CloseShiftModal> {
  final _countKey = GlobalKey<FormState>();
  final _withdrawalKey = GlobalKey<FormState>();
  final _counts = {
    for (final method in CountMethod.values) method: TextEditingController(),
  };
  final _notes = TextEditingController();
  final _withdrawn = TextEditingController();
  bool _withdrawing = false;

  bool get _captured {
    return _notes.text.isNotEmpty ||
        _counts.values.any((controller) => controller.text.isNotEmpty);
  }

  @override
  void dispose() {
    for (final controller in _counts.values) {
      controller.dispose();
    }
    _notes.dispose();
    _withdrawn.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  Future<void> _cancel() async {
    final discard =
        !_captured ||
        await showCascaConfirm(
          context: context,
          title: '¿Descartar el recuento?',
          message: 'Se perderá lo que capturaste. El turno seguirá abierto.',
          confirmLabel: 'Descartar',
          cancelLabel: 'Seguir contando',
          danger: true,
        );
    if (discard && mounted) _close();
  }

  void _back() {
    final closing = ref.read(closeShiftControllerProvider);
    if (closing.isLoading) return;
    if (closing.value != null) return _close();
    if (_withdrawing) {
      setState(() => _withdrawing = false);
      return;
    }
    _cancel();
  }

  void _showDetail(String shiftId) {
    final router = GoRouter.of(context);
    _close();
    router.go(AppRoutes.shiftDetailFor(shiftId));
  }

  ShiftCount _countOf(CurrentShiftModel shift) {
    final summary = shift.summary;
    return ShiftCount(
      blind: shift.isBlind,
      expected: {
        CountMethod.cash: ?summary.expectedCash,
        CountMethod.creditCard: ?summary.creditCardSales,
        CountMethod.debitCard: ?summary.debitCardSales,
        CountMethod.transfer: ?summary.transferSales,
      },
      counted: {
        for (final entry in _counts.entries)
          entry.key: parseAmount(entry.value.text),
      },
    );
  }

  void _continue(ShiftCount count) {
    if (!_countKey.currentState!.validate() || !count.complete) return;
    setState(() {
      _withdrawn.text = amountText(count.countedCash);
      _withdrawing = true;
    });
  }

  void _confirm(String shiftId, ShiftCount count) {
    if (!_withdrawalKey.currentState!.validate()) return;
    final notes = _notes.text.trim();
    ref
        .read(closeShiftControllerProvider.notifier)
        .close(
          shiftId,
          countedCash: count.countedCash,
          notes: notes.isEmpty ? null : notes,
          withdrawnAtClose: parseAmount(_withdrawn.text)!,
          paymentCounts: count.paymentCounts,
        );
  }

  @override
  Widget build(BuildContext context) {
    final closing = ref.watch(closeShiftControllerProvider);
    final shift = ref.watch(currentShiftProvider).value ?? widget.shift;
    final result = closing.value;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: result != null
          ? _result(result)
          : _withdrawing
          ? _withdrawal(shift, closing)
          : _count(shift),
    );
  }

  Widget _count(CurrentShiftModel shift) {
    final count = _countOf(shift);

    return CascaModal(
      key: const ValueKey('count'),
      title: 'Corte de caja',
      showCloseButton: false,
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: _cancel,
        ),
        CascaButton(label: 'Continuar', onPressed: () => _continue(count)),
      ],
      child: Form(
        key: _countKey,
        child: CloseCountStep(
          count: count,
          controllers: _counts,
          notes: _notes,
          onChanged: () => setState(() {}),
        ),
      ),
    );
  }

  Widget _withdrawal(
    CurrentShiftModel shift,
    AsyncValue<ClosedShiftModel?> closing,
  ) {
    final count = _countOf(shift);
    final saving = closing.isLoading;
    final error = closing.error;

    return CascaModal(
      key: const ValueKey('withdrawal'),
      title: 'Retiro de efectivo',
      showCloseButton: false,
      actions: [
        CascaButton(
          label: 'Volver',
          variant: CascaButtonVariant.secondary,
          onPressed: saving ? null : _back,
        ),
        CascaButton(
          label: 'Confirmar corte',
          loading: saving,
          onPressed: () => _confirm(shift.shiftId, count),
        ),
      ],
      child: Form(
        key: _withdrawalKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space4,
          children: [
            CloseWithdrawalStep(
              countedCash: count.countedCash,
              controller: _withdrawn,
              enabled: !saving,
              onChanged: () => setState(() {}),
            ),
            if (error != null)
              Text(
                apiErrorMessage(
                  error,
                  'No fue posible realizar el corte de caja.',
                  forbidden: 'No tienes permiso para cerrar este turno.',
                ),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: context.casca.danger),
              ),
          ],
        ),
      ),
    );
  }

  Widget _result(ClosedShiftModel result) {
    final canSeeDetail = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission('cashregister.shifts.view') ?? false,
      ),
    );

    return CascaModal(
      key: const ValueKey('result'),
      title: 'Corte de caja cerrado',
      showCloseButton: false,
      actions: [
        if (canSeeDetail)
          CascaButton(
            label: 'Ver detalle del turno',
            variant: CascaButtonVariant.text,
            onPressed: () => _showDetail(result.shiftId),
          ),
        CascaButton(label: 'Listo', onPressed: _close),
      ],
      child: CloseResultView(result: result),
    );
  }
}
