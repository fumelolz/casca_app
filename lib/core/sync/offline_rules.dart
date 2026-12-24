import 'dart:math' as math;

const Duration offlineLimit = Duration(hours: 72);
const Duration offlineWarning = Duration(hours: 12);
const Duration _firstRetry = Duration(seconds: 30);
const Duration _maxRetry = Duration(minutes: 5);
const int _folioDigits = 4;
const int _prefixLength = 4;
const String _defaultPrefix = 'C';

const String needsConnectionMessage = 'Necesitas internet para hacer esto.';
const String offlineExpiredMessage =
    'Conéctate a internet para seguir vendiendo. Tus ventas están guardadas.';

Duration retryDelay(int attempt) {
  final seconds = _firstRetry.inSeconds * math.pow(2, math.min(attempt, 10));
  return Duration(seconds: math.min(seconds.toInt(), _maxRetry.inSeconds));
}

Duration offlineTimeLeft(DateTime? lastContact, DateTime now) {
  if (lastContact == null) return Duration.zero;
  final left = offlineLimit - now.difference(lastContact);
  if (left.isNegative) return Duration.zero;
  return left > offlineLimit ? offlineLimit : left;
}

String? offlineTimeMessage(Duration left) {
  if (left <= Duration.zero) return offlineExpiredMessage;
  if (left > offlineWarning) return null;
  final hours = (left.inMinutes / Duration.minutesPerHour).ceil();
  final text = hours <= 1 ? '1 hora' : '$hours horas';
  return 'Conéctate a internet pronto. En $text ya no podrás vender.';
}

String offlineNumber(String cashRegisterName, int counter) {
  final words = cashRegisterName.toUpperCase().split(RegExp(r'\s+'));
  final initials = [
    for (final word in words)
      if (RegExp(r'^(\d+|[A-Z])').firstMatch(word) case final match?)
        match.group(0)!,
  ].join();
  final prefix = initials.isEmpty
      ? _defaultPrefix
      : initials.substring(0, math.min(initials.length, _prefixLength));
  return '$prefix-${counter.toString().padLeft(_folioDigits, '0')}';
}

String pendingSalesText(int count) =>
    count == 1 ? '1 venta pendiente' : '$count ventas pendientes';

String problemSalesText(int count) =>
    count == 1 ? '1 venta con problema' : '$count ventas con problema';

String unsentSalesMessage(int count) => count == 1
    ? 'Tienes 1 venta sin enviar. Conéctate a internet y espera a que se envíe.'
    : 'Tienes $count ventas sin enviar. Conéctate a internet y espera a que se envíen.';

String unregisteredSalesMessage(int count) => count == 1
    ? 'Hay 1 venta con problema que no se registró. ¿Quieres continuar?'
    : 'Hay $count ventas con problema que no se registraron. ¿Quieres continuar?';
