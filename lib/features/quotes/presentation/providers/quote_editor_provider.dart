import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/data/quote_repository.dart';
import 'package:casca_app/features/quotes/domain/quote_rules.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_list_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration quotePreviewDelay = Duration(milliseconds: 400);

typedef QuoteEditorTarget = ({String? quoteId, String? copyFrom});

class QuoteEditorState {
  const QuoteEditorState({
    this.source = const AsyncData(null),
    this.lines = const [],
    this.customer,
    this.notes = '',
    this.validityDays = defaultValidityDays,
    this.totals,
    this.calculating = false,
    this.saving = false,
    this.dirty = false,
    this.previewError,
    this.error,
  });

  final AsyncValue<QuoteDetailModel?> source;
  final List<QuoteDraftLine> lines;
  final QuoteCustomerModel? customer;
  final String notes;
  final int? validityDays;
  final QuoteTotalsModel? totals;
  final bool calculating;
  final bool saving;
  final bool dirty;
  final String? previewError;
  final String? error;

  bool get canSave =>
      lines.isNotEmpty && !saving && !calculating && previewError == null;

  QuoteEditorState copyWith({
    AsyncValue<QuoteDetailModel?>? source,
    List<QuoteDraftLine>? lines,
    QuoteCustomerModel? Function()? customer,
    String? notes,
    int? Function()? validityDays,
    QuoteTotalsModel? Function()? totals,
    bool? calculating,
    bool? saving,
    bool? dirty,
    String? Function()? previewError,
    String? Function()? error,
  }) {
    return QuoteEditorState(
      source: source ?? this.source,
      lines: lines ?? this.lines,
      customer: customer == null ? this.customer : customer(),
      notes: notes ?? this.notes,
      validityDays: validityDays == null ? this.validityDays : validityDays(),
      totals: totals == null ? this.totals : totals(),
      calculating: calculating ?? this.calculating,
      saving: saving ?? this.saving,
      dirty: dirty ?? this.dirty,
      previewError: previewError == null ? this.previewError : previewError(),
      error: error == null ? this.error : error(),
    );
  }
}

class QuoteEditorController extends Notifier<QuoteEditorState> {
  QuoteEditorController(this.target);

  final QuoteEditorTarget target;

  Timer? _previewTimer;
  int _revision = 0;

  @override
  QuoteEditorState build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    ref.onDispose(() => _previewTimer?.cancel());

