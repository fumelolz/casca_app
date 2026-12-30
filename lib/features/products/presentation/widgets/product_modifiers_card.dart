import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/features/products/presentation/providers/modifier_group_providers.dart';
import 'package:casca_app/features/products/presentation/widgets/modifier_group_modal.dart';
import 'package:casca_app/features/products/presentation/widgets/move_button.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_icon_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProductModifiersCard extends ConsumerWidget {
  const ProductModifiersCard({
    super.key,
    required this.groupIds,
    required this.onChanged,
  });

  final List<String> groupIds;
  final ValueChanged<List<String>> onChanged;

  Future<void> _create(BuildContext context) async {
    final group = await showCascaModal<ModifierGroupModel>(
      context: context,
      dismissible: false,
      builder: (_) => const ModifierGroupModal(),
    );
    if (group != null && context.mounted) onChanged([...groupIds, group.id]);
  }

  void _move(int index, int offset) {
    final ids = [...groupIds];
    ids.insert(index + offset, ids.removeAt(index));
    onChanged(ids);
  }

  Widget _group(BuildContext context, int index, ModifierGroupModel group) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(
      color: context.casca.textSecondary,
    );
    final selection = selectionLabel(group.minSelections, group.maxSelections);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(group.internalName, style: textTheme.titleSmall),
              if (group.hasInternalName)
                Text('En la venta: ${group.name}', style: muted),
              Text(
                group.isActive ? selection : '$selection · Inactivo',
                style: muted,
              ),
              Text(modifierNames(group), style: muted),
            ],
          ),
        ),
        MoveButton(
          label: 'Subir ${group.internalName}',
          up: true,
          onPressed: index == 0 ? null : () => _move(index, -1),
        ),
        MoveButton(
          label: 'Bajar ${group.internalName}',
          up: false,
          onPressed: index == groupIds.length - 1
              ? null
              : () => _move(index, 1),
        ),
        CascaIconButton(
          icon: CascaIcons.trash,
          label: 'Quitar ${group.internalName}',
          onPressed: () => onChanged([
            for (final id in groupIds)
              if (id != group.id) id,
          ]),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.textSecondary);
    final state = ref.watch(modifierGroupsProvider);
    final groups = state.value ?? const <ModifierGroupModel>[];
    final byId = {for (final group in groups) group.id: group};
    final available = [
      for (final group in groups)
        if (group.isActive && !groupIds.contains(group.id)) group,
    ];
    final error = state.error;
    final canCreate = ref.watch(
      authControllerProvider.select(
        (auth) => auth.session?.hasPermission('product.create') ?? false,
      ),
    );

    return CascaCard(
      title: 'Opciones y extras',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          Text(
            'Lo que se elige al vender este producto, en este orden.',
            style: muted,
          ),
          if (error != null) ...[
            Text(
              apiErrorMessage(error, 'No fue posible obtener las opciones.'),
              style: muted?.copyWith(color: colors.danger),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: CascaButton(
                label: 'Reintentar',
                variant: CascaButtonVariant.secondary,
                onPressed: () => ref.invalidate(modifierGroupsProvider),
              ),
            ),
          ] else if (state.isLoading && !state.hasValue)
            const CascaSkeleton(height: CascaSpacing.space8),
          for (final (index, id) in groupIds.indexed)
            if (byId[id] case final group?) _group(context, index, group),
          if (available.isNotEmpty)
            CascaSelect<String>(
              options: [
                for (final group in available)
                  CascaSelectOption(value: group.id, label: group.internalName),
              ],
              value: null,
              hintText: 'Agregar un grupo de opciones',
              onChanged: (id) => onChanged([...groupIds, id]),
            )
          else if (state.hasValue && groups.isEmpty)
            Text('Aún no tienes grupos de opciones.', style: muted),
          if (canCreate)
            Align(
              alignment: Alignment.centerLeft,
              child: CascaButton(
                label: 'Crear grupo',
                variant: CascaButtonVariant.secondary,
                onPressed: () => _create(context),
              ),
            ),
        ],
      ),
    );
  }
}
