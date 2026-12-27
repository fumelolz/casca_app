import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/core/utils/refreshable_notifier.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/data/models/sale_return_request.dart';
import 'package:casca_app/features/sales/data/sales_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int salesPageSize = 10;

class SalesQuery {
  const SalesQuery({
    this.search = '',
    this.page = 1,
    this.sort,
    this.descending = true,
  });

  final String search;
  final int page;
  final SaleSortField? sort;
  final bool descending;
}

class SalesQueryController extends Notifier<SalesQuery> {
  static const Duration searchDelay = Duration(milliseconds: 300);

  Timer? _searchTimer;

  @override
  SalesQuery build() {
    ref.watch(
      authControllerProvider.select(
        (s) => (s.session?.account.id, s.session?.activeStore.id),
      ),
    );
    ref.onDispose(() => _searchTimer?.cancel());
    return const SalesQuery();
  }

  void setSearch(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDelay, () {
      final search = value.trim();
      if (search == state.search) return;
      state = SalesQuery(
        search: search,
        sort: state.sort,
        descending: state.descending,
      );
    });
  }

  void setPage(int page) {
    state = SalesQuery(
      search: state.search,
      page: page,
      sort: state.sort,
      descending: state.descending,
    );
  }

  void setSort(SaleSortField? sort, {bool descending = true}) {
    state = SalesQuery(
      search: state.search,
      sort: sort,
      descending: descending,
    );
  }
}

final salesQueryProvider = NotifierProvider<SalesQueryController, SalesQuery>(
  SalesQueryController.new,
);

final salesListProvider = refreshableProvider<PagedResponse<SaleListItemModel>>(
  (read) {
    final query = read(salesQueryProvider);
    return read(salesRepositoryProvider).getSales(
      page: query.page,
      pageSize: salesPageSize,
      search: query.search,
      sort: query.sort ?? SaleSortField.created,
      descending: query.descending,
    );
  },
  keptBetweenVisits: true,
);

final saleDetailProvider = refreshableFamily<SaleDetailModel, String>((
  read,
  saleId,
) {
  read(authControllerProvider.select((s) => s.session?.activeStore.id));
  return read(salesRepositoryProvider).getSale(saleId);
});

class SaleCancelController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> cancel(
    String saleId,
    String reason, {
    required bool externalRefundConfirmed,
  }) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(salesRepositoryProvider);
    final result = await AsyncValue.guard(
      () => repository.cancelSale(
        saleId,
        reason,
        externalRefundConfirmed: externalRefundConfirmed,
      ),
    );
    if (ref.mounted) {
      ref.invalidate(saleDetailProvider(saleId));
      ref.invalidate(currentShiftProvider);
      state = result;
    }
    keepAlive.close();
    return !result.hasError;
  }
}

final saleCancelControllerProvider =
    NotifierProvider.autoDispose<SaleCancelController, AsyncValue<void>>(
      SaleCancelController.new,
    );

class SaleReferrerController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> add(String saleId, String referrerId) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(salesRepositoryProvider);
    final result = await AsyncValue.guard(
      () => repository.addReferrer(saleId, referrerId),
    );
    if (ref.mounted) {
      ref.invalidate(saleDetailProvider(saleId));
      state = result;
    }
    keepAlive.close();
    return !result.hasError;
  }
}

final saleReferrerControllerProvider =
    NotifierProvider.autoDispose<SaleReferrerController, AsyncValue<void>>(
      SaleReferrerController.new,
    );

class SaleReturnController extends Notifier<AsyncValue<SaleDetailModel?>> {
  @override
  AsyncValue<SaleDetailModel?> build() => const AsyncData(null);

  Future<SaleDetailModel?> register(
    String saleId,
    SaleReturnRequest request,
  ) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(salesRepositoryProvider);
    final result = await AsyncValue.guard(
      () => repository.createReturn(saleId, request),
    );
    if (ref.mounted) {
      ref.invalidate(saleDetailProvider(saleId));
      ref.invalidate(currentShiftProvider);
      state = result;
    }
    keepAlive.close();
    return result.value;
  }
}

final saleReturnControllerProvider =
    NotifierProvider.autoDispose<
      SaleReturnController,
      AsyncValue<SaleDetailModel?>
    >(SaleReturnController.new);
