import 'package:intl/intl.dart';

// O fuso UTC é fixo nas datas sem horário: "2000-05-10" vira meia-noite em
// UTC, e formatá-la no fuso do Brasil mostraria o dia anterior.
final DateFormat _longDateFormatter = DateFormat("d 'de' MMMM 'de' y", 'pt_BR');
final DateFormat _shortDateFormatter = DateFormat("d 'de' MMM 'de' y", 'pt_BR');
final DateFormat _memberSinceFormatter = DateFormat("MMMM 'de' y", 'pt_BR');

const int _daysShownAsRelative = 7;

/// "2000-05-10" vira "10 de maio de 2000".
String formatLongDate(String isoDate) {
  return _longDateFormatter.format(DateTime.parse(isoDate).toUtc());
}

/// "2011-08-02" vira "2 de ago. de 2011".
String formatShortDate(String isoDate) {
  return _shortDateFormatter.format(DateTime.parse(isoDate).toUtc());
}

/// "2026-11-04T15:30:00.000Z" vira "4 de nov. de 2026", no fuso do computador.
String formatShortLocalDate(String isoDateTime) {
  return _shortDateFormatter.format(DateTime.parse(isoDateTime).toLocal());
}

/// "2026-11-04T15:30:00.000Z" vira "novembro de 2026".
String formatMemberSince(String isoDateTime) {
  return _memberSinceFormatter.format(DateTime.parse(isoDateTime).toUtc());
}

// Compara dias do calendário, e não blocos de 24 horas: algo de ontem às 23h
// continua sendo "ontem" hoje à 1h da manhã.
DateTime _startOfLocalDay(DateTime date) => DateTime(date.year, date.month, date.day);

/// "hoje", "ontem", "anteontem" ou "há 3 dias" na última semana; antes disso, "4 de nov. de 2026".
String formatRelativeLocalDate(String isoDateTime, {DateTime? now}) {
  final referenceDay = _startOfLocalDay(now ?? DateTime.now());
  final eventDay = _startOfLocalDay(DateTime.parse(isoDateTime).toLocal());
  // Arredondar cobre os dias de 23 ou 25 horas de quando há horário de verão.
  final daysAgo = (referenceDay.difference(eventDay).inHours / 24).round();
  if (daysAgo < 0 || daysAgo >= _daysShownAsRelative) {
    return formatShortLocalDate(isoDateTime);
  }
  return switch (daysAgo) {
    0 => 'hoje',
    1 => 'ontem',
    2 => 'anteontem',
    _ => 'há $daysAgo dias',
  };
}

/// Data do formulário ("10/05/2000") no formato ISO ("2000-05-10"), ou vazio se incompleta.
String brazilianDateToIso(String brazilianDate) {
  final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(brazilianDate);
  if (match == null) {
    return '';
  }
  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final year = int.parse(match.group(3)!);
  final date = DateTime.utc(year, month, day);
  // DateTime aceita 31/02 e corrige para março; aqui isso conta como data inválida.
  if (date.year != year || date.month != month || date.day != day) {
    return '';
  }
  return '${match.group(3)}-${match.group(2)}-${match.group(1)}';
}

/// O contrário de brazilianDateToIso, para preencher o campo a partir do calendário.
String dateToBrazilian(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
