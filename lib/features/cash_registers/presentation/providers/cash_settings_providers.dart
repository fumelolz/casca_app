import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/features/cash_registers/data/cash_settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final cashSettingsProvider = FutureProvider.autoDispose<CashSettings>(
  retry: (_, _) => null,
  (ref) {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    return ref.watch(cashSettingsRepositoryProvider).getSettings();
  },
);

class SaveCashSettingsController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> saveBlindClose(bool enabled) => _run(
    () => ref.read(cashSettingsRepositoryProvider).setBlindClose(enabled),
  );

  Future<void> saveReturnWindowDays(CashSettings current, int days) => _run(
    () => ref
        .read(cashSettingsRepositoryProvider)
        .setReturnWindowDays(current, days),
  );

  Future<void> _run(Future<void> Function() request) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final result = await AsyncValue.guard(request);
    if (ref.mounted) {
      state = result;
      ref.invalidate(cashSettingsProvider);
    }
    keepAlive.close();
  }
}

final saveCashSettingsProvider =
    NotifierProvider.autoDispose<SaveCashSettingsController, AsyncValue<void>>(
      SaveCashSettingsController.new,
    );
