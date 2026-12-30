import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/data/models/sale_model.dart';
import 'package:casca_app/features/pos/data/pos_repository.dart';
import 'package:casca_app/features/pos/data/saved_catalog_repository.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/combo_rules.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/domain/sale_request.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CartState {
  const CartState({
    this.lines = const [],
    this.priceListId,
    this.preview,
    this.calculating = false,
    this.previewError,
    this.notice,
    this.lineErrors = const {},
  });

  final List<CartLine> lines;
  final String? priceListId;
  final SalePreviewModel? preview;
  final bool calculating;
  final Object? previewError;
  final String? notice;
  final Map<String, String> lineErrors;

  double? get payableTotal {
    final total = preview?.finalTotal;
    final ready = lines.isNotEmpty && !calculating && previewError == null;
    return ready && total != null && total > 0 ? total : null;
  }

  CartState withMessages({String? notice, Map<String, String>? lineErrors}) {
    return CartState(
      lines: lines,
      priceListId: priceListId,
      preview: preview,
      calculating: calculating,
      previewError: previewError,
      notice: notice,
      lineErrors: lineErrors ?? this.lineErrors,
    );
  }

  double quantityOf(PosCatalogItemModel item) {
    return lines
        .where((line) => line.item.id == item.id)
        .fold(0, (sum, line) => sum + line.quantity);
  }

  SalePreviewLineModel? previewFor(CartLine line) {
    return linePreview(preview, lines, line);
  }
}

class CartController extends Notifier<CartState> {
  static const Duration previewDelay = Duration(milliseconds: 250);

  Timer? _previewTimer;
  int _request = 0;
  bool _taxesEnabled = false;

  @override
  CartState build() {
    final owner = ref.watch(
      authControllerProvider.select((s) {
        final session = s.session;
        if (session == null) return null;
        return (
          session.account.id,
          session.activeStore.id,
          session.activeStore.taxesEnabled,
        );
      }),
    );
    _taxesEnabled = owner?.$3 ?? false;
    _request++;
    ref.onDispose(() => _previewTimer?.cancel());
    return const CartState();
  }

  void add(
    PosCatalogItemModel item, [
    double quantity = 1,
    double? metalPrice,
    double? customPrice,
    LineOptions options = const LineOptions(),
    List<ComboSelection> combo = const [],
  ]) {
    if (!isAvailable(item) || !isValidQuantity(item, quantity)) return;
    if ((customPrice ?? 0) < 0) return;

    final added = CartLine(
      item: item,
      quantity: quantity,
      customPrice: customPrice,
      metalPrice: metalPrice,
      options: options,
      combo: combo,
    );
    final index = state.lines.indexWhere((line) => line.key == added.key);
    if (index == -1) return _put(added, index);

    final current = state.lines[index];
    _put(
      current.withQuantity(roundQuantity(current.quantity + quantity)),
      index,
    );
  }

  void setQuantity(CartLine line, double quantity) {
    if (quantity == 0) return remove(line);
    if (!isValidQuantity(line.item, quantity)) return;
    final index = state.lines.indexWhere((other) => other.key == line.key);
    if (index != -1) _put(state.lines[index].withQuantity(quantity), index);
  }

  void updateOptions(CartLine line, LineOptions options, double quantity) =>
      _update(line, line.withOptions(options), quantity);

  void updateCombo(
    CartLine line,
    PosCatalogItemModel item,
    List<ComboSelection> combo,
    double quantity,
  ) => _update(line, line.withCombo(item, combo), quantity);

  void _update(CartLine line, CartLine next, double quantity) {
    if (!isValidQuantity(line.item, quantity)) return;
    if (!state.lines.any((other) => other.key == line.key)) return;

    final lines = replaceLine(state.lines, line, next.withQuantity(quantity));
    final index = lines.indexWhere((other) => other.key == next.key);
    final max = ref.read(offlineModeProvider)
        ? double.infinity
        : maxLineQuantity(lines, next);
    final limited = lines[index].quantity > max;
    if (limited && max <= 0) {
      lines.removeAt(index);
    } else if (limited) {
      lines[index] = lines[index].withQuantity(max);
    }
    _setLines(
      lines,
      priceListId: state.priceListId,
      notice: limited ? _stockNotice(line.item, max) : null,
    );
  }

  String _stockNotice(PosCatalogItemModel item, double max) => max <= 0
      ? 'No hay más existencias de ${item.displayName}.'
      : 'Solo hay ${formatQuantity(max)} disponible(s) de ${item.displayName}.';

  double type(CartLine line, double quantity) {
    setQuantity(line, quantity);
    final current = state.lines.where((other) => other.key == line.key);
    return current.isEmpty ? quantity : current.first.quantity;
  }

