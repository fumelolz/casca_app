import 'package:casca_app/core/network/api_client.dart';
import 'package:casca_app/core/network/network_providers.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String _quotes = '/api/v1/quotes';
const String _catalog = '/api/v1/pos/catalog';
const int _searchPageSize = 8;

class QuoteSaleModel {
  const QuoteSaleModel({
    required this.saleNumber,
    required this.totalAmount,
    this.ticket,
  });

  factory QuoteSaleModel.fromJson(Map<String, dynamic> json) {
    return QuoteSaleModel(
      saleNumber: '${json['saleNumber']}',
      totalAmount: (json['totalAmount'] as num).toDouble(),
      ticket: SaleTicket.tryParse(json),
    );
  }

  final String saleNumber;
  final double totalAmount;
  final SaleTicket? ticket;
}

class QuoteRepository {
  const QuoteRepository(this._api);

  final ApiClient _api;

  static QuoteDetailModel _detail(Object? data) {
    return QuoteDetailModel.fromJson(data as Map<String, dynamic>);
  }

  Future<PagedResponse<QuoteListItemModel>> getQuotes({
    required String search,
    required int page,
    required int pageSize,
    required String sortColumn,
    required bool descending,
    QuoteStatus? status,
  }) {
    return _api.get(
      _quotes,
      query: {
        if (search.isNotEmpty) 'q': search,
        'status': ?status?.code,
        'sortColumn': sortColumn,
        'sortOrder': descending ? 'desc' : 'asc',
        'page': page,
        'pageSize': pageSize,
      },
      decode: (data) => PagedResponse.fromJson(
        data as Map<String, dynamic>,
        QuoteListItemModel.fromJson,
      ),
    );
  }

  Future<QuoteDetailModel> getQuote(String quoteId) {
    return _api.get('$_quotes/$quoteId', decode: _detail);
  }

  Future<QuoteDetailModel> create(Map<String, dynamic> request) {
    return _api.post(_quotes, body: request, decode: _detail);
  }

  Future<QuoteDetailModel> update(
    String quoteId,
    Map<String, dynamic> request,
  ) {
    return _api.put('$_quotes/$quoteId', body: request, decode: _detail);
  }

  Future<QuoteTotalsModel> preview(Map<String, dynamic> request) {
    return _api.post(
      '$_quotes/preview',
      body: request,
      decode: (data) => QuoteTotalsModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> cancel(String quoteId) {
    return _api.postVoid(
      '$_quotes/$quoteId/cancel',
      body: const <String, Object?>{},
    );
  }

  Future<QuoteSaleModel> convert(
    String quoteId,
    Map<String, dynamic> request, {
    required String idempotencyKey,
  }) {
    return _api.post(
      '$_quotes/$quoteId/convert',
      body: request,
      headers: {'Idempotency-Key': idempotencyKey},
      decode: (data) => QuoteSaleModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<QuoteProductModel>> searchProducts(String search) {
    return _api.get(
      _catalog,
      query: {
        'q': search,
        'sort': 'name',
        'sortOrder': 'asc',
        'page': 1,
        'pageSize': _searchPageSize,
      },
      decode: (data) => [
        for (final item
            in (data as Map<String, dynamic>)['items'] as List<Object?>)
          QuoteProductModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  Future<QuoteProductModel> findByCode(String code) {
    return _api.get(
      '$_catalog/exact',
      query: {'value': code},
      decode: (data) =>
          QuoteProductModel.fromJson(data as Map<String, dynamic>),
    );
  }
}

final quoteRepositoryProvider = Provider<QuoteRepository>(
  (ref) => QuoteRepository(ref.watch(apiClientProvider)),
);
