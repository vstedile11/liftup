import 'i18n.dart';

const _monthsShortPt = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
const _monthsShortEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsShortEs = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sept', 'oct', 'nov', 'dic'];

const _monthsLongPt = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
];
const _monthsLongEn = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];
const _monthsLongEs = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
];

const _weekdaysPt = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
const _weekdaysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _weekdaysEs = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

const _weekdaysShortPt = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
const _weekdaysShortEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _weekdaysShortEs = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

String monthShort(int month) {
  final m = month.clamp(1, 12) - 1;
  return switch (currentLanguage) {
    AppLanguage.pt => _monthsShortPt[m],
    AppLanguage.en => _monthsShortEn[m],
    AppLanguage.es => _monthsShortEs[m],
  };
}

String monthName(int month) {
  final m = month.clamp(1, 12) - 1;
  return switch (currentLanguage) {
    AppLanguage.pt => _monthsLongPt[m],
    AppLanguage.en => _monthsLongEn[m],
    AppLanguage.es => _monthsLongEs[m],
  };
}

String weekdayName(int weekday) {
  final i = (weekday - 1) % 7;
  return switch (currentLanguage) {
    AppLanguage.pt => _weekdaysPt[i],
    AppLanguage.en => _weekdaysEn[i],
    AppLanguage.es => _weekdaysEs[i],
  };
}

String weekdayShort(int weekday) {
  final i = (weekday - 1) % 7;
  return switch (currentLanguage) {
    AppLanguage.pt => _weekdaysShortPt[i],
    AppLanguage.en => _weekdaysShortEn[i],
    AppLanguage.es => _weekdaysShortEs[i],
  };
}

String two(int n) => n.toString().padLeft(2, '0');

String shortDate(DateTime d) {
  switch (currentLanguage) {
    case AppLanguage.pt:
      return '${d.day} ${monthShort(d.month)}';
    case AppLanguage.en:
      return '${monthShort(d.month)} ${d.day}';
    case AppLanguage.es:
      return '${d.day} ${monthShort(d.month)}';
  }
}

String longDate(DateTime d) {
  switch (currentLanguage) {
    case AppLanguage.pt:
      return '${weekdayName(d.weekday)}, ${d.day} de ${monthName(d.month)} de ${d.year}';
    case AppLanguage.en:
      return '${weekdayName(d.weekday)}, ${monthName(d.month)} ${d.day}, ${d.year}';
    case AppLanguage.es:
      return '${weekdayName(d.weekday)}, ${d.day} de ${monthName(d.month)} de ${d.year}';
  }
}

String clock(DateTime? start) {
  if (start == null) return '00:00';
  final raw = DateTime.now().difference(start).inSeconds;
  final s = raw < 0 ? 0 : raw;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  return h > 0 ? '${h}h ${two(m)}min' : '${two(m)}:${two(s % 60)}';
}

/// Número com até 2 casas decimais, usando vírgula em pt/es e ponto em inglês.
String kg(num v) {
  var s = v.toStringAsFixed(2);
  s = s.replaceFirst(RegExp(r'0+$'), '');
  s = s.replaceFirst(RegExp(r'\.$'), '');
  return currentLanguage == AppLanguage.en ? s : s.replaceAll('.', ',');
}

/// Separador decimal usado nos campos numéricos conforme o idioma.
String decimalSeparator() => currentLanguage == AppLanguage.en ? '.' : ',';

/// Horas compactas para cabeçalhos: 2 → "2", 1.5 → "1,5" (ou "1.5" em inglês).
String formatHours(double h) {
  final fixed = h.toStringAsFixed(1);
  final trimmed = fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  return trimmed.replaceAll('.', currentLanguage == AppLanguage.en ? '.' : ',');
}

String volume(num v) {
  if (v >= 1000) {
    final tons = (v / 1000).toStringAsFixed(1);
    final sep = currentLanguage == AppLanguage.en ? '.' : ',';
    return '${tons.replaceAll('.', sep)} t';
  }
  final sep = currentLanguage == AppLanguage.en ? '.' : ',';
  return '${v.toStringAsFixed(0).replaceAll('.', sep)} kg';
}

/// 245 → "4:05"
String mmss(int seconds) {
  final v = seconds < 0 ? 0 : seconds;
  final m = v ~/ 60;
  final s = v % 60;
  return '$m:${two(s)}';
}