  void increase(CartLine line) => setQuantity(line, line.quantity + 1);

  void decrease(CartLine line) {
    if (line.quantity <= 1) return remove(line);
    setQuantity(line, roundQuantity(line.quantity - 1));
  }

  bool canIncrease(CartLine line) {
    return line.quantity < _maxFor(line);
  }

  double _maxFor(CartLine line) {
    return ref.read(offlineModeProvider)
        ? double.infinity
        : maxLineQuantity(state.lines, line);
  }

  Future<void> usePublicPrices([CartLine? only]) async {
    final request = _request;
    final saved = {
      for (final item in await ref.read(savedCatalogRepositoryProvider).items())
        item.sellableItemId: item,
    };
    if (!ref.mounted || request != _request) return;

    var lines = <CartLine>[];
    for (final line in state.lines) {
      final reset = only == null || line.key == only.key;
      final next = reset
          ? CartLine(
              item: saved[line.item.sellableItemId] ?? line.item,
              quantity: line.quantity,
              options: line.options,
              combo: line.combo,
            )
          : line;
      final index = lines.indexWhere((other) => other.key == next.key);
      if (index == -1) {
        lines = [...lines, next];
      } else {
        lines[index] = lines[index].withQuantity(
          roundQuantity(lines[index].quantity + next.quantity),
        );
      }
    }
    _setLines(lines, priceListId: only == null ? null : state.priceListId);
  }

  void setPriceList(String? priceListId) {
    if (priceListId == state.priceListId) return;
    _setLines(state.lines, priceListId: priceListId);
  }

  void setLinePricing(CartLine line, LinePricing pricing) {
    if ((pricing.customPrice ?? 0) < 0) return;
    _setLines(
      repriceLine(
        state.lines,
        line,
        pricing,
        salePriceListId: state.priceListId,
      ),
      priceListId: state.priceListId,
    );
  }

  void remove(CartLine line) {
    _setLines([
      for (final other in state.lines)
        if (other.key != line.key) other,
    ], priceListId: state.priceListId);
  }

  void clear() => _setLines(const [], priceListId: state.priceListId);

  void finishSale() => _setLines(const [], priceListId: null);

  void retryPreview() {
    _setLines(state.lines, priceListId: state.priceListId);
  }

  void showLineErrors(Map<String, String> errors) {
    state = state.withMessages(lineErrors: errors);
  }

  void _put(CartLine line, int index) {
    final max = _maxFor(line);
    final limited = line.quantity > max;
    final notice = limited ? _stockNotice(line.item, max) : null;
    final allowed = limited ? line.withQuantity(max) : line;
    final unchanged =
        index != -1 && state.lines[index].quantity == allowed.quantity;

    if (allowed.quantity <= 0 || unchanged) {
      state = state.withMessages(notice: notice);
      return;
    }

    final lines = [...state.lines];
    index == -1 ? lines.add(allowed) : lines[index] = allowed;
    _setLines(lines, priceListId: state.priceListId, notice: notice);
  }

  void _setLines(
    List<CartLine> lines, {
    required String? priceListId,
    String? notice,
  }) {
    _previewTimer?.cancel();
    final request = ++_request;

    if (lines.isEmpty) {
      state = CartState(priceListId: priceListId, notice: notice);
      return;
    }
    final serverPricesMetal =
        includesMetal(lines) && !ref.read(offlineModeProvider);
    if (!_taxesEnabled &&
        !serverPricesMetal &&
        canTotalLocally(lines, priceListId)) {
      state = CartState(
        lines: lines,
        priceListId: priceListId,
        preview: untaxedPreview(lines),
        notice: notice,
      );
      return;
    }

    state = CartState(
      lines: lines,
      priceListId: priceListId,
      calculating: true,
      notice: notice,
    );
    _previewTimer = Timer(
      previewDelay,
      () => _calculate(lines, priceListId, request),
    );
  }

  Future<void> _calculate(
    List<CartLine> lines,
    String? priceListId,
    int request,
  ) async {
    try {
      final preview = await ref
          .read(posRepositoryProvider)
          .preview(previewRequest(lines, priceListId));
      if (!ref.mounted || request != _request) return;
      state = CartState(
        lines: lines,
        priceListId: priceListId,
        preview: preview,
        notice: state.notice,
      );
    } catch (error) {
      if (!ref.mounted || request != _request) return;
      state = CartState(
        lines: lines,
        priceListId: priceListId,
        previewError: error,
        notice: state.notice,
      );
    }
  }
}

final cartProvider = NotifierProvider<CartController, CartState>(
  CartController.new,
);
