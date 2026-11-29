import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/features/cash_registers/data/cash_settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final blindCloseProvider = FutureProvider.autoDispose<bool>(
  retry: (_, _) => null,
  (ref) {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore.id));
    return ref.watch(cashSettingsRepositoryProvider).getBlindClose();
  },
);

class SaveBlindCloseController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> save(bool enabled) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final result = await AsyncValue.guard(
      () => ref.read(cashSettingsRepositoryProvider).setBlindClose(enabled),
    );
    if (ref.mounted) {
      state = result;
      ref.invalidate(blindCloseProvider);
    }
    keepAlive.close();
  }
}

final saveBlindCloseProvider =
    NotifierProvider.autoDispose<SaveBlindCloseController, AsyncValue<void>>(
      SaveBlindCloseController.new,
    );
