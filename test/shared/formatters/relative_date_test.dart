import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dice hoy, ayer o la fecha completa', () {
    final now = DateTime(2026, 12, 21, 20);

    expect(
      formatRelativeDateTime(DateTime(2026, 12, 21, 18, 39), now: now),
      'Hoy a las 18:39',
    );
    expect(
      formatRelativeDateTime(DateTime(2026, 12, 20, 9, 5), now: now),
      'Ayer a las 09:05',
    );
    expect(
      formatRelativeDateTime(DateTime(2026, 12, 1, 9, 5), now: now),
      '01/12/2026 a las 09:05',
    );
  });
}
