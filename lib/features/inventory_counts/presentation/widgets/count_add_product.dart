import 'dart:async';

import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/utils/scan_rules.dart';
import 'package:casca_app/features/inventory_counts/data/inventory_count_repository.dart';
import 'package:casca_app/features/inventory_counts/data/models/countable_product_model.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_editor_provider.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const Duration countRepeatDelay = Duration(seconds: 2);
const int _notFoundStatus = 404;

class CountAddOutcome {
  const CountAddOutcome(this.message, {this.added = false});

  final String message;
  final bool added;
}

Future<CountAddOutcome> addProductToCount(
  WidgetRef ref,
  String countId,
  CountableProductModel product,
) async {
  if (!product.affectsInventory) {
    return CountAddOutcome('${product.displayName} no lleva inventario.');
  }
  final provider = countEditorProvider(countId);
  final added = await ref
      .read(provider.notifier)
      .addProduct(product.productId, product.productVariantId);
  if (added) {
    return CountAddOutcome('Se contó ${product.displayName}', added: true);
  }
  return CountAddOutcome(
    ref.context.mounted
        ? ref.read(provider).error ?? 'No fue posible registrar el producto.'
        : 'No fue posible registrar el producto.',
  );
}

Future<({CountableProductModel? product, String? error})> findCountableByCode(
  WidgetRef ref,
  String raw,
) async {
  final code = normalizeScannedCode(raw);
  try {
    final product = await ref
        .read(inventoryCountRepositoryProvider)
        .findByCode(code);
    return (product: product, error: null);
  } catch (error) {
    final notFound =
        error is ApiException && error.statusCode == _notFoundStatus;
    return (
      product: null,
      error: notFound
          ? 'No hay un producto con el código $code.'
          : apiErrorMessage(error, 'No fue posible buscar el código.'),
    );
  }
}

class CountScanner extends ConsumerStatefulWidget {
  const CountScanner({super.key, required this.countId});

  final String countId;

  @override
  ConsumerState<CountScanner> createState() => _CountScannerState();
}

class _CountScannerState extends ConsumerState<CountScanner> {
  Timer? _repeatTimer;
  String? _lastCode;
  bool _busy = false;
  CountAddOutcome? _outcome;

  Future<void> _detected(String code) async {
    if (_busy || code == _lastCode) return;
    _busy = true;
    _lastCode = code;
    _repeatTimer?.cancel();

    final found = await findCountableByCode(ref, code);
    if (!mounted) return;
    final product = found.product;
    final outcome = product == null
        ? CountAddOutcome(found.error!)
        : await addProductToCount(ref, widget.countId, product);
    if (!mounted) return;
    _busy = false;
    _repeatTimer = Timer(countRepeatDelay, () => _lastCode = null);
    if (outcome.added) {
      unawaited(HapticFeedback.mediumImpact());
      unawaited(SystemSound.play(SystemSoundType.click));
    }
    setState(() => _outcome = outcome);
  }

  @override
  void dispose() {
    _repeatTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final camera = ref.watch(barcodeCameraProvider);
    final count = ref.watch(
      countEditorProvider(widget.countId)
          .select((s) => s.count.value?.items.length ?? 0),
    );
    final outcome = _outcome;

    return Dialog.fullscreen(
      backgroundColor: colors.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              child: Text(
                'Cada lectura suma una pieza',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium,
              ),
            ),
            Expanded(child: camera?.call(_detected) ?? const SizedBox.shrink()),
            Padding(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CascaSpacing.space3,
                children: [
                  if (outcome != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        outcome.message,
                        textAlign: TextAlign.center,
                        style: textTheme.titleSmall?.copyWith(
                          color: outcome.added ? colors.success : colors.danger,
                        ),
                      ),
                    ),
                  Text(
                    '$count ${count == 1 ? 'producto contado' : 'productos contados'}',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  CascaButton(
                    label: 'Listo',
                    size: CascaButtonSize.lg,
                    fullWidth: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
