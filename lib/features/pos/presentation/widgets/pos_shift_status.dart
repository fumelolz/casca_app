import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/cash_registers/cash_movement_modal.dart';
import 'package:casca_app/core/cash_registers/close_shift_modal.dart';
import 'package:casca_app/core/cash_registers/current_shift_model.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/cash_registers/current_shift_repository.dart';
import 'package:casca_app/core/cash_registers/open_shift_modal.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/sync/pending_sales_guard.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_offline_status.dart';
import 'package:casca_app/shared/ui/casca_action_menu.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _dotSize = 8;
const double _menuSize = 32;

class PosShiftStatus extends StatelessWidget {
  const PosShiftStatus({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_ShiftStatus(), PosOfflineStatus()],
    );
  }
}

class _ShiftStatus extends ConsumerWidget {
  const _ShiftStatus();

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    if (!await ensureConnection(context, ref) || !context.mounted) return;
    await showCascaModal<void>(
      context: context,
      size: CascaModalSize.sm,
      builder: (_) => const OpenShiftModal(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(currentShiftProvider);
    final canOpen = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission('cashregister.open') ?? false,
      ),
    );

    if (shift.isLoading && !shift.hasValue) {
      return const _ShiftCard(
        icon: CascaIcons.cashRegister,
        title: 'Turno de caja',
        subtitle: 'Consultando turno...',
      );
    }

    if (shift.hasError) {
      return _ShiftCard(
        icon: CascaIcons.cashRegister,
        title: 'Turno de caja',
        subtitle: 'No fue posible verificar el turno de caja.',
        footer: CascaButton(
          label: 'Reintentar',
          variant: CascaButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => ref.invalidate(currentShiftProvider),
        ),
      );
    }

    final current = shift.value;
    if (current != null) return _OpenShiftCard(shift: current);

    return _ShiftCard(
      icon: CascaIcons.wallet,
      title: 'Caja cerrada',
      subtitle: canOpen
          ? 'Sin turno activo'
          : 'Pide a un administrador que te permita abrir un turno.',
      trailing: const _Dot(open: false),
      footer: canOpen
          ? CascaButton(
              label: 'Abrir turno',
              fullWidth: true,
              onPressed: () => _open(context, ref),
            )
          : null,
    );
  }
}

class _OpenShiftCard extends ConsumerWidget {
  const _OpenShiftCard({required this.shift});

  final CurrentShiftModel shift;

  Future<void> _move(
    BuildContext context,
    WidgetRef ref,
    CashMovementType type,
  ) async {
    if (!await ensureConnection(context, ref) || !context.mounted) return;
    await showCascaModal<void>(
      context: context,
      size: CascaModalSize.sm,
      builder: (_) => CashMovementModal(shiftId: shift.shiftId, type: type),
    );
  }

  Future<void> _close(BuildContext context, WidgetRef ref) async {
    if (!await ensureShiftCanClose(context, ref) || !context.mounted) return;
    await showCascaModal<void>(
      context: context,
      dismissible: false,
      builder: (_) => CloseShiftModal(shift: shift),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    final canOperate = session?.hasPermission('cashregister.operate') ?? false;
    final canClose = session?.hasPermission('cashregister.close') ?? false;
    final openedAt = shift.openedAt.toLocal();
    final time =
        '${openedAt.hour.toString().padLeft(2, '0')}:'
        '${openedAt.minute.toString().padLeft(2, '0')}';

    return _ShiftCard(
      leading: const _Dot(open: true),
      title: shift.cashRegisterName,
      subtitle: 'Turno abierto · $time',
      trailing: CascaActionMenu(
        semanticLabel: 'Acciones del turno',
        sections: [
          if (canOperate)
            CascaActionMenuSection(
              items: [
                CascaActionMenuItem(
                  id: 'deposit',
                  label: 'Ingresar dinero',
                  icon: CascaIcons.plus,
                  onSelected: () =>
                      _move(context, ref, CashMovementType.deposit),
                ),
                CascaActionMenuItem(
                  id: 'withdrawal',
                  label: 'Retirar dinero',
                  icon: CascaIcons.minus,
                  onSelected: () =>
                      _move(context, ref, CashMovementType.withdrawal),
                ),
              ],
            ),
          CascaActionMenuSection(
            items: [
              CascaActionMenuItem(
                id: 'detail',
                label: 'Ver turno',
                icon: CascaIcons.eye,
                onSelected: () => context.go(AppRoutes.currentShift),
              ),
              if (canClose)
                CascaActionMenuItem(
                  id: 'close',
                  label: 'Corte de caja',
                  icon: CascaIcons.lock,
                  danger: true,
                  onSelected: () => _close(context, ref),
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
              color: colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({
    required this.title,
    required this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.footer,
  });

  final String title;
  final String subtitle;
  final String? icon;
  final Widget? leading;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final iconPath = icon;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: CascaRadius.lg,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Row(
            spacing: CascaSpacing.space3,
            children: [
              ?leading,
              if (iconPath != null)
                CascaIcon(
                  iconPath,
                  size: CascaSpacing.space5,
                  color: colors.textSecondary,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: CascaSpacing.space1,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          ?footer,
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    return Container(
      width: _dotSize,
      height: _dotSize,
      decoration: BoxDecoration(
        color: open ? colors.success : colors.textMuted,
        shape: BoxShape.circle,
      ),
    );
  }
}
