import 'dart:async';

import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/network/connection_provider.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/core/sync/pending_sale.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const List<int> _temporaryStatuses = [408, 429];

class SalesSyncState {
  const SalesSyncState({this.sending = false, this.completed = 0});

  final bool sending;
  final int completed;
}

class SalesSyncController extends Notifier<SalesSyncState> {
  Timer? _timer;
  int _attempt = 0;
  bool _running = false;
  bool _reconnected = false;

  @override
  SalesSyncState build() {
    ref.watch(salesOwnerProvider);
    if (!ref.watch(offlineSalesEnabledProvider)) return const SalesSyncState();

    ref.listen(connectionProvider, (_, online) {
      _attempt = 0;
      if (!online) return _schedule();
      _reconnected = true;
      _run();
    });
    final lifecycle = AppLifecycleListener(onResume: wake);
    ref.onDispose(() {
      lifecycle.dispose();
      _timer?.cancel();
    });
    Future.microtask(wake);
    return const SalesSyncState();
  }

  Future<void> wake() {
    _attempt = 0;
    return _run();
  }

  Future<void> retry(PendingSale sale) async {
    await ref.read(pendingSalesRepositoryProvider).setProblem(sale, null);
    await ref.read(pendingSalesProvider.notifier).reload();
    await wake();
  }

  Future<void> _run() async {
    if (_running || !_enabled) return;
    _running = true;
    _timer?.cancel();
    final owner = ref.read(salesOwnerProvider);
    var pending = false;
    var sent = 0;
    try {
      if (!_online || ref.read(authControllerProvider).offline) {
        await ref.read(authControllerProvider.notifier).refreshSession();
      }
      if (_online && _enabled) {
        while (ref.mounted && ref.read(salesOwnerProvider) == owner) {
          final next = await _next(owner);
          if (next == null) break;
          state = SalesSyncState(sending: true, completed: state.completed);
          pending = !await _send(next);
          if (pending) break;
          sent++;
          _attempt = 0;
        }
      } else {
        pending = true;
      }
    } catch (_) {
      pending = true;
    } finally {
      _running = false;
      if (ref.mounted) {
        _finish(pending: pending, sent: sent);
        if (ref.read(salesOwnerProvider) != owner) unawaited(wake());
      }
    }
  }

  void _finish({required bool pending, required int sent}) {
    final refresh = _online && !pending && (_reconnected || sent > 0);
    if (refresh) {
      _reconnected = false;
      ref.invalidate(currentShiftProvider);
    }
    state = SalesSyncState(completed: state.completed + (refresh ? 1 : 0));
    if (pending || !_online) _schedule();
  }

  Future<PendingSale?> _next(SalesOwner? owner) async {
    final sales = await ref.read(pendingSalesRepositoryProvider).all(owner);
    return sales.where((sale) => !sale.hasProblem).firstOrNull;
  }

  Future<bool> _send(PendingSale sale) async {
    final repository = ref.read(pendingSalesRepositoryProvider);
    try {
      await repository.send(sale);
      await repository.delete(sale);
    } on ApiException catch (error) {
      if (!_isRejection(error)) return false;
      await repository.setProblem(sale, _reason(error));
    }
    if (ref.mounted) await ref.read(pendingSalesProvider.notifier).reload();
    return true;
  }

  bool _isRejection(ApiException error) =>
      error.type == ApiErrorType.client &&
      !_temporaryStatuses.contains(error.statusCode);

  String _reason(ApiException error) {
    final details = error.details.map((d) => d.description).toSet().join(' ');
    return details.isNotEmpty ? details : error.message;
  }

  bool get _enabled => ref.mounted && ref.read(offlineSalesEnabledProvider);

  bool get _online => ref.mounted && ref.read(connectionProvider);

  void _schedule() {
    _timer?.cancel();
    if (!_running && _enabled) _timer = Timer(retryDelay(_attempt++), _run);
  }
}

final salesSyncProvider = NotifierProvider<SalesSyncController, SalesSyncState>(
  SalesSyncController.new,
);
