import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_storage.dart';
import 'package:casca_app/core/utils/refreshable_notifier.dart';
import 'package:casca_app/core/cash_registers/current_shift_repository.dart';
import 'package:casca_app/core/cash_registers/current_shift_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final currentShiftProvider = refreshableProvider<CurrentShiftModel?>((read) {
  read(
    authControllerProvider.select(
      (s) => (s.session?.account.id, s.session?.activeStore.id),
    ),
  );
  final repository = read(currentShiftRepositoryProvider);
  if (!read(offlineSalesEnabledProvider)) return repository.getCurrent();
  return loadShift(
    repository,
    read(offlineStorageProvider),
    offline: read(offlineModeProvider),
  );
});

Future<CurrentShiftModel?> loadShift(
  CurrentShiftRepository repository,
  OfflineStorage storage, {
  bool offline = false,
}) async {
  if (offline) {
    final saved = await storage.readShift();
    if (saved != null) return saved;
  }
  try {
    final shift = await repository.getCurrent();
    await storage.saveShift(shift);
    return shift;
  } on ApiException catch (error) {
    final saved = error.isUnreachable ? await storage.readShift() : null;
    if (saved == null) rethrow;
    return saved;
  }
}

final availableRegistersProvider =
    FutureProvider.autoDispose<List<AvailableCashRegisterModel>>(
      retry: (_, _) => null,
      (ref) {
        ref.watch(
          authControllerProvider.select((s) => s.session?.activeStore.id),
        );
        return ref
            .watch(currentShiftRepositoryProvider)
            .getAvailableRegisters();
      },
    );

class ShiftActionController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> open(
    String cashRegisterId, {
    required double initialAmount,
    String? notes,
  }) {
    return _run(
      (repository) => repository.open(
        cashRegisterId,
        initialAmount: initialAmount,
        notes: notes,
      ),
    );
  }

  Future<bool> addMovement(
    String shiftId,
    CashMovementType type, {
    required double amount,
    required String notes,
  }) {
    return _run(
      (repository) =>
          repository.addMovement(shiftId, type, amount: amount, notes: notes),
    );
  }

  Future<bool> _run(
    Future<void> Function(CurrentShiftRepository repository) action,
  ) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(currentShiftRepositoryProvider);
    final result = await AsyncValue.guard(() => action(repository));
    if (ref.mounted) {
      ref.invalidate(currentShiftProvider);
      if (result.hasError) ref.invalidate(availableRegistersProvider);
      state = result;
    }
    keepAlive.close();
    return !result.hasError;
  }
}

final shiftActionControllerProvider =
    NotifierProvider.autoDispose<ShiftActionController, AsyncValue<void>>(
      ShiftActionController.new,
    );

class CloseShiftController extends Notifier<AsyncValue<ClosedShiftModel?>> {
  @override
  AsyncValue<ClosedShiftModel?> build() => const AsyncData(null);

  Future<void> close(
    String shiftId, {
    required double countedCash,
    required String? notes,
    required double withdrawnAtClose,
    required Map<int, double> paymentCounts,
  }) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(currentShiftRepositoryProvider);
    final result = await AsyncValue.guard<ClosedShiftModel?>(
      () => repository.close(
        shiftId,
        countedCash: countedCash,
        notes: notes,
        withdrawnAtClose: withdrawnAtClose,
        paymentCounts: paymentCounts,
      ),
    );
    if (ref.mounted) {
      state = result;
      ref.invalidate(currentShiftProvider);
    }
    keepAlive.close();
  }
}

final closeShiftControllerProvider =
    NotifierProvider.autoDispose<
      CloseShiftController,
      AsyncValue<ClosedShiftModel?>
    >(CloseShiftController.new);
