import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/utils/scan_rules.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/data/quote_repository.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_editor_provider.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _thumbnailSize = 48;
const int _maxCodeLength = 50;
const int _notFoundStatus = 404;
const String _combosMessage = 'Los combos todavía no se pueden cotizar.';
const String _requiredOptionsMessage =
    'Este producto tiene opciones obligatorias y no se puede cotizar.';

class QuoteProductSearch extends ConsumerStatefulWidget {
  const QuoteProductSearch({super.key, required this.target});

  final QuoteEditorTarget target;

  @override
  ConsumerState<QuoteProductSearch> createState() => _QuoteProductSearchState();
}

class _QuoteProductSearchState extends ConsumerState<QuoteProductSearch> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  String? _message;

  @override
  void initState() {
    super.initState();
    _search.addListener(_changed);
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    ref.read(quoteSearchProvider.notifier).setText(_search.text);
    if (_message != null) setState(() => _message = null);
  }

  bool _add(QuoteProductModel product) {
    if (product.isCombo) {
      setState(() => _message = _combosMessage);
      return false;
    }
    if (product.requiresOptions) {
      setState(() => _message = _requiredOptionsMessage);
      return false;
    }
    ref.read(quoteEditorProvider(widget.target).notifier).add(product);
    return true;
  }

  Future<void> _submit(String text) async {
    final code = normalizeScannedCode(text);
    if (code.isEmpty) return;
    final QuoteProductModel product;
    try {
      product = await ref.read(quoteRepositoryProvider).findByCode(code);
    } catch (error) {
      if (!mounted) return;
      final first = ref.read(quoteSearchProvider).results.value?.firstOrNull;
      final notFound =
          error is ApiException && error.statusCode == _notFoundStatus;
      if (notFound && first != null) {
        if (_add(first)) _search.clear();
        return;
      }
      setState(
        () => _message = notFound
            ? 'No hay un producto con el código $code.'
            : apiErrorMessage(error, 'No fue posible buscar el código.'),
      );
      return;
    }
    if (!mounted) return;
    if (_add(product)) _search.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final search = ref.watch(quoteSearchProvider);
    final lines = ref.watch(
      quoteEditorProvider(widget.target).select((s) => s.lines),
    );
    final quantities = {for (final line in lines) line.key: line.quantity};
    final results = search.results;
    final error = results.error;
    final message = _message;

    return CascaCard(
      title: 'Agregar productos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          CascaInput(
            controller: _search,
            focusNode: _focus,
            hintText: 'Escanea un código o busca por nombre o SKU',
            iconStart: CascaIcons.magnifyingGlass,
            clearable: true,
            textInputAction: TextInputAction.search,
            onFieldSubmitted: _submit,
            action: cascaScanButton(
              context,
              ref,
              controller: _search,
              maxLength: _maxCodeLength,
            ),
          ),
          if (message != null)
            Text(
              message,
              style: textTheme.bodySmall?.copyWith(color: colors.danger),
            ),
          if (search.text.isNotEmpty)
            if (results.isLoading)
              const CascaSkeleton(height: _thumbnailSize)
            else if (error != null)
              Text(
                apiErrorMessage(error, 'No fue posible buscar productos.'),
                style: textTheme.bodySmall?.copyWith(color: colors.danger),
              )
            else if (results.requireValue.isEmpty)
              Text('No se encontraron productos.', style: textTheme.bodySmall)
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: CascaRadius.md,
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  children: [
                    for (final (index, product)
                        in results.requireValue.indexed) ...[
                      if (index > 0) Divider(height: 1, color: colors.border),
                      _ProductRow(
                        product: product,
                        quantity: quantities[product.key],
                        onTap: () => _add(product),
                      ),
                    ],
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.quantity,
    required this.onTap,
  });

  final QuoteProductModel product;
  final double? quantity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final added = quantity;

    return Semantics(
      button: true,
      label: 'Agregar ${product.displayName}',
      child: InkWell(
        onTap: onTap,
        borderRadius: CascaRadius.md,
        child: Padding(
          padding: const EdgeInsets.all(CascaSpacing.space2),
          child: Row(
            spacing: CascaSpacing.space3,
            children: [
              ClipRRect(
                borderRadius: CascaRadius.sm,
                child: ColoredBox(
                  color: colors.backgroundHover,
                  child: SizedBox.square(
                    dimension: _thumbnailSize,
                    child: CascaRemoteImage(paths: product.thumbnailPaths),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium,
                    ),
                    if (product.sku.isNotEmpty)
                      Text(product.sku, style: textTheme.bodySmall),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: CascaSpacing.space1,
                children: [
                  Text(
                    formatMoney(product.price),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: CascaFontWeight.semibold,
                    ),
                  ),
                  if (added != null)
                    CascaStatusChip(
                      label: '× ${formatQuantity(added)}',
                      tone: CascaChipTone.info,
                    ),
                ],
              ),
              CascaIcon(
                CascaIcons.plus,
                size: CascaSpacing.space4,
                color: colors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
