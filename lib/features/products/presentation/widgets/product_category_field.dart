import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/features/products/data/models/category_model.dart';
import 'package:casca_app/features/products/presentation/providers/product_form_provider.dart';
import 'package:casca_app/features/products/presentation/widgets/category_form_modal.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const String _newCategoryValue = '';

class ProductCategoryField extends ConsumerStatefulWidget {
  const ProductCategoryField({
    super.key,
    required this.value,
    required this.onChanged,
    this.currentId,
    this.currentName,
    this.missing = false,
  });

  final String? value;
  final ValueChanged<String> onChanged;
  final String? currentId;
  final String? currentName;
  final bool missing;

  @override
  ConsumerState<ProductCategoryField> createState() =>
      _ProductCategoryFieldState();
}

class _ProductCategoryFieldState extends ConsumerState<ProductCategoryField> {
  CategoryModel? _added;

  Future<void> _add() async {
    final created = await showCascaModal<CategoryModel>(
      context: context,
      builder: (_) => const CategoryFormModal(),
    );
    if (created == null || !mounted) return;
    ref.invalidate(productCategoryOptionsProvider);
    setState(() => _added = created);
    widget.onChanged(created.id);
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(productCategoryOptionsProvider);
    final listed = options.value ?? const <CategoryModel>[];
    final added = _added;
    final categories = [
      if (added != null && !listed.any((category) => category.id == added.id))
        added,
      ...listed,
    ];
    final canAdd = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission('category.create') ?? false,
      ),
    );
    final errorStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.casca.danger);
    final currentId = widget.currentId;

    return CascaField(
      label: 'Categoría',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (options.isLoading && !options.hasValue)
            const CascaSkeleton(height: CascaSpacing.space8)
          else
            CascaSelect<String>(
              options: [
                if (canAdd)
                  const CascaSelectOption(
                    value: _newCategoryValue,
                    label: 'Agregar categoría',
                    icon: CascaIcons.plus,
                  ),
                if (currentId != null &&
                    !categories.any((category) => category.id == currentId))
                  CascaSelectOption(
                    value: currentId,
                    label: widget.currentName ?? 'Categoría actual',
                  ),
                for (final category in categories)
                  CascaSelectOption(
                    value: category.id,
                    label: category.parentCategoryName == null
                        ? category.name
                        : '${category.parentCategoryName} › ${category.name}',
                  ),
              ],
              value: widget.value,
              hintText: 'Selecciona una categoría',
              onChanged: (id) =>
                  id == _newCategoryValue ? _add() : widget.onChanged(id),
            ),
          if (widget.missing)
            Text('Selecciona una categoría', style: errorStyle),
          if (options.hasError)
            Text('No fue posible cargar las categorías.', style: errorStyle),
        ],
      ),
    );
  }
}
