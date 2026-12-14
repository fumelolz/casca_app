import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:casca_app/app/theme/casca_colors.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/printing/escpos_encoder.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/core/printing/ticket_logo.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const double _logoSize = 56;
const double _logoGap = 12;
const double _logoBrandSize = 32;
const int _qrModule = 6;
const Color _ink = Color(0xFF000000);

typedef TicketEncoder = Future<Uint8List> Function(
  List<TicketBlock> blocks,
  TicketPaper paper,
);

final ticketEncoderProvider = Provider<TicketEncoder>((ref) => encodeTicket);

Future<Uint8List> encodeTicket(
  List<TicketBlock> blocks,
  TicketPaper paper,
) async {
  final writer = EscPosWriter();

  for (final block in blocks) {
    switch (block) {
      case TicketText(:final text, :final style, :final centered):
        writer.align(centered ? EscPosAlign.center : EscPosAlign.left);
        final wide =
            style == TicketTextStyle.brand &&
            text.trim().length <= paper.columns ~/ 2;
        _applyStyle(writer, style, wide: wide);
        wrapTicketText(
          text,
          wide ? paper.columns ~/ 2 : paper.columns,
        ).forEach(writer.line);
      case TicketRow(:final label, :final value, :final style):
        writer.align(EscPosAlign.left);
        _applyStyle(writer, style, row: true);
        ticketRowLines(label, value, paper.columns).forEach(writer.line);
      case TicketSeparator():
        writer
          ..align(EscPosAlign.left)
          ..style()
          ..line('-' * paper.columns);
      case TicketLogo():
        writer
          ..align(EscPosAlign.left)
          ..image(await _renderLogo(paper.dots), width: paper.dots);
      case TicketQr(:final modules):
        final bytesPerRow = (modules.length * _qrModule + 7) ~/ 8;
        writer
          ..align(EscPosAlign.center)
          ..style()
          ..line('')
          ..bitmap(qrBitmap(modules, _qrModule), bytesPerRow: bytesPerRow)
          ..line('');
    }
  }

  return writer.finish();
}

List<String> wrapTicketText(String text, int columns) {
  final lines = <String>[];
  var current = '';

  for (final word in text.trim().split(RegExp(r'\s+'))) {
    var rest = word;
    while (rest.length > columns) {
      if (current.isNotEmpty) lines.add(current);
      current = '';
      lines.add(rest.substring(0, columns));
      rest = rest.substring(columns);
    }
    if (current.isEmpty) {
      current = rest;
    } else if (current.length + 1 + rest.length <= columns) {
      current = '$current $rest';
    } else {
      lines.add(current);
      current = rest;
    }
  }
  if (current.isNotEmpty || lines.isEmpty) lines.add(current);

  return lines;
}

List<String> ticketRowLines(String label, String value, int columns) {
  final amount = value.length > columns ? value.substring(0, columns) : value;
  final lines = wrapTicketText(label, columns);
  final last = lines.last;

  if (last.isEmpty || last.length + 1 + amount.length <= columns) {
    lines.last = last.padRight(columns - amount.length) + amount;
  } else {
    lines.add(amount.padLeft(columns));
  }

  return lines;
}

Uint8List qrBitmap(List<String> modules, int moduleDots) {
  final size = modules.length * moduleDots;
  final bytesPerRow = (size + 7) ~/ 8;
  final packed = Uint8List(bytesPerRow * size);

  for (var y = 0; y < size; y++) {
    final line = modules[y ~/ moduleDots];
    for (var x = 0; x < size; x++) {
      if (line[x ~/ moduleDots] == '#') {
        packed[y * bytesPerRow + (x >> 3)] |= 0x80 >> (x & 7);
      }
    }
  }

  return packed;
}

void _applyStyle(
  EscPosWriter writer,
  TicketTextStyle style, {
  bool row = false,
  bool wide = false,
}) {
  switch (style) {
    case TicketTextStyle.small:
    case TicketTextStyle.normal:
      writer.style();
    case TicketTextStyle.bold:
      writer.style(bold: true, doubleHeight: row);
    case TicketTextStyle.brand:
      writer.style(bold: true, doubleWidth: wide, doubleHeight: true);
  }
}

Future<Uint8List> _renderLogo(int width) async {
  final name = TextPainter(
    text: const TextSpan(
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: _logoBrandSize,
        fontWeight: CascaFontWeight.semibold,
        color: _ink,
        height: 1.25,
      ),
      children: [
        TextSpan(text: 'Casca '),
        TextSpan(
          text: 'Tiendas',
          style: TextStyle(fontWeight: CascaFontWeight.regular),
        ),
      ],
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width - _logoSize - _logoGap);
  final left = max(0.0, (width - _logoSize - _logoGap - name.width) / 2);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(CascaColors.light.surface, BlendMode.src);
  drawTicketBagIcon(
    canvas,
    Offset(left, 0),
    _logoSize,
    ink: _ink,
    paper: CascaColors.light.surface,
  );
  name.paint(
    canvas,
    Offset(left + _logoSize + _logoGap, (_logoSize - name.height) / 2),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, _logoSize.toInt());
  final pixels = await image.toByteData();
  picture.dispose();
  image.dispose();
  name.dispose();

  return pixels!.buffer.asUint8List();
}
