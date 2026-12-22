String _twoDigits(int value) => value.toString().padLeft(2, '0');

String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year}';
}

String formatDateTime(DateTime date) {
  final local = date.toLocal();
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year} '
      '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

String formatRelativeDateTime(DateTime date, {DateTime? now}) {
  final local = date.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  final time = '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
  final day = DateTime(local.year, local.month, local.day);
  final todayStart = DateTime(today.year, today.month, today.day);
  final difference = todayStart.difference(day).inDays;
  if (difference == 0) return 'Hoy a las $time';
  if (difference == 1) return 'Ayer a las $time';
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year} a las $time';
}
