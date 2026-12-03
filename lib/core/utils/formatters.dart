/// Functii de afisare (fara dependente de interfata).

String _two(int n) => n.toString().padLeft(2, '0');

/// 22291 -> "22.291"
String groupThousands(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
  }
  return negative ? '-$buffer' : buffer.toString();
}

/// 55330 -> "55.330 m"
String formatMeters(int meters) => '${groupThousands(meters)} m';

/// 2744 -> "+2.744 m"
String formatSignedMeters(int meters) =>
    '${meters >= 0 ? '+' : '-'}${groupThousands(meters.abs())} m';

/// 1.5067 -> "1,51"; null -> "—"
String formatSpeed(double? metersPerSecond) {
  if (metersPerSecond == null) return '—';
  return metersPerSecond.toStringAsFixed(2).replaceAll('.', ',');
}

/// 1231 s -> "20 min 31 s"; 22320 s -> "6 h 12 min"; 100000 s -> "1 z 3 h"
String formatDuration(double seconds) {
  final total = seconds.round();
  if (total < 60) return '$total s';
  if (total < 3600) {
    final m = total ~/ 60;
    final s = total % 60;
    return s == 0 ? '$m min' : '$m min $s s';
  }
  if (total < 86400) {
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }
  final d = total ~/ 86400;
  final h = (total % 86400) ~/ 3600;
  return h == 0 ? '$d z' : '$d z $h h';
}

/// Ora locala: "09:12:40"
String formatClock(DateTime time) {
  final t = time.toLocal();
  return '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

/// Data locala: "21.11.2026"
String formatDate(DateTime time) {
  final t = time.toLocal();
  return '${_two(t.day)}.${_two(t.month)}.${t.year}';
}

/// Data si ora locala: "21.11.2026 09:12"
String formatDateTime(DateTime time) {
  final t = time.toLocal();
  return '${formatDate(t)} ${_two(t.hour)}:${_two(t.minute)}';
}

bool isSameLocalDay(DateTime a, DateTime b) {
  final x = a.toLocal();
  final y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
