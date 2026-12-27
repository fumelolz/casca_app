import 'dart:convert';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/network/paged_response.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_repository.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/core/utils/refreshable_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration referrerSearchDelay = Duration(milliseconds: 300);
const int settlementsPageSize = 10;

final activeReferrerSearchProvider = FutureProvider.autoDispose
    .family<List<ReferrerModel>, String>(retry: (_, _) => null, (
      ref,
      term,
    ) async {
      var cancelled = false;
      ref.onDispose(() => cancelled = true);
      if (term.isNotEmpty) await Future<void>.delayed(referrerSearchDelay);
      if (cancelled) return const [];
      if (ref.read(offlineModeProvider)) {
        final saved = await ref.read(offlineStorageProvider).readReferrers();
        return searchReferrers(saved, term);
      }
      return ref
          .read(referrerRepositoryProvider)
          .getReferrers(search: term, active: true);
    });

final referrerAccountProvider = refreshableFamily<ReferrerAccountModel, String>(
  (read, referrerId) {
    read(authControllerProvider.select((s) => s.session?.activeStore.id));
    return read(referrerRepositoryProvider).getAccount(referrerId);
  },
);

typedef SettlementsQuery = ({String referrerId, int page});

final commissionSettlementsProvider =
    refreshableFamily<
      PagedResponse<CommissionSettlementModel>,
      SettlementsQuery
    >((read, query) {
      read(authControllerProvider.select((s) => s.session?.activeStore.id));
      return read(referrerRepositoryProvider).getSettlements(
        query.referrerId,
        page: query.page,
        pageSize: settlementsPageSize,
      );
    });

class CommissionSettlementController
    extends Notifier<AsyncValue<CommissionSettlementModel?>> {
  CommissionSettlementController(this.referrerId);

  final String referrerId;
  String? _attempt;
  String? _attemptKey;

  @override
  AsyncValue<CommissionSettlementModel?> build() => const AsyncData(null);

  Future<void> pay(
    CommissionPayout payout, {
    required PaymentMethod method,
    String? reference,
  }) async {
    if (state.isLoading || state.value != null || !payout.canPay) return;
    final request = {
      'commissionIds': [for (final item in payout.commissions) item.id],
      'expectedTotal': payout.totalCents / 100,
      'method': method.code,
      'reference': ?reference,
    };
    final attempt = jsonEncode(request);
    if (attempt != _attempt) {
      _attempt = attempt;
      _attemptKey = newIdempotencyKey();
    }

    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(referrerRepositoryProvider);
    final result = await AsyncValue.guard<CommissionSettlementModel?>(
      () => repository.settle(request, idempotencyKey: _attemptKey!),
    );
    if (ref.mounted) {
      final error = result.error;
      if (error is! ApiException || !error.isUnreachable) {
        ref.invalidate(referrerAccountProvider(referrerId));
        ref.invalidate(commissionSettlementsProvider);
        ref.invalidate(currentShiftProvider);
      }
      state = result;
    }
    keepAlive.close();
  }
}

final commissionSettlementControllerProvider = NotifierProvider.autoDispose
    .family<
      CommissionSettlementController,
      AsyncValue<CommissionSettlementModel?>,
      String
    >(CommissionSettlementController.new);
