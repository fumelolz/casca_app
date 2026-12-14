import 'dart:ffi';

import 'package:casca_app/core/layout/system_fullscreen.dart';
import 'package:ffi/ffi.dart';

const int _styleIndex = -16;
const int _overlappedWindow = 0x00CF0000;
const int _nearestMonitor = 2;
const int _monitorInfoInts = 10;
const int _placementInts = 11;
const int _intSize = 4;
const int _noSize = 0x0001;
const int _noMove = 0x0002;
const int _noZOrder = 0x0004;
const int _frameChanged = 0x0020;
const int _noOwnerZOrder = 0x0200;
const String _flutterWindowClass = 'FLUTTER_RUNNER_WIN32_WINDOW';

typedef _GetWindowNative = IntPtr Function();
typedef _GetWindow = int Function();
typedef _FindWindowNative = IntPtr Function(Pointer<Utf16>, Pointer<Utf16>);
typedef _FindWindow = int Function(Pointer<Utf16>, Pointer<Utf16>);
typedef _GetLongNative = IntPtr Function(IntPtr, Int32);
typedef _GetLong = int Function(int, int);
typedef _SetLongNative = IntPtr Function(IntPtr, Int32, IntPtr);
typedef _SetLong = int Function(int, int, int);
typedef _HandleBufferNative = Int32 Function(IntPtr, Pointer<Int32>);
typedef _HandleBuffer = int Function(int, Pointer<Int32>);
typedef _MonitorNative = IntPtr Function(IntPtr, Uint32);
typedef _Monitor = int Function(int, int);
typedef _SetPosNative = Int32 Function(
  IntPtr,
  IntPtr,
  Int32,
  Int32,
  Int32,
  Int32,
  Uint32,
);
typedef _SetPos = int Function(int, int, int, int, int, int, int);

class Win32Fullscreen implements SystemFullscreen {
  late final _user32 = DynamicLibrary.open('user32.dll');
  late final _activeWindow = _user32
      .lookupFunction<_GetWindowNative, _GetWindow>('GetActiveWindow');
  late final _findWindow = _user32
      .lookupFunction<_FindWindowNative, _FindWindow>('FindWindowW');
  late final _getStyle = _user32.lookupFunction<_GetLongNative, _GetLong>(
    'GetWindowLongPtrW',
  );
  late final _setStyle = _user32.lookupFunction<_SetLongNative, _SetLong>(
    'SetWindowLongPtrW',
  );
  late final _getPlacement = _user32
      .lookupFunction<_HandleBufferNative, _HandleBuffer>('GetWindowPlacement');
  late final _setPlacement = _user32
      .lookupFunction<_HandleBufferNative, _HandleBuffer>('SetWindowPlacement');
  late final _monitorFromWindow = _user32
      .lookupFunction<_MonitorNative, _Monitor>('MonitorFromWindow');
  late final _monitorInfo = _user32
      .lookupFunction<_HandleBufferNative, _HandleBuffer>('GetMonitorInfoW');
  late final _setPosition = _user32.lookupFunction<_SetPosNative, _SetPos>(
    'SetWindowPos',
  );

  int? _savedStyle;
  Pointer<Int32>? _savedPlacement;

  int _window() {
    final active = _activeWindow();
    if (active != 0) return active;
    final className = _flutterWindowClass.toNativeUtf16();
    try {
      return _findWindow(className, nullptr);
    } finally {
      calloc.free(className);
    }
  }

  @override
  Future<void> enter() async {
    if (_savedStyle != null) return;
    final window = _window();
    if (window == 0) return;

    final placement = calloc<Int32>(_placementInts);
    placement[0] = _placementInts * _intSize;
    final monitor = calloc<Int32>(_monitorInfoInts);
    monitor[0] = _monitorInfoInts * _intSize;
    try {
      if (_getPlacement(window, placement) == 0) {
        calloc.free(placement);
        return;
      }
      final handle = _monitorFromWindow(window, _nearestMonitor);
      if (_monitorInfo(handle, monitor) == 0) {
        calloc.free(placement);
        return;
      }

      final style = _getStyle(window, _styleIndex);
      _savedStyle = style;
      _savedPlacement = placement;
      _setStyle(window, _styleIndex, style & ~_overlappedWindow);
      _setPosition(
        window,
        0,
        monitor[1],
        monitor[2],
        monitor[3] - monitor[1],
        monitor[4] - monitor[2],
        _noOwnerZOrder | _frameChanged,
      );
    } finally {
      calloc.free(monitor);
    }
  }

  @override
  Future<void> exit() async {
    final style = _savedStyle;
    final placement = _savedPlacement;
    if (style == null || placement == null) return;
    _savedStyle = null;
    _savedPlacement = null;

    final window = _window();
    try {
      if (window == 0) return;
      _setStyle(window, _styleIndex, style);
      _setPlacement(window, placement);
      _setPosition(
        window,
        0,
        0,
        0,
        0,
        0,
        _noMove | _noSize | _noZOrder | _noOwnerZOrder | _frameChanged,
      );
    } finally {
      calloc.free(placement);
    }
  }
}
