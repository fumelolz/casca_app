import 'package:casca_app/core/layout/system_fullscreen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FullscreenController extends Notifier<bool> {
  @override
  bool build() => false;

  bool get active => state;

  Future<void> toggle() => state ? exit() : enter();

  Future<void> enter() async {
    if (state) return;
    state = true;
    await ref.read(systemFullscreenProvider).enter();
  }

  Future<void> exit() async {
    if (!state) return;
    state = false;
    await ref.read(systemFullscreenProvider).exit();
  }
}

final fullscreenProvider = NotifierProvider<FullscreenController, bool>(
  FullscreenController.new,
);
