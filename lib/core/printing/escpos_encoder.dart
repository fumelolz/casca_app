import 'dart:typed_data';

const int _bandRows = 128;
const int _blackThreshold = 128;
const int _unmappable = 0x3F;
const int _lineFeed = 0x0A;
const List<int> _initialize = [0x1B, 0x40];
const List<int> _cancelChineseMode = [0x1C, 0x2E];
const List<int> _selectPc850 = [0x1B, 0x74, 0x02];
const List<int> _rasterImage = [0x1D, 0x76, 0x30, 0x00];
const List<int> _feedLines = [0x1B, 0x64, 0x04];
const List<int> _partialCut = [0x1D, 0x56, 0x42, 0x03];
const List<int> escPosCashDrawerPulse = [0x1B, 0x70, 0x00, 0x19, 0xFA];

const Map<String, int> _pc850 = {
  'Ç': 0x80,
  'ü': 0x81,
  'é': 0x82,
  'â': 0x83,
  'ä': 0x84,
  'à': 0x85,
  'ç': 0x87,
  'ê': 0x88,
  'ë': 0x89,
  'è': 0x8A,
  'ï': 0x8B,
  'î': 0x8C,
  'ì': 0x8D,
  'Ä': 0x8E,
  'É': 0x90,
  'ô': 0x93,
  'ö': 0x94,
  'ò': 0x95,
  'û': 0x96,
  'ù': 0x97,
  'Ö': 0x99,
  'Ü': 0x9A,
  'á': 0xA0,
  'í': 0xA1,
  'ó': 0xA2,
  'ú': 0xA3,
  'ñ': 0xA4,
  'Ñ': 0xA5,
  'ª': 0xA6,
  'º': 0xA7,
  '¿': 0xA8,
  '¡': 0xAD,
  'Á': 0xB5,
  'Â': 0xB6,
  'À': 0xB7,
  'Ê': 0xD2,
  'Ë': 0xD3,
  'È': 0xD4,
  'Í': 0xD6,
  'Î': 0xD7,
  'Ï': 0xD8,
  'Ì': 0xDE,
  'Ó': 0xE0,
  'Ô': 0xE2,
  'Ò': 0xE3,
  'Ú': 0xE9,
  'Û': 0xEA,
  'Ù': 0xEB,
  '°': 0xF8,
  '·': 0xFA,
};

enum EscPosAlign { left, center }

class EscPosWriter {
  EscPosWriter() {
    _bytes
      ..add(_initialize)
      ..add(_cancelChineseMode)
      ..add(_selectPc850);
  }

  final BytesBuilder _bytes = BytesBuilder();

  void align(EscPosAlign align) {
    _bytes.add([0x1B, 0x61, align == EscPosAlign.center ? 1 : 0]);
  }

  void style({
    bool bold = false,
    bool doubleWidth = false,
    bool doubleHeight = false,
  }) {
    _bytes
      ..add([0x1B, 0x45, bold ? 1 : 0])
      ..add([0x1D, 0x21, (doubleWidth ? 0x10 : 0) | (doubleHeight ? 0x01 : 0)]);
  }

  void line(String text) {
    _bytes
      ..add(encodePc850(text))
      ..addByte(_lineFeed);
  }

  void image(Uint8List rgba, {required int width}) {
    final height = rgba.length ~/ (width * 4);
    final bytesPerRow = (width + 7) ~/ 8;
    final packed = Uint8List(bytesPerRow * height);

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = (y * width + x) * 4;
        final luminance =
            (rgba[index] * 77 + rgba[index + 1] * 150 + rgba[index + 2] * 29) >>
            8;
        if (luminance < _blackThreshold) {
          packed[y * bytesPerRow + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
    bitmap(packed, bytesPerRow: bytesPerRow);
  }

  void bitmap(Uint8List packed, {required int bytesPerRow}) {
    final height = packed.length ~/ bytesPerRow;
    for (var start = 0; start < height; start += _bandRows) {
      final rows = (height - start).clamp(0, _bandRows);
      _bytes
        ..add(_rasterImage)
        ..add([bytesPerRow & 0xFF, bytesPerRow >> 8, rows & 0xFF, rows >> 8])
        ..add(
          Uint8List.sublistView(
            packed,
            start * bytesPerRow,
            (start + rows) * bytesPerRow,
          ),
        );
    }
  }

  Uint8List finish() {
    _bytes
      ..add(_feedLines)
      ..add(_partialCut);
    return _bytes.takeBytes();
  }
}

Uint8List encodePc850(String text) {
  return Uint8List.fromList([
    for (final rune in text.runes)
      if (rune < 0x80)
        rune
      else
        _pc850[String.fromCharCode(rune)] ?? _unmappable,
  ]);
}
