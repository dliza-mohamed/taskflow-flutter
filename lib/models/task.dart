import 'priority.dart';

/// Modèle métier représentant une tâche personnelle.
class Task {
  const Task({
    this.id,
    required this.title,
    this.description = '',
    this.dueDate,
    this.reminderEnabled = false,
    this.reminderAt,
    this.priority = TaskPriority.medium,
    this.categoryId,
    this.isCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Identifiant unique auto-incrémenté dans SQLite (`null` avant insertion).
  final int? id;

  /// Titre concis de la tâche.
  final String title;

  /// Description détaillée facultative.
  final String description;

  /// Date et heure limite facultatives.
  final DateTime? dueDate;

  /// Active ou désactive le rappel par notification locale.
  final bool reminderEnabled;

  /// Date et heure d'exécution / rappel choisie par l'utilisateur.
  final DateTime? reminderAt;

  /// Niveau de priorité.
  final TaskPriority priority;

  /// Clé étrangère vers `categories.id`.
  final int? categoryId;

  /// Indique si la tâche est terminée.
  final bool isCompleted;

  /// Date de création.
  final DateTime createdAt;

  /// Date de dernière modification.
  final DateTime updatedAt;

  /// Indique si la tâche est en retard par rapport à [reference] (par défaut maintenant).
  bool isOverdueAt(DateTime reference) {
    if (isCompleted || dueDate == null) return false;
    return dueDate!.isBefore(reference);
  }

  /// Indique si la tâche est actuellement en retard.
  bool get isOverdue => isOverdueAt(DateTime.now());

  /// Indique si l'échéance tombe le même jour que [reference].
  bool isDueOnDate(DateTime reference) {
    if (dueDate == null) return false;
    return dueDate!.year == reference.year &&
        dueDate!.month == reference.month &&
        dueDate!.day == reference.day;
  }

  /// Indique si l'échéance est prévue aujourd'hui.
  bool get isDueToday => isDueOnDate(DateTime.now());

  /// Date effective du rappel (repli sur [dueDate] si non précisée).
  DateTime? get effectiveReminderTime =>
      reminderEnabled ? (reminderAt ?? dueDate) : null;

  /// Indique si un rappel actif doit être signalé par l'icône cloche.
  bool get hasActiveReminder =>
      !isCompleted && reminderEnabled && effectiveReminderTime != null;

  /// Retourne une nouvelle instance de [Task] avec les champs modifiés.
  ///
  /// Utiliser [clearDueDate], [clearReminderAt] ou [clearCategory] pour
  /// remettre explicitement les champs optionnels à `null`.
  Task copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? reminderEnabled,
    DateTime? reminderAt,
    bool clearReminderAt = false,
    TaskPriority? priority,
    int? categoryId,
    bool clearCategory = false,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      priority: priority ?? this.priority,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Conversion vers une [Map] compatible avec `sqflite`.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'title': title.trim(),
      'description': description.trim(),
      'due_date': dueDate?.toIso8601String(),
      'reminder_enabled': reminderEnabled ? 1 : 0,
      'reminder_at': reminderAt?.toIso8601String(),
      'priority': priority.dbValue,
      'category_id': categoryId,
      'is_completed': isCompleted ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Reconstruction d'une [Task] depuis une ligne renvoyée par `sqflite`.
  factory Task.fromMap(Map<String, Object?> map) {
    final String? dueDateRaw = map['due_date'] as String?;
    final String? reminderAtRaw = map['reminder_at'] as String?;
    final String? createdAtRaw = map['created_at'] as String?;
    final String? updatedAtRaw = map['updated_at'] as String?;

    final DateTime fallbackDate = DateTime.now();
    return Task(
      id: map['id'] as int?,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      dueDate: dueDateRaw != null ? DateTime.tryParse(dueDateRaw) : null,
      reminderEnabled: (map['reminder_enabled'] as int? ?? 0) == 1,
      reminderAt:
          reminderAtRaw != null ? DateTime.tryParse(reminderAtRaw) : null,
      priority: TaskPriority.fromDbValue(map['priority'] as String?),
      categoryId: map['category_id'] as int?,
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      createdAt:
          (createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null) ??
          fallbackDate,
      updatedAt:
          (updatedAtRaw != null ? DateTime.tryParse(updatedAtRaw) : null) ??
          fallbackDate,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Task &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.dueDate == dueDate &&
        other.reminderEnabled == reminderEnabled &&
        other.reminderAt == reminderAt &&
        other.priority == priority &&
        other.categoryId == categoryId &&
        other.isCompleted == isCompleted &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    dueDate,
    reminderEnabled,
    reminderAt,
    priority,
    categoryId,
    isCompleted,
    createdAt,
    updatedAt,
  );
}
