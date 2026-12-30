import 'dart:async';
import 'dart:convert';

import 'package:casca_app/features/products/data/combo_repository.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/features/products/presentation/providers/product_form_provider.dart';
import 'package:casca_app/features/products/presentation/providers/product_list_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration comboPreviewDelay = Duration(milliseconds: 400);
const Duration comboSearchDelay = Duration(milliseconds: 300);

final comboProvider = FutureProvider.autoDispose.family<ComboModel, String>(
  (ref, comboId) => ref.watch(comboRepositoryProvider).getById(comboId),
  retry: (_, _) => null,
);

class ComboFormController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<ComboModel?> save(
    Map<String, Object?> request, {
    String? comboId,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final result = await AsyncValue.guard(
      () => ref.read(comboRepositoryProvider).save(request, comboId: comboId),
    );
    if (ref.mounted) {
      if (!result.hasError) {
        ref.invalidate(productListProvider);
        if (comboId != null) {
          ref.invalidate(comboProvider(comboId));
          ref.invalidate(productDetailProvider(comboId));
        }
      }
      state = result;
    }
    keepAlive.close();
    return result.value;
  }
}

final comboFormProvider =
    NotifierProvider.autoDispose<ComboFormController, AsyncValue<void>>(
      ComboFormController.new,
    );

class ComboPreviewController extends Notifier<ComboPreviewModel?> {
  Timer? _timer;
  String? _current;

  @override
  ComboPreviewModel? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void calculate(Map<String, Object?>? request) {
    final next = request == null ? null : jsonEncode(request);
    if (next == _current) return;
    _current = next;
    _timer?.cancel();
    if (request == null) {
      state = null;
      return;
    }
    _timer = Timer(comboPreviewDelay, () => _load(request, next!));
  }

  Future<void> _load(Map<String, Object?> request, String key) async {
    final result = await AsyncValue.guard(
      () => ref.read(comboRepositoryProvider).preview(request),
    );
    if (ref.mounted && _current == key) state = result.value;
  }
}

final comboPreviewProvider =
    NotifierProvider.autoDispose<ComboPreviewController, ComboPreviewModel?>(
      ComboPreviewController.new,
    );

class ComboProductSearch {
  const ComboProductSearch({
    this.text = '',
    this.categoryId,
    this.products = const AsyncLoading(),
    this.hasNextPage = false,
    this.loadingMore = false,
  });

  final String text;
  final String? categoryId;
  final AsyncValue<List<ComboProductModel>> products;
  final bool hasNextPage;
  final bool loadingMore;

  ComboProductSearch copyWith({
    AsyncValue<List<ComboProductModel>>? products,
    bool? hasNextPage,
    bool? loadingMore,
  }) {
    return ComboProductSearch(
      text: text,
      categoryId: categoryId,
      products: products ?? this.products,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

class ComboProductSearchController extends Notifier<ComboProductSearch> {
  Timer? _timer;
  int _page = 1;
  int _request = 0;

  @override
  ComboProductSearch build() {
    ref.onDispose(() => _timer?.cancel());
    Future.microtask(() => _load(1));
    return const ComboProductSearch();
  }

  void setText(String value) {
    final text = value.trim();
    if (text == state.text) return;
    _restart(text, state.categoryId, comboSearchDelay);
  }

  void setCategory(String? categoryId) {
    if (categoryId == state.categoryId) return;
    _restart(state.text, categoryId, Duration.zero);
  }

  void retry() => _restart(state.text, state.categoryId, Duration.zero);

  void loadMore() {
    if (!state.hasNextPage || state.loadingMore || state.products.isLoading) {
      return;
    }
    state = state.copyWith(loadingMore: true);
    _load(_page + 1);
  }

  void _restart(String text, String? categoryId, Duration delay) {
    _timer?.cancel();
    _request++;
    state = ComboProductSearch(text: text, categoryId: categoryId);
    _timer = Timer(delay, () => _load(1));
  }

  Future<void> _load(int page) async {
    if (!ref.mounted) return;
    final request = ++_request;
    final previous = page == 1
        ? const <ComboProductModel>[]
        : state.products.value ?? const <ComboProductModel>[];
    final result = await AsyncValue.guard(
      () => ref
          .read(comboRepositoryProvider)
          .searchProducts(state.text, categoryId: state.categoryId, page: page),
    );
    if (!ref.mounted || request != _request) return;
    final loaded = result.value;
    if (loaded != null) _page = page;
    state = state.copyWith(
      loadingMore: false,
      hasNextPage: loaded?.hasNextPage,
      products: page > 1 && loaded == null
          ? null
          : result.whenData((page) => [...previous, ...page.products]),
    );
  }
}

final comboProductSearchProvider =
    NotifierProvider.autoDispose<
      ComboProductSearchController,
      ComboProductSearch
    >(ComboProductSearchController.new);
