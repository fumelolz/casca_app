import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/products/data/models/product_detail_model.dart';
import 'package:casca_app/features/products/presentation/providers/product_detail_providers.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProductArchiveModal extends ConsumerWidget {
  const ProductArchiveModal({super.key, required this.product});

  final ProductDetailModel product;

  bool get _archive => !product.isArchived;

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final changed = await ref
        .read(productArchiveControllerProvider.notifier)
        .change(product.id, product.version, archive: _archive);
    if (changed && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(productArchiveControllerProvider);
    final error = state.error;
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return CascaModal(
      title: _archive
          ? '¿Archivar ${product.name}?'
          : '¿Restaurar ${product.name}?',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: state.isLoading
              ? null
              : () => Navigator.of(context).pop(false),
        ),
        CascaButton(
          label: _archive ? 'Archivar' : 'Restaurar',
          loading: state.isLoading,
          onPressed: () => _confirm(context, ref),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _archive
                ? 'Dejará de aparecer en el punto de venta, la lista de productos y el catálogo en línea. Conserva su historial y puedes restaurarlo cuando quieras.'
                : 'Volverá a estar activo en el punto de venta y la lista de productos.',
            style: textTheme.bodyMedium,
          ),
          if (error != null) ...[
            const SizedBox(height: CascaSpacing.space4),
            Text(
              apiErrorMessage(
                error,
                _archive
                    ? 'No fue posible archivar el producto.'
                    : 'No fue posible restaurar el producto.',
                forbidden: 'No tienes permiso para archivar productos.',
              ),
              style: textTheme.bodyMedium?.copyWith(color: colors.danger),
            ),
          ],
        ],
      ),
    );
  }
}
