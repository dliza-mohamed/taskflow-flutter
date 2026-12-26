/// Utilitaires de formatage des dates et heures en français.
///
/// Implémenté sans dépendre de l'initialisation asynchrone des locales `intl`,
/// ce qui garantit un affichage instantané et fiable hors ligne et dans les tests.
class DateFormatter {
  const DateFormatter._();

  static const List<String> _monthsShort = <String>[
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  static const List<String> _monthsLong = <String>[
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  static const List<String> _weekdaysLong = <String>[
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche',
  ];

  /// Retourne une heure au format `HH:mm`.
  static String formatTime(DateTime date) {
    final String h = date.hour.toString().padLeft(2, '0');
    final String m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Retourne une date courte ex. `22 déc. 2026`.
  static String formatShortDate(DateTime date) {
    return '${date.day} ${_monthsShort[date.month - 1]} ${date.year}';
  }

  /// Retourne une date complète ex. `mardi 22 décembre 2026`.
  static String formatLongDate(DateTime date) {
    final String weekday = _weekdaysLong[date.weekday - 1];
    final String month = _monthsLong[date.month - 1];
    return '$weekday ${date.day} $month ${date.year}';
  }

  /// Retourne une date et heure complète ex. `mardi 22 décembre 2026 à 14:30`.
  static String formatLongDateTime(DateTime date) {
    return '${formatLongDate(date)} à ${formatTime(date)}';
  }

  /// Retourne un libellé relatif humain (`Aujourd'hui`, `Demain`, `Hier`, sinon date courte).
  static String formatDueDate(DateTime dueDate, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime refDay = DateTime(reference.year, reference.month, reference.day);
    final DateTime targetDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final int diffDays = targetDay.difference(refDay).inDays;

    final bool hasCustomTime = dueDate.hour != 23 || dueDate.minute != 59;
    final String timeSuffix = hasCustomTime ? ' · ${formatTime(dueDate)}' : '';

    if (diffDays == 0) {
      return "Aujourd'hui$timeSuffix";
    } else if (diffDays == 1) {
      return 'Demain$timeSuffix';
    } else if (diffDays == -1) {
      return 'Hier$timeSuffix';
    } else if (diffDays > 1 && diffDays < 7) {
      final String weekday = _weekdaysLong[dueDate.weekday - 1];
      final String capitalized =
          '${weekday[0].toUpperCase()}${weekday.substring(1)}';
      return '$capitalized$timeSuffix';
    }
    return '${formatShortDate(dueDate)}$timeSuffix';
  }

  /// Retourne une salutation selon l'heure de la journée.
  static String greetingForHour(int hour) {
    if (hour >= 5 && hour < 12) {
      return 'Bonjour';
    } else if (hour >= 12 && hour < 18) {
      return 'Bon après-midi';
    }
    return 'Bonsoir';
  }
}
