import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_providers.dart';
import 'package:casca_app/core/referrers/referrer_repository.dart';
import 'package:casca_app/core/utils/refreshable_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ReferrerStatusFilter {
  all('Todos', null),
  active('Activos', true),
  inactive('Desactivados', false);

  const ReferrerStatusFilter(this.label, this.isActive);

  final String label;
  final bool? isActive;
}

class ReferrerQuery {
  const ReferrerQuery({
    this.search = '',
    this.status = ReferrerStatusFilter.all,
  });

  final String search;
  final ReferrerStatusFilter status;
}

class ReferrerQueryController extends Notifier<ReferrerQuery> {
  Timer? _searchTimer;

  @override
  ReferrerQuery build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    ref.onDispose(() => _searchTimer?.cancel());
    return const ReferrerQuery();
  }

  void setSearch(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(referrerSearchDelay, () {
      final search = value.trim();
      if (search == state.search) return;
      state = ReferrerQuery(search: search, status: state.status);
    });
  }

  void setStatus(ReferrerStatusFilter status) {
    if (status == state.status) return;
    state = ReferrerQuery(search: state.search, status: status);
  }
}

final referrerQueryProvider =
    NotifierProvider.autoDispose<ReferrerQueryController, ReferrerQuery>(
      ReferrerQueryController.new,
    );

final referrerListProvider = refreshableProvider<List<ReferrerModel>>((read) {
  final query = read(referrerQueryProvider);
  return read(referrerRepositoryProvider)
      .getReferrers(search: query.search, active: query.status.isActive);
});

class ReferrerFormController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> save(Map<String, dynamic> request, {String? referrerId}) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(referrerRepositoryProvider);
    final result = await AsyncValue.guard(
      () => referrerId == null
          ? repository.create(request)
          : repository.update(referrerId, request),
    );
    if (ref.mounted) {
      if (!result.hasError) {
        ref.invalidate(referrerListProvider);
        if (referrerId != null) {
          ref.invalidate(referrerAccountProvider(referrerId));
        }
      }
      state = result;
    }
    keepAlive.close();
    return !result.hasError;
  }
}

final referrerFormControllerProvider =
    NotifierProvider.autoDispose<ReferrerFormController, AsyncValue<void>>(
      ReferrerFormController.new,
    );
