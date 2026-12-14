import 'dart:io';

import 'package:casca_app/core/layout/system_fullscreen.dart';
import 'package:casca_app/core/layout/system_fullscreen_stub.dart';
import 'package:casca_app/core/layout/win32_fullscreen.dart';
import 'package:flutter/services.dart';

SystemFullscreen createSystemFullscreen() {
  if (Platform.isWindows) return Win32Fullscreen();
  if (Platform.isAndroid || Platform.isIOS) return const _MobileFullscreen();
  return const NoSystemFullscreen();
}

class _MobileFullscreen implements SystemFullscreen {
  const _MobileFullscreen();

  @override
  Future<void> enter() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  @override
  Future<void> exit() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
}
