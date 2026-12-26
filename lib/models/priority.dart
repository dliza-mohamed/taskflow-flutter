import 'package:material_ui/material_ui.dart';

/// Niveaux de priorité disponibles pour une tâche.
///
/// L'ordre de déclaration correspond à l'ordre croissant d'importance
/// (utilisé pour le tri et la sérialisation SQLite via [dbValue]).
enum TaskPriority {
  low(
    dbValue: 'low',
    label: 'Basse',
    weight: 1,
    color: Color(0xFF2E7D32),
    icon: Icons.arrow_downward_rounded,
  ),
  medium(
    dbValue: 'medium',
    label: 'Moyenne',
    weight: 2,
    color: Color(0xFFED6C02),
    icon: Icons.remove_rounded,
  ),
  high(
    dbValue: 'high',
    label: 'Haute',
    weight: 3,
    color: Color(0xFFD32F2F),
    icon: Icons.priority_high_rounded,
  );

  const TaskPriority({
    required this.dbValue,
    required this.label,
    required this.weight,
    required this.color,
    required this.icon,
  });

  /// Valeur stockée dans la colonne `priority` de la base SQLite.
  final String dbValue;

  /// Libellé affiché à l'utilisateur (en français).
  final String label;

  /// Poids numérique permettant de trier facilement les tâches par priorité.
  final int weight;

  /// Couleur sémantique associée au niveau de priorité.
  final Color color;

  /// Icône représentative.
  final IconData icon;

  /// Couleur de fond douce pour les badges / puces.
  Color get backgroundColor => color.withValues(alpha: 0.14);

  /// Reconstruit une [TaskPriority] depuis sa valeur stockée en base.
  static TaskPriority fromDbValue(String? value) {
    return TaskPriority.values.firstWhere(
      (priority) => priority.dbValue == value,
      orElse: () => TaskPriority.medium,
    );
  }
}

/// Filtre d'état appliqué à la liste des tâches.
enum TaskStatusFilter {
  all('Toutes'),
  pending('À faire'),
  completed('Terminées'),
  overdue('En retard');

  const TaskStatusFilter(this.label);

  final String label;
}

/// Critères de tri disponibles dans l'écran principal.
enum TaskSortOption {
  dueDate('Date limite'),
  priority('Priorité'),
  createdAt('Plus récentes'),
  title('Titre (A–Z)');

  const TaskSortOption(this.label);

  final String label;
}

/// Sections chronologiques utilisées pour grouper les tâches dans les onglets
/// Tâches et Dashboard.
enum TaskScheduleSection {
  overdue('En retard', Icons.warning_amber_rounded, Color(0xFFD32F2F)),
  today("Aujourd'hui", Icons.today_rounded, Color(0xFF2B59C3)),
  tomorrow('Demain', Icons.event_rounded, Color(0xFF00897B)),
  thisWeek('Cette semaine', Icons.date_range_rounded, Color(0xFF7C4DFF)),
  later('Plus tard', Icons.upcoming_rounded, Color(0xFF546E7A)),
  noDate('Sans date', Icons.event_busy_rounded, Color(0xFF78909C));

  const TaskScheduleSection(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}
