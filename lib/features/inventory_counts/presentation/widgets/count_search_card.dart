import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/inventory_counts/data/models/countable_product_model.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_editor_provider.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_list_providers.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_add_product.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class CountSearchCard extends ConsumerStatefulWidget {
  const CountSearchCard({
    super.key,
    required this.countId,
    required this.onExisting,
  });

  final String countId;
  final ValueChanged<String> onExisting;

  @override
  ConsumerState<CountSearchCard> createState() => _CountSearchCardState();
}

class _CountSearchCardState extends ConsumerState<CountSearchCard> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  String? _message;

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    ref.read(countSearchProvider.notifier).setText('');
  }

  Future<void> _pick(CountableProductModel product) async {
    final items = ref
        .read(countEditorProvider(widget.countId))
        .count
        .value
        ?.items;
    if (items?.any((item) => item.key == product.key) ?? false) {
      _clear();
      widget.onExisting(product.key);
      return;
    }
    final outcome = await addProductToCount(ref, widget.countId, product);
    if (!mounted) return;
    if (outcome.added) {
      _clear();
      _focus.requestFocus();
    }
    setState(() => _message = outcome.added ? null : outcome.message);
  }

  Future<void> _submit(String text) async {
    if (text.trim().isEmpty) return;
    final found = await findCountableByCode(ref, text);
    if (!mounted) return;
    final first = ref.read(countSearchProvider).results.value?.firstOrNull;
    final product = found.product ?? first;
    if (product == null) {
      setState(() => _message = found.error);
      return;
    }
    await _pick(product);
  }

  Future<void> _scan() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (_) => CountScanner(countId: widget.countId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final search = ref.watch(countSearchProvider);
    final busy = ref.watch(
      countEditorProvider(widget.countId).select((s) => s.busy),
    );
    final canScan = ref.watch(barcodeCameraProvider) != null;
    final message = _message;
    final error = search.results.error;

    return CascaCard(
      title: 'Agregar productos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          CascaInput(
            controller: _search,
            focusNode: _focus,
            hintText: 'Buscar producto o escanear código',
            iconStart: CascaIcons.magnifyingGlass,
            clearable: true,
            textInputAction: TextInputAction.search,
            onChanged: (text) {
              if (_message != null) setState(() => _message = null);
              ref.read(countSearchProvider.notifier).setText(text);
            },
            onFieldSubmitted: _submit,
            action: canScan
                ? CascaInputButton(
                    label: 'Escanear código de barras',
                    icon: CascaIcons.barcode,
                    onPressed: _scan,
                  )
                : null,
          ),
          if (message != null)
            Text(
              message,
              style: textTheme.bodySmall?.copyWith(color: colors.danger),
            ),
          if (search.text.isNotEmpty)
            if (search.results.isLoading)
              const CascaSkeleton(height: CascaSpacing.space8)
            else if (error != null)
              Text(
                apiErrorMessage(error, 'No fue posible buscar productos.'),
                style: textTheme.bodySmall?.copyWith(color: colors.danger),
              )
            else if (search.results.requireValue.isEmpty)
              Text(
                'No se encontraron productos con esa búsqueda.',
                style: textTheme.bodySmall,
              )
            else
              Column(
                children: [
                  for (final (index, product)
                      in search.results.requireValue.indexed) ...[
                    if (index > 0) Divider(height: 1, color: colors.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: CascaSpacing.space2,
                      ),
                      child: Row(
                        spacing: CascaSpacing.space3,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.displayName,
                                  style: textTheme.bodyMedium,
                                ),
                                if (product.sku.isNotEmpty)
                                  Text(product.sku, style: textTheme.bodySmall),
                              ],
                            ),
                          ),
                          CascaButton(
                            label: 'Agregar',
                            variant: CascaButtonVariant.secondary,
                            onPressed: busy ? null : () => _pick(product),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
        ],
      ),
    );
  }
}
