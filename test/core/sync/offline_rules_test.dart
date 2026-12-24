import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reintenta a los 30 segundos y espacia hasta 5 minutos', () {
    expect(
      [for (var i = 0; i < 6; i++) retryDelay(i).inSeconds],
      [30, 60, 120, 240, 300, 300],
    );
  });

  test('avisa en las últimas 12 horas y bloquea a las 72', () {
    final now = DateTime(2026, 12, 24, 12);
    String? message(Duration ago) =>
        offlineTimeMessage(offlineTimeLeft(now.subtract(ago), now));

    expect(message(const Duration(hours: 59)), isNull);
    expect(
      message(const Duration(hours: 60)),
      'Conéctate a internet pronto. En 12 horas ya no podrás vender.',
    );
    expect(
      message(const Duration(hours: 71, minutes: 30)),
      'Conéctate a internet pronto. En 1 hora ya no podrás vender.',
    );
    expect(message(const Duration(hours: 72)), offlineExpiredMessage);
    expect(offlineTimeLeft(null, now), Duration.zero);
  });

  test('el folio provisional usa la caja y un contador', () {
    expect(offlineNumber('Caja 1', 45), 'C1-0045');
    expect(offlineNumber('Caja principal', 7), 'CP-0007');
    expect(offlineNumber('¿?', 12345), 'C-12345');
  });
}
