import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/auth/session_state.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/cash_registers/current_shift_repository.dart';
import 'package:casca_app/core/cash_registers/current_shift_model.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/cash_registers/close_shift_modal.dart';
import 'package:casca_app/core/cash_registers/cash_movement_modal.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/current_shift_activity.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/current_shift_cards.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/current_shift_skeleton.dart';
import 'package:casca_app/core/cash_registers/open_shift_modal.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/shift_notice_view.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/pending_sales_guard.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _wideBreakpoint = 900;
const double _compactBreakpoint = 640;
const double _contentMaxWidth = 1200;

class CurrentShiftPage extends ConsumerWidget {
  const CurrentShiftPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentShiftProvider);
    final session = ref.watch(authControllerProvider.select((s) => s.session));

    if (ref.watch(offlineModeProvider)) {
      return ShiftNoticeView(
        title: const ApiException(type: ApiErrorType.network).message,
        actions: [
          CascaButton(
            label: 'Reintentar',
            variant: CascaButtonVariant.secondary,
            onPressed: () => ref.read(salesSyncProvider.notifier).wake(),
          ),
        ],
      );
    }

    if (current.isLoading && (!current.hasValue || current.isReloading)) {
      return const CurrentShiftSkeleton();
    }

    final error = current.error;
    if (error != null && !current.isLoading) {
      return ShiftNoticeView(
        title: apiErrorMessage(
          error,
          'No fue posible obtener el turno actual.',
          forbidden: 'No tienes permiso para ver el turno de caja.',
        ),
        actions: [
          CascaButton(
            label: 'Reintentar',
            variant: CascaButtonVariant.secondary,
            onPressed: () => ref.invalidate(currentShiftProvider),
          ),
        ],
      );
    }

    return CascaRefresh(
      onRefresh: ref.read(currentShiftProvider.notifier).refresh,
      child: _content(context, ref, current.value, session),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    if (!await ensureConnection(context, ref) || !context.mounted) return;
    await showCascaModal<void>(
      context: context,
      size: CascaModalSize.sm,
      builder: (_) => const OpenShiftModal(),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    CurrentShiftModel? shift,
    SessionState? session,
  ) {
    final canOpen = session?.hasPermission('cashregister.open') ?? false;

    if (shift == null) {
      return ShiftNoticeView(
        title: 'No hay un turno activo',
        message: canOpen
            ? 'Abre un turno para registrar ventas y movimientos de efectivo.'
            : 'No tienes permiso para abrir un turno. Pide a un administrador que te lo habilite.',
        actions: [
          if (canOpen)
            CascaButton(
              label: 'Abrir turno',
              size: CascaButtonSize.lg,
              onPressed: () => _open(context, ref),
            ),
        ],
      );
    }

    return _OpenShift(
      shift: shift,
      canOperate: session?.hasPermission('cashregister.operate') ?? false,
      canClose: session?.hasPermission('cashregister.close') ?? false,
      canSeeActivity:
          session?.hasPermission('cashregister.shifts.view') ?? false,
      canSeeSales: session?.hasPermission('sale.view') ?? false,
    );
  }
}

class _OpenShift extends StatelessWidget {
  const _OpenShift({
    required this.shift,
    required this.canOperate,
    required this.canClose,
    required this.canSeeActivity,
    required this.canSeeSales,
  });

  final CurrentShiftModel shift;
  final bool canOperate;
  final bool canClose;
  final bool canSeeActivity;
  final bool canSeeSales;

  @override
  Widget build(BuildContext context) {
    final cash = CurrentCashCard(shift: shift);
    final sales = shift.isBlind
        ? null
        : CurrentSalesCard(summary: shift.summary);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pagePadding(context),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space5,
            children: [
              _Header(shift: shift, canOperate: canOperate, canClose: canClose),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < _wideBreakpoint) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CascaSpacing.space4,
                      children: [cash, ?sales],
                    );
                  }
                  if (sales == null) return cash;
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CascaSpacing.space4,
                      children: [
                        Expanded(child: cash),
                        Expanded(child: sales),
                      ],
                    ),
                  );
                },
              ),
              if (canSeeActivity)
                CurrentShiftActivity(
                  shiftId: shift.shiftId,
                  canSeeSales: canSeeSales,
                  showAmounts: !shift.isBlind,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.shift,
    required this.canOperate,
    required this.canClose,
  });

  final CurrentShiftModel shift;
  final bool canOperate;
  final bool canClose;

  Future<void> _close(BuildContext context, WidgetRef ref) async {
    if (!await ensureShiftCanClose(context, ref) || !context.mounted) return;
    await showCascaModal<void>(
      context: context,
      dismissible: false,
      builder: (_) => CloseShiftModal(shift: shift),
    );
  }

  Future<void> _move(BuildContext context, CashMovementType type) {
    return showCascaModal<void>(
      context: context,
      size: CascaModalSize.sm,
      builder: (_) => CashMovementModal(shiftId: shift.shiftId, type: type),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final title = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CascaSpacing.space1,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: CascaSpacing.space3,
          runSpacing: CascaSpacing.space1,
          children: [
            Text(shift.cashRegisterName, style: textTheme.headlineMedium),
            const CascaStatusChip(
              label: 'Turno abierto',
              tone: CascaChipTone.success,
            ),
          ],
        ),
        Text(
          'Desde ${formatDateTime(shift.openedAt)}',
          style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
        ),
      ],
    );
    final movements = [
      if (canOperate) ...[
        CascaButton(
          label: 'Ingresar',
          variant: CascaButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => _move(context, CashMovementType.deposit),
        ),
        CascaButton(
          label: 'Retirar',
          variant: CascaButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => _move(context, CashMovementType.withdrawal),
        ),
      ],
    ];
    final close = canClose
        ? CascaButton(
            label: 'Corte de caja',
            fullWidth: true,
            onPressed: () => _close(context, ref),
          )
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _compactBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space3,
            children: [
              title,
              ?close,
              if (movements.isNotEmpty)
                Row(
                  spacing: CascaSpacing.space3,
                  children: [
                    for (final button in movements) Expanded(child: button),
                  ],
                ),
            ],
          );
        }
        return Row(
          spacing: CascaSpacing.space3,
          children: [
            Expanded(child: title),
            for (final button in [...movements, ?close])
              IntrinsicWidth(child: button),
          ],
        );
      },
    );
  }
}
