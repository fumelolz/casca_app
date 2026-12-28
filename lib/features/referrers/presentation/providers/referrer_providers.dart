import 'dart:async';
import 'dart:convert';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_providers.dart';
import 'package:casca_app/core/referrers/referrer_repository.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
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

final payoutDelayProvider = refreshableProvider<int>((read) {
  read(authControllerProvider.select((s) => s.session?.activeStore.id));
  return read(referrerRepositoryProvider).getPayoutDelayDays();
});

class PayoutDelayController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> save(int days) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final result = await AsyncValue.guard(
      () => ref.read(referrerRepositoryProvider).setPayoutDelayDays(days),
    );
    if (ref.mounted) {
      if (!result.hasError) ref.invalidate(payoutDelayProvider);
      state = result;
    }
    keepAlive.close();
    return !result.hasError;
  }
}

final payoutDelayControllerProvider =
    NotifierProvider.autoDispose<PayoutDelayController, AsyncValue<void>>(
      PayoutDelayController.new,
    );

final commissionSummaryProvider =
    refreshableFamily<CommissionSummaryModel, CommissionPeriod>((read, period) {
      read(authControllerProvider.select((s) => s.session?.activeStore.id));
      final range = period.range(DateTime.now());
      return read(referrerRepositoryProvider).getSummary(range.from, range.to);
    });

class ReferrerDebtController extends Notifier<AsyncValue<void>> {
  ReferrerDebtController(this.referrerId);

  final String referrerId;
  String? _attempt;
  String? _attemptKey;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> adjust(
    DebtAction action,
    int amountCents,
    String? reason,
  ) async {
    if (state.isLoading) return false;
    final request = {
      'referrerId': referrerId,
      'type': action.code,
      'amount': amountCents / 100,
      'reason': ?reason,
    };
    final attempt = jsonEncode(request);
    if (attempt != _attempt) {
      _attempt = attempt;
      _attemptKey = newIdempotencyKey();
    }

    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final result = await AsyncValue.guard<void>(
      () => ref
          .read(referrerRepositoryProvider)
          .adjustDebt(request, idempotencyKey: _attemptKey!),
    );
    if (ref.mounted) {
      final error = result.error;
      if (error is! ApiException || !error.isUnreachable) {
        ref.invalidate(referrerAccountProvider(referrerId));
        ref.invalidate(referrerHistoryProvider);
        ref.invalidate(currentShiftProvider);
      }
      state = result;
    }
    keepAlive.close();
    return !result.hasError;
  }
}

final referrerDebtControllerProvider = NotifierProvider.autoDispose
    .family<ReferrerDebtController, AsyncValue<void>, String>(
      ReferrerDebtController.new,
    );
