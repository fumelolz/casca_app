import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_list_providers.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_widgets.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/start_count_modal.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _wideBreakpoint = 820;
const String _emptyValue = '—';

CascaTableColumn<InventoryCountModel> _text(
  String id,
  String header,
  String Function(InventoryCountModel count) value,
) {
  return CascaTableColumn(
    id: id,
    header: header,
    flex: 3,
    cellBuilder: (context, count) =>
        Text(value(count), style: Theme.of(context).textTheme.bodyMedium),
  );
}

final _statusColumn = CascaTableColumn<InventoryCountModel>(
  id: 'status',
  header: 'Estado',
  flex: 2,
  showOnCompact: true,
  cellBuilder: (context, count) => CountStatusChip(count.status),
);

final _wideColumns = <CascaTableColumn<InventoryCountModel>>[
  _text('started', 'Inicio', (count) => formatDateTime(count.startedAt)),
  _text(
    'startedBy',
    'Iniciado por',
    (count) => count.startedByName ?? _emptyValue,
  ),
  _statusColumn,
  _text('completed', 'Cierre', (count) {
    final date = count.completedAt;
    return date == null ? _emptyValue : formatDateTime(date);
  }),
  _text(
    'closedBy',
    'Cerrado por',
    (count) => count.closedByName ?? _emptyValue,
  ),
];

final _compactColumns = <CascaTableColumn<InventoryCountModel>>[
  CascaTableColumn(
    id: 'started',
    header: 'Conteo',
    flex: 3,
    showOnCompact: true,
    cellBuilder: (context, count) => CascaTableTwoLineCell(
      title: formatDateTime(count.startedAt),
      subtitle: count.startedByName ?? _emptyValue,
    ),
  ),
  _statusColumn,
];

class InventoryCountListPage extends ConsumerWidget {
  const InventoryCountListPage({super.key});

  Future<void> _start(BuildContext context) async {
    final id = await showCascaModal<String>(
      context: context,
      builder: (_) => const StartCountModal(),
    );
    if (id != null && context.mounted) {
      context.go(AppRoutes.inventoryCountFor(id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(inventoryCountListProvider);
    final page = counts.value;
    final error = counts.error;
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    final canCreate = session?.hasPermission('inventory.update') ?? false;
    final canReview = session?.hasPermission('inventory.review') ?? false;
    final hasInProgress =
        page?.items.any(
          (count) => count.status == InventoryCountStatus.inProgress,
        ) ??
        false;

    return CascaRefresh(
      onRefresh: ref.read(inventoryCountListProvider.notifier).refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space5,
          children: [
            CascaPageHeader(
              title: 'Conteos de inventario',
              subtitle:
                  'Cuenta tus existencias físicas y ajusta el inventario con las '
                  'diferencias.',
              action: canCreate
                  ? CascaButton(
                      label: 'Iniciar conteo',
                      onPressed: () => _start(context),
                    )
                  : null,
            ),
            if (hasInProgress)
              CountNotice(
                canReview
                    ? 'Hay un conteo en progreso. Ábrelo para continuar, '
                          'completarlo o cancelarlo.'
                    : 'Hay un conteo en progreso. Ábrelo para ayudar a contar.',
              ),
            LayoutBuilder(
              builder: (context, constraints) => CascaTable<InventoryCountModel>(
                columns: constraints.maxWidth >= _wideBreakpoint
                    ? _wideColumns
                    : _compactColumns,
                rows: page?.items ?? const [],
                rowKey: (count) => count.id,
                loading: counts.isLoading,
                errorMessage: error == null || counts.isLoading
                    ? null
                    : apiErrorMessage(
                        error,
                        'No fue posible obtener los conteos de inventario.',
                        forbidden:
                            'No tienes permiso para ver los conteos de '
                            'inventario.',
                      ),
                onRetry: () => ref.invalidate(inventoryCountListProvider),
                emptyTitle: 'Aún no hay conteos.',
                emptyMessage:
                    'Inicia un conteo para comparar tus existencias físicas '
                    'contra el sistema.',
                onRowTap: (count) =>
                    context.go(AppRoutes.inventoryCountFor(count.id)),
                page: ref.watch(inventoryCountPageProvider),
                pageSize: inventoryCountPageSize,
                totalItems: page?.totalCount,
                onPageChanged: ref
                    .read(inventoryCountPageProvider.notifier)
                    .setPage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
