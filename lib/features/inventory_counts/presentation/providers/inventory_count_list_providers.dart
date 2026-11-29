import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/features/inventory_counts/data/inventory_count_repository.dart';
import 'package:casca_app/features/inventory_counts/data/models/countable_product_model.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int inventoryCountPageSize = 10;

class InventoryCountPageController extends Notifier<int> {
  @override
  int build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    return 1;
  }

  void setPage(int page) => state = page;
}

final inventoryCountPageProvider =
    NotifierProvider.autoDispose<InventoryCountPageController, int>(
      InventoryCountPageController.new,
    );

final inventoryCountListProvider =
    FutureProvider.autoDispose<PagedResponse<InventoryCountModel>>(
      retry: (_, _) => null,
      (ref) => ref
          .watch(inventoryCountRepositoryProvider)
          .getCounts(
            page: ref.watch(inventoryCountPageProvider),
            pageSize: inventoryCountPageSize,
          ),
    );

final countCategoriesProvider =
    FutureProvider.autoDispose<List<CountCategoryModel>>(
      retry: (_, _) => null,
      (ref) {
        ref.watch(
          authControllerProvider.select((s) => s.session?.activeStore.id),
        );
        return ref.watch(inventoryCountRepositoryProvider).getCategories();
      },
    );

class StartCountController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<String?> start({required bool isBlind, String? categoryId}) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref
          .read(inventoryCountRepositoryProvider)
          .create(isBlind: isBlind, categoryId: categoryId),
    );
    if (!ref.mounted) return null;
    state = result;
    return result.value;
  }
}

final startCountProvider =
    NotifierProvider.autoDispose<StartCountController, AsyncValue<void>>(
      StartCountController.new,
    );

final approvalThresholdProvider = FutureProvider.autoDispose<double?>(
  retry: (_, _) => null,
  (ref) {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    return ref.watch(inventoryCountRepositoryProvider).getApprovalThreshold();
  },
);

class SaveThresholdController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> save(double? threshold) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref
          .read(inventoryCountRepositoryProvider)
          .setApprovalThreshold(threshold),
    );
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }
}

final saveThresholdProvider =
    NotifierProvider.autoDispose<SaveThresholdController, AsyncValue<void>>(
      SaveThresholdController.new,
    );

class CountSearch {
  const CountSearch({this.text = '', this.results = const AsyncData([])});

  final String text;
  final AsyncValue<List<CountableProductModel>> results;
}

class CountSearchController extends Notifier<CountSearch> {
  static const Duration searchDelay = Duration(milliseconds: 300);

  Timer? _timer;

  @override
  CountSearch build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    ref.onDispose(() => _timer?.cancel());
    return const CountSearch();
  }

  void setText(String value) {
    _timer?.cancel();
    final text = value.trim();
    if (text.isEmpty) {
      state = const CountSearch();
      return;
    }
    state = CountSearch(text: text, results: const AsyncLoading());
    _timer = Timer(searchDelay, () => _search(text));
  }

  Future<void> _search(String text) async {
    final results = await AsyncValue.guard(() async {
      final items = await ref
          .read(inventoryCountRepositoryProvider)
          .searchProducts(text);
      return items.where((item) => item.affectsInventory).toList();
    });
    if (ref.mounted && state.text == text) {
      state = CountSearch(text: text, results: results);
    }
  }
}

final countSearchProvider =
    NotifierProvider.autoDispose<CountSearchController, CountSearch>(
      CountSearchController.new,
    );
