import 'dart:async';
import 'dart:convert';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/data/quote_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int quotePageSize = 10;

class QuoteQuery {
  const QuoteQuery({
    this.search = '',
    this.page = 1,
    this.status = QuoteStatus.pending,
    this.sortColumn,
    this.descending = false,
  });

  final String search;
  final int page;
  final QuoteStatus? status;
  final String? sortColumn;
  final bool descending;

  String get effectiveSortColumn =>
      sortColumn ??
      (status == QuoteStatus.pending ? 'expiresonutc' : 'createdonutc');

  bool get effectiveDescending =>
      sortColumn == null ? status != QuoteStatus.pending : descending;
}

class QuoteQueryController extends Notifier<QuoteQuery> {
  static const Duration searchDelay = Duration(milliseconds: 300);

  Timer? _timer;

  @override
  QuoteQuery build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    ref.onDispose(() => _timer?.cancel());
    return const QuoteQuery();
  }

  void setSearch(String value) {
    _timer?.cancel();
    _timer = Timer(searchDelay, () {
      final search = value.trim();
      if (search == state.search) return;
      state = QuoteQuery(
        search: search,
        status: state.status,
        sortColumn: state.sortColumn,
        descending: state.descending,
      );
    });
  }

  void setStatus(QuoteStatus? status) {
    state = QuoteQuery(search: state.search, status: status);
  }

  void setSort(String? column, {bool descending = false}) {
    state = QuoteQuery(
      search: state.search,
      status: state.status,
      sortColumn: column,
      descending: descending,
    );
  }

  void setPage(int page) {
    state = QuoteQuery(
      search: state.search,
      page: page,
      status: state.status,
      sortColumn: state.sortColumn,
      descending: state.descending,
    );
  }
}

final quoteQueryProvider = NotifierProvider<QuoteQueryController, QuoteQuery>(
  QuoteQueryController.new,
);

final quoteListProvider =
    FutureProvider.autoDispose<PagedResponse<QuoteListItemModel>>(
      retry: (_, _) => null,
      (ref) {
        final query = ref.watch(quoteQueryProvider);
        return ref
            .watch(quoteRepositoryProvider)
            .getQuotes(
              search: query.search,
              page: query.page,
              pageSize: quotePageSize,
              status: query.status,
              sortColumn: query.effectiveSortColumn,
              descending: query.effectiveDescending,
            );
      },
    );

final quoteDetailProvider = FutureProvider.autoDispose
    .family<QuoteDetailModel, String>(retry: (_, _) => null, (ref, quoteId) {
      ref.watch(
        authControllerProvider.select((s) => s.session?.activeStore.id),
      );
      return ref.watch(quoteRepositoryProvider).getQuote(quoteId);
    });

class QuoteActionState {
  const QuoteActionState({this.busy = false, this.error, this.sale});

  final bool busy;
  final String? error;
  final QuoteSaleModel? sale;
}

class QuoteActionController extends Notifier<QuoteActionState> {
  QuoteActionController(this.quoteId);

  final String quoteId;

  String? _attempt;
  String? _attemptKey;

  @override
  QuoteActionState build() => const QuoteActionState();

  void reset() {
    if (!state.busy) state = const QuoteActionState();
  }

  Future<void> cancel() {
    return _run('No fue posible cancelar la cotización.', () async {
      await ref.read(quoteRepositoryProvider).cancel(quoteId);
      return null;
    });
  }

  Future<void> convert(Payment payment) {
    final request = <String, dynamic>{
      'customerId': null,
      'payments': paymentRequest(payment),
      'notes': '',
      'items': const <Object>[],
    };
    final attempt = jsonEncode(request);
    if (attempt != _attempt) {
      _attempt = attempt;
      _attemptKey = newIdempotencyKey();
    }
    return _run('No fue posible convertir la cotización en venta.', () async {
      final sale = await ref
          .read(quoteRepositoryProvider)
          .convert(quoteId, request, idempotencyKey: _attemptKey!);
      _attempt = null;
      return sale;
    });
  }

  Future<void> _run(
    String fallback,
    Future<QuoteSaleModel?> Function() action,
  ) async {
    if (state.busy) return;
    state = const QuoteActionState(busy: true);
    final keepAlive = ref.keepAlive();
    final result = await AsyncValue.guard(action);
    if (ref.mounted) {
      final error = result.error;
      state = QuoteActionState(
        sale: result.value,
        error: error == null
            ? null
            : apiErrorMessage(
                error,
                fallback,
                forbidden: 'No tienes permiso para realizar esta acción.',
              ),
      );
      ref
        ..invalidate(quoteDetailProvider(quoteId))
        ..invalidate(quoteListProvider);
    }
    keepAlive.close();
  }
}

final quoteActionProvider = NotifierProvider.autoDispose
    .family<QuoteActionController, QuoteActionState, String>(
      QuoteActionController.new,
    );
