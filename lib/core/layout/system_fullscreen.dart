import 'package:casca_app/core/layout/system_fullscreen_stub.dart'
    if (dart.library.ffi) 'package:casca_app/core/layout/system_fullscreen_io.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class SystemFullscreen {
  Future<void> enter();
  Future<void> exit();
}

final systemFullscreenProvider = Provider<SystemFullscreen>(
  (ref) => createSystemFullscreen(),
);
