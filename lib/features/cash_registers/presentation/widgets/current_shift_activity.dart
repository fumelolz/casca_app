import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/cash_registers/presentation/providers/current_shift_providers.dart';
import 'package:casca_app/features/cash_registers/presentation/providers/shift_providers.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/shift_detail_tables.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _skeletonHeight = 140;

class CurrentShiftActivity extends ConsumerWidget {
  const CurrentShiftActivity({
    super.key,
    required this.shiftId,
    required this.canSeeSales,
    this.showAmounts = true,
  });

  final String shiftId;
  final bool canSeeSales;
  final bool showAmounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(currentShiftProvider, (previous, next) {
      if (!next.isLoading) ref.invalidate(shiftDetailProvider(shiftId));
    });
    final state = ref.watch(shiftDetailProvider(shiftId));
    final pages = ref.watch(shiftDetailPagesProvider(shiftId));
    final controller = ref.read(shiftDetailPagesProvider(shiftId).notifier);
    final detail = state.value;
    final error = state.error;

    if (detail == null) {
      if (error == null || state.isLoading) {
        return const CascaSkeleton(height: _skeletonHeight);
      }
      return Column(
        spacing: CascaSpacing.space3,
        children: [
          Text(
            apiErrorMessage(
              error,
              'No fue posible obtener las ventas y movimientos del turno.',
            ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.casca.danger),
          ),
          CascaButton(
            label: 'Reintentar',
            variant: CascaButtonVariant.secondary,
            onPressed: () => ref.invalidate(shiftDetailProvider(shiftId)),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space5,
      children: [
        ShiftSalesTable(
          title: 'Ventas registradas',
          showAmounts: showAmounts,
          sales: detail.sales.items,
          page: pages.sales,
          totalItems: detail.sales.totalCount,
          loading: state.isLoading,
          onPageChanged: controller.setSales,
          onSaleTap: canSeeSales
              ? (sale) => context.go(AppRoutes.saleDetailFor(sale.id))
              : null,
        ),
        ShiftMovementsTable(
          movements: detail.movements.items,
          page: pages.movements,
          totalItems: detail.movements.totalCount,
          loading: state.isLoading,
          onPageChanged: controller.setMovements,
        ),
      ],
    );
  }
}
