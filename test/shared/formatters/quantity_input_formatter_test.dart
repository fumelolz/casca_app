import 'package:casca_app/shared/formatters/quantity_input_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

String _typed(String text) => quantityInputFormatter
    .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
    .text;

void main() {
  test('admite como máximo tres decimales', () {
    expect(_typed('1.2555'), '1.255');
    expect(_typed('0.004'), '0.004');
    expect(_typed('12'), '12');
  });

  test('descarta un segundo punto y las letras', () {
    expect(_typed('1.2.3'), '1.2');
    expect(_typed('5kg'), '5');
  });
}
