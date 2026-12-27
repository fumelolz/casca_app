import 'dart:async';
import 'dart:convert';

import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/core/sync/pending_sale.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/features/pos/data/models/sale_model.dart';
import 'package:casca_app/features/pos/data/pos_repository.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/domain/sale_error_rules.dart';
import 'package:casca_app/features/pos/domain/sale_request.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_customer_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_referrer_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Duration onlineSaleLimit = Duration(seconds: 10);

class CompletedSale {
  const CompletedSale({
    required this.sale,
    required this.payment,
    this.savedOffline = false,
  });

  final SaleResultModel sale;
  final Payment payment;
  final bool savedOffline;
}

class SaleState {
  const SaleState({this.submitting = false, this.failure, this.completed});

  final bool submitting;
  final SaleFailure? failure;
  final CompletedSale? completed;
}

class SaleController extends Notifier<SaleState> {
  String? _attempt;
  String? _attemptKey;

  @override
  SaleState build() => const SaleState();

  void reset() {
    if (!state.submitting) state = const SaleState();
  }

  Future<void> submit(Payment payment) async {
    final cart = ref.read(cartProvider);
    final lines = cart.lines;
    if (state.submitting || lines.isEmpty) return;

    final request = saleRequest(
      lines,
      payment,
      priceListId: cart.priceListId,
      customerId: ref.read(saleCustomerProvider)?.id,
      referrerId: ref.read(saleReferrerProvider)?.id,
    );
    final attempt = jsonEncode(request);
    if (attempt != _attempt) {
      _attempt = attempt;
      _attemptKey = newIdempotencyKey();
    }

    final block = _offlineBlock(cart, payment);
    final offline = ref.read(offlineModeProvider);
    if (offline && block != null) {
      state = SaleState(failure: SaleFailure(message: block));
      return;
    }

    final soldOn = DateTime.now();
    state = const SaleState(submitting: true);
    if (offline) return _saveOffline(lines, payment, soldOn);

    try {
      final sending = ref
          .read(posRepositoryProvider)
          .createSale(request, idempotencyKey: _attemptKey!);
      final sale = block == null
          ? await sending.timeout(onlineSaleLimit)
          : await sending;
      _finish(CompletedSale(sale: sale, payment: payment));
      _discountSavedStock(lines);
    } on TimeoutException {
      ref.read(connectionProvider.notifier).lost();
      await _saveOffline(lines, payment, soldOn);
    } catch (error) {
      if (block == null && error is ApiException && error.isUnreachable) {
        ref.read(connectionProvider.notifier).lost();
        return _saveOffline(lines, payment, soldOn);
      }
      final failure = saleFailure(error, lines);
      if (failure.lineErrors.isNotEmpty) {
        ref.read(cartProvider.notifier).showLineErrors(failure.lineErrors);
      }
      state = SaleState(failure: failure);
    }
  }

  String? _offlineBlock(CartState cart, Payment payment) {
    if (!ref.read(offlineSalesEnabledProvider) ||
        ref.read(currentShiftProvider).value == null) {
      return needsConnectionMessage;
    }
    if (!isCashPayment(payment)) return offlineCashOnlyMessage;
    final block = offlineSaleBlock(
      cart.lines,
      priceListId: cart.priceListId,
      hasCustomer: ref.read(saleCustomerProvider) != null,
      timeLeft: offlineTimeLeft(
        ref.read(connectionProvider.notifier).lastContact,
        DateTime.now(),
      ),
    );
    return block ?? _metalPriceChange(cart);
  }

  String? _metalPriceChange(CartState cart) {
    final charged = cart.preview?.finalTotal;
    if (charged == null || !includesMetal(cart.lines)) return null;
    final saved = untaxedPreview(cart.lines).finalTotal;
    return toCents(charged) == toCents(saved)
        ? null
        : offlinePriceChangedMessage;
  }

  Future<void> _saveOffline(
    List<CartLine> lines,
    Payment payment,
    DateTime soldOn,
  ) async {
    try {
      final shift = ref.read(currentShiftProvider).value!;
      final total = untaxedPreview(lines).finalTotal;
      final referrer = ref.read(saleReferrerProvider);
      final saved = await ref
          .read(pendingSalesRepositoryProvider)
          .save(
            ref.read(salesOwnerProvider)!,
            PendingSaleDraft(
              saleKey: _attemptKey!,
              cashRegisterName: shift.cashRegisterName,
              shiftId: shift.shiftId,
              soldOn: soldOn,
              totalCents: toCents(total),
              cashReceivedCents: payment.receivedCents!,
              items: offlineSaleItems(lines),
              soldStock: soldStock(lines),
              referrer: referrer,
            ),
          );
      final commission = offlineCommission(
        referrer,
        saleKey: saved.saleKey,
        total: total,
      );
      _finish(
        CompletedSale(
          savedOffline: true,
          payment: payment,
          sale: SaleResultModel(
            id: saved.saleKey,
            saleNumber: saved.offlineNumber,
            totalAmount: total,
            commission: commission,
            ticket: offlineTicket(
              lines,
              payment,
              offlineNumber: saved.offlineNumber,
              soldOn: soldOn,
              commission: commission,
            ),
          ),
        ),
      );
      unawaited(ref.read(pendingSalesProvider.notifier).reload());
    } catch (_) {
      state = const SaleState(failure: SaleFailure(message: offlineSaveError));
    }
  }

  void _finish(CompletedSale completed) {
    _attempt = null;
    ref.read(cartProvider.notifier).finishSale();
    ref.read(saleCustomerProvider.notifier).select(null);
    ref.read(saleReferrerProvider.notifier).select(null);
    state = SaleState(completed: completed);
  }

  Future<void> _discountSavedStock(List<CartLine> lines) async {
    if (!ref.read(offlineSalesEnabledProvider)) return;
    try {
      await ref
          .read(pendingSalesRepositoryProvider)
          .discountStock(soldStock(lines));
    } catch (_) {
      return;
    }
  }
}

final saleProvider = NotifierProvider<SaleController, SaleState>(
  SaleController.new,
);
