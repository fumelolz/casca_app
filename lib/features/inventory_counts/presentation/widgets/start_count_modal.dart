import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/inventory_counts/data/models/countable_product_model.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_list_providers.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_widgets.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const String _wholeStore = '';

class StartCountModal extends ConsumerStatefulWidget {
  const StartCountModal({super.key});

  @override
  ConsumerState<StartCountModal> createState() => _StartCountModalState();
}

class _StartCountModalState extends ConsumerState<StartCountModal> {
  bool _blind = false;
  String _categoryId = _wholeStore;

  Future<void> _start() async {
    final id = await ref
        .read(startCountProvider.notifier)
        .start(
          isBlind: _blind,
          categoryId: _categoryId == _wholeStore ? null : _categoryId,
        );
    if (id != null && mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(startCountProvider);
    final categories =
        ref.watch(countCategoriesProvider).value ??
        const <CountCategoryModel>[];
    final starting = action.isLoading;
    final error = action.error;

    return CascaModal(
      title: 'Iniciar conteo',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: starting ? null : () => Navigator.of(context).pop(),
        ),
        CascaButton(
          label: 'Iniciar conteo',
          loading: starting,
          onPressed: _start,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Text(
            'Cuenta tus existencias físicas. Al completar, el inventario se '
            'ajusta con las diferencias.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          CountOption(
            title: 'Conteo ciego',
            description:
                'Quien cuenta no ve la existencia del sistema. Las diferencias '
                'se muestran hasta que revisas y completas el conteo. No se '
                'puede cambiar después de iniciarlo.',
            value: _blind,
            onChanged: starting
                ? null
                : (value) => setState(() => _blind = value),
          ),
          if (categories.isNotEmpty)
            CountField(
              label: 'Alcance',
              hint:
                  'Con una categoría, lo no contado solo afecta a esa '
                  'categoría y sus subcategorías.',
              child: CascaSelect<String>(
                value: _categoryId,
                enabled: !starting,
                options: [
                  const CascaSelectOption(
                    value: _wholeStore,
                    label: 'Toda la sucursal',
                  ),
                  for (final category in categories)
                    CascaSelectOption(
                      value: category.id,
                      label: category.label,
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            ),
          if (error != null)
            CountNotice(
              apiErrorMessage(
                error,
                'No fue posible iniciar el conteo.',
                forbidden:
                    'No tienes permiso para iniciar conteos de inventario.',
              ),
              tone: CascaChipTone.danger,
            ),
        ],
      ),
    );
  }
}
