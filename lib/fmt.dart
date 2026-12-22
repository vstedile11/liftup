const _monthsShort = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
const _monthsLong = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
];
const _weekdays = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];

String two(int n) => n.toString().padLeft(2, '0');

String shortDate(DateTime d) => '${d.day} ${_monthsShort[d.month - 1]}';

String longDate(DateTime d) =>
    '${_weekdays[(d.weekday - 1) % 7]}, ${d.day} de ${_monthsLong[d.month - 1]} de ${d.year}';

String clock(DateTime? start) {
  if (start == null) return '00:00';
  final s = DateTime.now().difference(start).inSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  return h > 0 ? '${h}h ${two(m)}min' : '${two(m)}:${two(s % 60)}';
}

String kg(num v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1).replaceAll('.', ',');

String volume(num v) {
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(1).replaceAll('.', ',')} t';
  return '${v.toStringAsFixed(0)} kg';
}

/// 245 → "4:05"
String mmss(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${two(s)}';
}
