import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/inventory_counts/data/inventory_count_repository.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/domain/inventory_count_rules.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration countAutosaveDelay = Duration(milliseconds: 800);
const Duration countRefreshInterval = Duration(seconds: 8);
const String _forbidden =
    'No tienes permiso para modificar conteos de inventario.';

class CountEditorState {
  const CountEditorState({
    this.count = const AsyncLoading(),
    this.pending = const {},
    this.saving = false,
    this.busy = false,
    this.error,
  });

  final AsyncValue<InventoryCountDetailModel> count;
  final PendingQuantities pending;
  final bool saving;
  final bool busy;
  final String? error;

  CountEditorState copyWith({
    AsyncValue<InventoryCountDetailModel>? count,
    PendingQuantities? pending,
    bool? saving,
    bool? busy,
    String? Function()? error,
  }) {
    return CountEditorState(
      count: count ?? this.count,
      pending: pending ?? this.pending,
      saving: saving ?? this.saving,
      busy: busy ?? this.busy,
      error: error == null ? this.error : error(),
    );
  }
}

class CompletionPreview {
  const CompletionPreview({
    required this.summary,
    required this.uncounted,
    this.categoryName,
    this.approvalThreshold,
  });

  final DifferenceSummary summary;
  final List<UncountedItemModel> uncounted;
  final String? categoryName;
  final double? approvalThreshold;
}

class CountEditorController extends Notifier<CountEditorState> {
  CountEditorController(this.countId);

  final String countId;

  late InventoryCountRepository _repository;
  Timer? _autosave;
  Future<void>? _activeSave;
  List<QuantityChange> _unsaved = const [];
  int _revision = 0;

  @override
  CountEditorState build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    final repository = ref.watch(inventoryCountRepositoryProvider);
    _repository = repository;
    _unsaved = const [];
    _activeSave = null;

    final refresh = Timer.periodic(countRefreshInterval, (_) => _refresh());
    ref.onDispose(() {
      refresh.cancel();
      _autosave?.cancel();
      _sendOnLeave(repository, _activeSave, _unsaved);
    });

