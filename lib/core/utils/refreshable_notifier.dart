import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class RefreshableNotifier<T> extends AsyncNotifier<T> {
  void watchDependencies();

  Future<T> fetch();

  @override
  Future<T> build() {
    watchDependencies();
    return fetch();
  }

  Future<void> refresh() async {
    final startedWith = ref;
    final value = await fetch();
    if (startedWith.mounted) state = AsyncData(value);
  }
}
