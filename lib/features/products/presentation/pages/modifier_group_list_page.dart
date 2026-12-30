import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/features/products/presentation/providers/modifier_group_providers.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

CascaTableColumn<ModifierGroupModel> _textColumn(
  String id,
  String header,
  String Function(ModifierGroupModel group) text, {
  int flex = 2,
}) {
  return CascaTableColumn(
    id: id,
    header: header,
    flex: flex,
    cellBuilder: (context, group) => Text(
      text(group),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}

final _columns = <CascaTableColumn<ModifierGroupModel>>[
  CascaTableColumn(
    id: 'name',
    header: 'Nombre',
    flex: 3,
    showOnCompact: true,
    cellBuilder: (context, group) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(group.internalName, style: Theme.of(context).textTheme.bodyMedium),
        if (group.hasInternalName)
          Text(
            'En la venta: ${group.name}',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.casca.textSecondary),
          ),
        Text(
          selectionLabel(group.minSelections, group.maxSelections),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.casca.textSecondary),
        ),
      ],
    ),
  ),
  _textColumn('modifiers', 'Opciones', modifierNames, flex: 4),
  _textColumn('products', 'Productos', (group) => '${group.productCount}'),
  _textColumn(
    'status',
    'Estado',
    (group) => group.isActive ? 'Activo' : 'Inactivo',
  ),
];

class ModifierGroupListPage extends ConsumerWidget {
  const ModifierGroupListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(modifierGroupsProvider);
    final error = groups.error;
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    final canCreate = session?.hasPermission('product.create') ?? false;
    final canUpdate = session?.hasPermission('product.update') ?? false;

    return CascaRefresh(
      onRefresh: ref.read(modifierGroupsProvider.notifier).refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CascaPageHeader(
              title: 'Opciones y extras',
              subtitle: 'Lo que el cliente elige al pedir: término, salsas, ingredientes extra.',
              action: canCreate
                  ? CascaButton(
                      label: 'Agregar opciones',
                      onPressed: () => context.go(AppRoutes.modifierGroupNew),
                    )
                  : null,
            ),
            const SizedBox(height: CascaSpacing.space5),
            CascaTable<ModifierGroupModel>(
              columns: _columns,
              rows: groups.value ?? const [],
              rowKey: (group) => group.id,
              loading: groups.isLoading,
              errorMessage: error == null || groups.hasValue
                  ? null
                  : apiErrorMessage(
                      error,
                      'No fue posible obtener las opciones.',
                      forbidden: 'No tienes permiso para ver las opciones.',
                    ),
              onRetry: () => ref.invalidate(modifierGroupsProvider),
              emptyTitle: 'Aún no tienes opciones.',
              emptyMessage:
                  'Por ejemplo: «Salsas» con catsup, mostaza y habanero.',
              onRowTap: canUpdate
                  ? (group) =>
                        context.go(AppRoutes.modifierGroupEditFor(group.id))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
