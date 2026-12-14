import 'package:casca_app/core/layout/system_fullscreen.dart';

SystemFullscreen createSystemFullscreen() => const NoSystemFullscreen();

class NoSystemFullscreen implements SystemFullscreen {
  const NoSystemFullscreen();

  @override
  Future<void> enter() async {}

  @override
  Future<void> exit() async {}
}
