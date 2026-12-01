/// Utilidades simples para formatear fechas y horas en español sin dependencias externas.
class DateFormatters {
  static const List<String> _mesesCortos = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static const List<String> _diasSemana = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  static String formatFecha(DateTime date) {
    final diaSemana = _diasSemana[date.weekday - 1];
    final dia = date.day.toString().padLeft(2, '0');
    final mes = _mesesCortos[date.month - 1];
    return '$diaSemana $dia $mes ${date.year}';
  }

  static String formatHora(DateTime date) {
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String formatFechaHora(DateTime date) {
    return '${formatFecha(date)} • ${formatHora(date)}';
  }
}
