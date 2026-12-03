/// Transforma o ora introdusa manual (ora:minut:secunda) intr-un moment complet.
class TimeResolver {
  const TimeResolver._();

  /// Intoarce primul moment cu ora, minutul si secunda date care nu este
  /// anterior lui [reference] (aceeasi zi sau ziua urmatoare).
  /// Astfel o ora introdusa dupa miezul noptii se aseaza corect in ziua urmatoare.
  ///
  /// Atentie: daca ora introdusa este cu putin mai mica decat [reference]
  /// (o greseala de tastare), rezultatul sare la ziua urmatoare. Interfata
  /// trebuie sa ceara confirmare cand diferenta fata de [reference] este mare.
  static DateTime resolveAfter({
    required DateTime reference,
    required int hour,
    required int minute,
    required int second,
  }) {
    if (hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59 ||
        second < 0 ||
        second > 59) {
      throw ArgumentError('Ora invalida: $hour:$minute:$second');
    }
    final ref = reference.toLocal();
    final sameDay = DateTime(
      ref.year,
      ref.month,
      ref.day,
      hour,
      minute,
      second,
    );
    if (!sameDay.isBefore(ref)) return sameDay;
    return DateTime(ref.year, ref.month, ref.day + 1, hour, minute, second);
  }
}
