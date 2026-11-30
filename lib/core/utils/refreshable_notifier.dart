import 'package:casca_app/core/utils/session_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

typedef Read = T Function<T>(ProviderListenable<T> provider);

class RefreshableNotifier<T> extends AsyncNotifier<T> {
  RefreshableNotifier(this._load, {required this.keptBetweenVisits});

  final Future<T> Function(Read read) _load;
  final bool keptBetweenVisits;

  @override
  Future<T> build() {
    if (keptBetweenVisits) _keepAndRevalidateOnReturn();
    return _load(ref.watch);
  }

  Future<void> refresh() async {
    final startedWith = ref;
    final value = await _load(ref.read);
    if (startedWith.mounted) state = AsyncData(value);
  }

  void _keepAndRevalidateOnReturn() {
    final builtWith = ref;
    ref.read(sessionCacheProvider).keep(ref);
    ref.onResume(() {
      Future.microtask(() async {
        if (!builtWith.mounted || state.isLoading) return;
        try {
          await refresh();
        } catch (_) {
          return;
        }
      });
    });
  }
}

AsyncNotifierProvider<RefreshableNotifier<T>, T> refreshableProvider<T>(
  Future<T> Function(Read read) load, {
  bool keptBetweenVisits = false,
}) {
  return AsyncNotifierProvider.autoDispose<RefreshableNotifier<T>, T>(
    () => RefreshableNotifier(load, keptBetweenVisits: keptBetweenVisits),
    retry: (_, _) => null,
  );
}

AsyncNotifierProviderFamily<RefreshableNotifier<T>, T, A>
refreshableFamily<T, A>(Future<T> Function(Read read, A arg) load) {
  return AsyncNotifierProvider.autoDispose.family<RefreshableNotifier<T>, T, A>(
    (arg) => RefreshableNotifier(
      (read) => load(read, arg),
      keptBetweenVisits: false,
    ),
    retry: (_, _) => null,
  );
}