    if (target.quoteId == null && target.copyFrom == null) {
      return const QuoteEditorState();
    }
    Future.microtask(load);
    return const QuoteEditorState(source: AsyncLoading());
  }

  Future<void> load() async {
    final id = target.quoteId ?? target.copyFrom;
    if (id == null || !ref.mounted) return;
    state = state.copyWith(source: const AsyncLoading());
    final result = await AsyncValue.guard(
      () => ref.read(quoteRepositoryProvider).getQuote(id),
    );
    if (!ref.mounted) return;
    final quote = result.value;
    if (quote == null) {
      state = state.copyWith(source: result);
      return;
    }
    final editing = target.quoteId != null;
    state = QuoteEditorState(
      source: AsyncData(quote),
      lines: [
        for (final item in quote.totals.items) QuoteDraftLine.fromItem(item),
      ],
      customer: quote.customer,
      notes: quote.notes ?? '',
      validityDays: editing ? null : defaultValidityDays,
      totals: editing ? quote.totals : null,
      dirty: !editing,
    );
    if (!editing) _schedulePreview();
  }

  void add(QuoteProductModel product) {
    _setLines(addToLines(state.lines, product));
  }

  void setQuantity(String key, double quantity) {
    if (quantity <= 0) return;
    _setLines([
      for (final line in state.lines)
        line.key == key ? line.withQuantity(quantity) : line,
    ]);
  }

  void remove(String key) {
    _setLines([
      for (final line in state.lines)
        if (line.key != key) line,
    ]);
  }

  void setCustomer(QuoteCustomerModel? customer) {
    state = state.copyWith(customer: () => customer, dirty: true);
  }

  void setValidity(int? days) {
    state = state.copyWith(validityDays: () => days, dirty: true);
  }

  void setNotes(String notes) {
    state = state.copyWith(notes: notes, dirty: true);
  }

  Future<String?> save() async {
    if (!state.canSave) return null;
    final days = state.validityDays;
    final expiresAt = days == null
        ? state.source.value!.expiresAt
        : expirationFor(days, DateTime.now());
    final notes = state.notes.trim();
    final request = <String, dynamic>{
      'customerId': state.customer?.id,
      'notes': notes.isEmpty ? null : notes,
      'expiresOnUtc': expiresAt.toUtc().toIso8601String(),
      'items': quoteItemsRequest(state.lines),
    };

    state = state.copyWith(saving: true, error: () => null);
    final repository = ref.read(quoteRepositoryProvider);
    final id = target.quoteId;
    final result = await AsyncValue.guard(
      () => id == null
          ? repository.create(request)
          : repository.update(id, request),
    );
    if (!ref.mounted) return null;

    final error = result.error;
    if (error != null) {
      state = state.copyWith(
        saving: false,
        error: () => apiErrorMessage(
          error,
          'No fue posible guardar la cotización.',
          forbidden: 'No tienes permiso para guardar cotizaciones.',
        ),
      );
      return null;
    }
    final saved = result.requireValue;
    state = state.copyWith(saving: false, dirty: false);
    ref
      ..invalidate(quoteListProvider)
      ..invalidate(quoteDetailProvider(saved.id));
    return saved.id;
  }

  void _setLines(List<QuoteDraftLine> lines) {
    state = state.copyWith(
      lines: lines,
      dirty: true,
      error: () => null,
      previewError: () => null,
    );
    _schedulePreview();
  }

  void _schedulePreview() {
    _previewTimer?.cancel();
    _revision++;
    if (state.lines.isEmpty) {
      state = state.copyWith(totals: () => null, calculating: false);
      return;
    }
    state = state.copyWith(calculating: true);
    _previewTimer = Timer(quotePreviewDelay, _preview);
  }

  Future<void> _preview() async {
    final revision = _revision;
    final result = await AsyncValue.guard(
      () => ref.read(quoteRepositoryProvider).preview({
        'quoteId': target.quoteId,
        'items': quoteItemsRequest(state.lines),
      }),
    );
    if (!ref.mounted || revision != _revision) return;
    final error = result.error;
    state = state.copyWith(
      calculating: false,
      totals: error == null ? () => result.requireValue : () => null,
      previewError: () => error == null
          ? null
          : apiErrorMessage(error, 'No fue posible calcular los totales.'),
    );
  }

  void retryPreview() {
    state = state.copyWith(previewError: () => null);
    _schedulePreview();
  }
}

final quoteEditorProvider = NotifierProvider.autoDispose
    .family<QuoteEditorController, QuoteEditorState, QuoteEditorTarget>(
      QuoteEditorController.new,
    );

class QuoteSearch {
  const QuoteSearch({this.text = '', this.results = const AsyncData([])});

  final String text;
  final AsyncValue<List<QuoteProductModel>> results;
}

class QuoteSearchController extends Notifier<QuoteSearch> {
  static const Duration searchDelay = Duration(milliseconds: 300);

  Timer? _timer;

  @override
  QuoteSearch build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    ref.onDispose(() => _timer?.cancel());
    return const QuoteSearch();
  }

  void setText(String value) {
    final text = value.trim();
    if (text == state.text) return;
    _timer?.cancel();
    if (text.isEmpty) {
      state = const QuoteSearch();
      return;
    }
    state = QuoteSearch(text: text, results: const AsyncLoading());
    _timer = Timer(searchDelay, () => _search(text));
  }

  Future<void> _search(String text) async {
    final results = await AsyncValue.guard(
      () => ref.read(quoteRepositoryProvider).searchProducts(text),
    );
    if (ref.mounted && state.text == text) {
      state = QuoteSearch(text: text, results: results);
    }
  }
}

final quoteSearchProvider =
    NotifierProvider.autoDispose<QuoteSearchController, QuoteSearch>(
      QuoteSearchController.new,
    );