    Future.microtask(reload);
    return const CountEditorState();
  }

  Future<void> _sendOnLeave(
    InventoryCountRepository repository,
    Future<void>? activeSave,
    List<QuantityChange> changes,
  ) async {
    await activeSave;
    for (final change in changes) {
      repository
          .setQuantity(
            countId,
            change.item.productId,
            variantId: change.item.productVariantId,
            quantity: change.quantity,
          )
          .ignore();
    }
  }

  Future<void> reload() async {
    if (!ref.mounted) return;
    final result = await AsyncValue.guard(() => _repository.getCount(countId));
    if (!ref.mounted) return;
    final error = result.error;
    if (error != null && state.count.value != null) {
      _emit(
        state.copyWith(
          error: () =>
              apiErrorMessage(error, 'No fue posible actualizar el conteo.'),
        ),
      );
      return;
    }
    _emit(state.copyWith(count: result));
  }

  Future<void> pullRefresh() async {
    if (!_isSettled) return;
    final revision = _revision;
    final count = await _repository.getCount(countId);
    if (!ref.mounted || revision != _revision || !_isSettled) return;
    _emit(state.copyWith(count: AsyncData(count), error: () => null));
  }

  bool get _isSettled {
    return state.pending.isEmpty && !state.saving && !state.busy;
  }

  void setCounted(InventoryCountItemModel item, double? quantity) {
    _revision++;
    _emit(
      state.copyWith(
        pending: withPendingQuantity(state.pending, item, quantity),
        error: () => null,
      ),
    );
    _scheduleSave();
  }

  Future<bool> flush() async {
    _autosave?.cancel();
    await _activeSave;
    if (!ref.mounted) return false;
    await _save();
    return ref.mounted && state.pending.isEmpty;
  }

  Future<bool> addProduct(String productId, String? variantId) {
    return _action(
      'No fue posible registrar el producto.',
      () => _repository.scan(countId, productId, variantId),
    );
  }

  Future<CompletionPreview?> prepareCompletion() async {
    CompletionPreview? preview;
    await _action('No fue posible preparar el cierre del conteo.', () async {
      final current = state.count.requireValue;
      final review = current.isBlind
          ? await _repository.getReview(countId)
          : await _repository.getCount(countId);
      final uncounted = await _repository.getUncounted(countId);
      final threshold = await _repository.getApprovalThreshold();
      preview = CompletionPreview(
        summary: summarizeDifferences(review.items, const {}),
        uncounted: uncounted,
        categoryName: current.categoryName,
        approvalThreshold: threshold,
      );
    }, reloadAfter: false);
    return preview;
  }

  Future<bool> complete({
    required bool countMissingAsZero,
    int? defaultLossReason,
  }) {
    return _action(
      'No fue posible completar el conteo.',
      () => _repository.complete(
        countId,
        countMissingAsZero: countMissingAsZero,
        defaultLossReason: defaultLossReason,
      ),
    );
  }

  Future<bool> startRecount() {
    return _action(
      'No fue posible iniciar el reconteo.',
      () => _repository.startRecount(countId),
    );
  }

  Future<bool> cancel() {
    return _action(
      'No fue posible cancelar el conteo.',
      () => _repository.cancel(countId),
    );
  }

  Future<bool> _action(
    String fallback,
    Future<void> Function() action, {
    bool reloadAfter = true,
  }) async {
    if (state.busy) return false;
    _emit(state.copyWith(busy: true, error: () => null));

    final flushed = await flush();
    if (!ref.mounted) return false;
    if (!flushed) {
      final reason =
          state.error ??
          'Revisa las cantidades sin guardar antes de continuar.';
      _emit(state.copyWith(busy: false, error: () => reason));
      return false;
    }

    final result = await AsyncValue.guard(action);
    if (!ref.mounted) return false;
    _revision++;
    if (reloadAfter) await reload();
    if (!ref.mounted) return false;
    final error = result.error;
    _emit(
      state.copyWith(
        busy: false,
        error: error == null
            ? null
            : () => apiErrorMessage(error, fallback, forbidden: _forbidden),
      ),
    );
    return error == null;
  }

  void _scheduleSave() {
    _autosave?.cancel();
    _autosave = Timer(countAutosaveDelay, _save);
  }

  Future<void> _save() {
    final active = _activeSave;
    if (active != null) return active;

    final count = state.count.value;
    if (count == null || hasInvalidQuantity(state.pending)) {
      return Future.value();
    }
    final changes = pendingChanges(count.items, state.pending);
    if (changes.isEmpty) return Future.value();

    return _activeSave = _send(changes).whenComplete(() => _activeSave = null);
  }

  Future<void> _send(List<QuantityChange> changes) async {
    _emit(state.copyWith(saving: true, error: () => null));
    final result = await AsyncValue.guard(() async {
      for (final change in changes) {
        await _repository.setQuantity(
          countId,
          change.item.productId,
          variantId: change.item.productVariantId,
          quantity: change.quantity,
        );
      }
    });
    if (!ref.mounted) return;
    _revision++;

    final error = result.error;
    if (error != null) {
      _emit(
        state.copyWith(
          saving: false,
          pending: const {},
          error: () => apiErrorMessage(
            error,
            'No fue posible guardar las cantidades.',
            forbidden: _forbidden,
          ),
        ),
      );
      final message = state.error;
      await reload();
      if (ref.mounted) _emit(state.copyWith(error: () => message));
      return;
    }

    final count = state.count.requireValue;
    _emit(
      state.copyWith(
        saving: false,
        count: AsyncData(
          count.withItems(applySavedQuantities(count.items, changes)),
        ),
        pending: withoutSavedChanges(state.pending, changes),
      ),
    );
    if (state.pending.isNotEmpty) _scheduleSave();
  }

  Future<void> _refresh() async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final visible = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (!visible || !_isIdle) return;

    final revision = _revision;
    final result = await AsyncValue.guard(() => _repository.getCount(countId));
    if (!ref.mounted || result.hasError) return;
    if (revision == _revision && _isIdle) {
      _emit(state.copyWith(count: result));
    }
  }

  bool get _isIdle {
    return (state.count.value?.isInProgress ?? false) && _isSettled;
  }

  void _emit(CountEditorState next) {
    state = next;
    _unsaved = pendingChanges(
      next.count.value?.items ?? const [],
      next.pending,
    );
  }
}

final countEditorProvider = NotifierProvider.autoDispose
    .family<CountEditorController, CountEditorState, String>(
      CountEditorController.new,
    );
