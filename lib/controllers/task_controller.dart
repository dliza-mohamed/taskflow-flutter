import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/category.dart';
import '../models/priority.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';
import '../services/notification_service.dart';

/// Modèle de synthèse d'une journée / période pour l'onglet Dashboard.
class DashboardDaySummary {
  const DashboardDaySummary({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.tasks,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<Task> tasks;

  int get totalCount => tasks.length;
  int get completedCount => tasks.where((t) => t.isCompleted).length;
  double get completionRate =>
      totalCount == 0 ? 0.0 : completedCount / totalCount;
}

/// Contrôleur principal gérant l'état réactif de l'application (ChangeNotifier).
///
/// Centralise :
/// - le chargement et la synchronisation CRUD avec le [TaskRepository]
/// - le filtrage combiné (état, priorité, catégorie, recherche textuelle)
/// - le tri dynamique
/// - le calcul des indicateurs statistiques
/// - la persistance du thème et du nom d'utilisateur (SharedPreferences)
/// - la programmation / annulation des notifications locales d'échéance
class TaskController extends ChangeNotifier {
  TaskController({
    required this._repository,
    this._persistPreferences = true,
    TaskNotificationScheduler? notificationScheduler,
    String? initialUserName,
  }) : _notificationScheduler =
           notificationScheduler ?? const NoOpNotificationScheduler(),
       _userName = initialUserName;

  static const String _themePrefKey = 'is_dark_mode';
  static const String _userNamePrefKey = 'user_name';

  final TaskRepository _repository;
  final bool _persistPreferences;
  final TaskNotificationScheduler _notificationScheduler;

  List<Task> _tasks = <Task>[];
  List<TaskCategory> _categories = <TaskCategory>[];

  bool _isLoading = true;
  String? _errorMessage;
  bool _isDarkMode = false;
  String? _userName;

  TaskStatusFilter _statusFilter = TaskStatusFilter.all;
  TaskPriority? _priorityFilter;
  int? _categoryFilterId;
  TaskSortOption _sortOption = TaskSortOption.dueDate;
  String _searchQuery = '';

  // -------------------------- Getters d'état --------------------------

  List<Task> get allTasks => List<Task>.unmodifiable(_tasks);
  List<TaskCategory> get categories => List<TaskCategory>.unmodifiable(_categories);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isDarkMode => _isDarkMode;
  String? get userName => _userName;
  bool get hasCompletedOnboarding =>
      _userName != null && _userName!.trim().isNotEmpty;

  TaskStatusFilter get statusFilter => _statusFilter;
  TaskPriority? get priorityFilter => _priorityFilter;
  int? get categoryFilterId => _categoryFilterId;
  TaskSortOption get sortOption => _sortOption;
  String get searchQuery => _searchQuery;

  bool get hasActiveFilters =>
      _statusFilter != TaskStatusFilter.all ||
      _priorityFilter != null ||
      _categoryFilterId != null ||
      _searchQuery.trim().isNotEmpty;

  // --------------------------- Statistiques ---------------------------

  int get totalCount => _tasks.length;
  int get completedCount => _tasks.where((t) => t.isCompleted).length;
  int get pendingCount => _tasks.where((t) => !t.isCompleted).length;
  int get overdueCount => _tasks.where((t) => t.isOverdue).length;
  int get dueTodayCount =>
      _tasks.where((t) => !t.isCompleted && t.isDueToday).length;

  double get completionRate =>
      totalCount == 0 ? 0.0 : completedCount / totalCount;

  /// Tâches dont la date limite tombe aujourd'hui (triées : actives puis terminées).
  List<Task> get todayTasks {
    final DateTime now = DateTime.now();
    final List<Task> result = _tasks
        .where((Task task) => task.isDueOnDate(now))
        .toList();
    result.sort(_compareTasks);
    return result;
  }

  /// Nombre total de tâches prévues aujourd'hui.
  int get todayTotalCount => todayTasks.length;

  /// Nombre de tâches terminées parmi celles prévues aujourd'hui.
  int get todayCompletedCount =>
      todayTasks.where((Task task) => task.isCompleted).length;

  /// Taux d'avancement dédié aux tâches du jour (0.0 à 1.0).
  double get todayCompletionRate =>
      todayTotalCount == 0 ? 0.0 : todayCompletedCount / todayTotalCount;

  /// Tâches non terminées dont la date limite est strictement antérieure à aujourd'hui
  /// (pour éviter les doublons visuels avec la liste « Aujourd'hui »).
  List<Task> get overdueBeforeTodayTasks {
    final DateTime now = DateTime.now();
    final DateTime startOfToday = DateTime(now.year, now.month, now.day);
    final List<Task> result = _tasks.where((Task task) {
      if (task.isCompleted || task.dueDate == null) return false;
      return task.dueDate!.isBefore(startOfToday);
    }).toList();
    result.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    return result;
  }

  /// Toutes les tâches échues non terminées (incluant celles passées plus tôt aujourd'hui).
  List<Task> get overdueTasks {
    final DateTime now = DateTime.now();
    final List<Task> result = _tasks
        .where((Task task) => task.isOverdueAt(now))
        .toList();
    result.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    return result;
  }

  /// Détermine la section chronologique d'une tâche par rapport à [reference].
  static TaskScheduleSection sectionForTask(Task task, {DateTime? reference}) {
    if (task.dueDate == null) return TaskScheduleSection.noDate;

    final DateTime now = reference ?? DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime target = DateTime(
      task.dueDate!.year,
      task.dueDate!.month,
      task.dueDate!.day,
    );
    final int diffDays = target.difference(today).inDays;

    if (diffDays < 0) {
      return task.isCompleted
          ? TaskScheduleSection.today
          : TaskScheduleSection.overdue;
    }
    if (diffDays == 0) return TaskScheduleSection.today;
    if (diffDays == 1) return TaskScheduleSection.tomorrow;
    if (diffDays <= 7) return TaskScheduleSection.thisWeek;
    return TaskScheduleSection.later;
  }

  /// Regroupe une liste de tâches par section chronologique dans l'ordre d'affichage.
  Map<TaskScheduleSection, List<Task>> groupTasksBySection(
    List<Task> tasks, {
    DateTime? reference,
  }) {
    final Map<TaskScheduleSection, List<Task>> grouped =
        <TaskScheduleSection, List<Task>>{
          for (final TaskScheduleSection section in TaskScheduleSection.values)
            section: <Task>[],
        };

    for (final Task task in tasks) {
      grouped[sectionForTask(task, reference: reference)]!.add(task);
    }

    return grouped;
  }

  /// Cartes récapitulatives jour par jour pour le tableau de bord (Dashboard).
  List<DashboardDaySummary> buildDashboardSummaries({DateTime? reference}) {
    final DateTime now = reference ?? DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    final List<Task> overdue = <Task>[];
    final List<Task> todayList = <Task>[];
    final List<Task> tomorrow = <Task>[];
    final List<Task> upcoming = <Task>[];
    final List<Task> noDate = <Task>[];

    for (final Task task in _tasks) {
      if (task.dueDate == null) {
        noDate.add(task);
        continue;
      }
      final DateTime target = DateTime(
        task.dueDate!.year,
        task.dueDate!.month,
        task.dueDate!.day,
      );
      final int diffDays = target.difference(today).inDays;

      if (diffDays < 0) {
        if (!task.isCompleted) {
          overdue.add(task);
        }
      } else if (diffDays == 0) {
        todayList.add(task);
      } else if (diffDays == 1) {
        tomorrow.add(task);
      } else {
        upcoming.add(task);
      }
    }

    int sortByDue(Task a, Task b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      if (a.dueDate != null && b.dueDate != null) {
        return a.dueDate!.compareTo(b.dueDate!);
      }
      return b.priority.weight.compareTo(a.priority.weight);
    }

    overdue.sort(sortByDue);
    todayList.sort(sortByDue);
    tomorrow.sort(sortByDue);
    upcoming.sort(sortByDue);
    noDate.sort(sortByDue);

    return <DashboardDaySummary>[
      DashboardDaySummary(
        title: 'En retard',
        subtitle: 'Tâches échues à rattraper',
        icon: Icons.warning_amber_rounded,
        color: const Color(0xFFD32F2F),
        tasks: overdue,
      ),
      DashboardDaySummary(
        title: "Aujourd'hui",
        subtitle: 'Priorités de la journée',
        icon: Icons.today_rounded,
        color: const Color(0xFF2B59C3),
        tasks: todayList,
      ),
      DashboardDaySummary(
        title: 'Demain',
        subtitle: 'À préparer dès maintenant',
        icon: Icons.event_rounded,
        color: const Color(0xFF00897B),
        tasks: tomorrow,
      ),
      DashboardDaySummary(
        title: 'Prochains jours',
        subtitle: 'Semaine et échéances futures',
        icon: Icons.date_range_rounded,
        color: const Color(0xFF7C4DFF),
        tasks: upcoming,
      ),
      DashboardDaySummary(
        title: 'Sans date',
        subtitle: 'Tâches non planifiées',
        icon: Icons.event_busy_rounded,
        color: const Color(0xFF546E7A),
        tasks: noDate,
      ),
    ];
  }

  /// Nombre de tâches associées à une catégorie donnée.
  int taskCountForCategory(int? categoryId) {
    return _tasks.where((t) => t.categoryId == categoryId).length;
  }

  /// Nombre de tâches en attente associées à une catégorie donnée.
  int pendingCountForCategory(int? categoryId) {
    return _tasks
        .where((t) => t.categoryId == categoryId && !t.isCompleted)
        .length;
  }

  /// Nombre de tâches par niveau de priorité (toutes ou uniquement actives).
  Map<TaskPriority, int> countByPriority({bool pendingOnly = false}) {
    final Map<TaskPriority, int> counts = <TaskPriority, int>{
      TaskPriority.high: 0,
      TaskPriority.medium: 0,
      TaskPriority.low: 0,
    };
    for (final Task task in _tasks) {
      if (pendingOnly && task.isCompleted) continue;
      counts[task.priority] = (counts[task.priority] ?? 0) + 1;
    }
    return counts;
  }

  /// Retourne la catégorie correspondant à [id], ou `null` si introuvable.
  TaskCategory? categoryById(int? id) {
    if (id == null) return null;
    for (final TaskCategory category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  /// Liste des tâches filtrées et triées selon les critères actifs.
  List<Task> get filteredTasks {
    final String query = _searchQuery.trim().toLowerCase();

    final List<Task> result = _tasks.where((Task task) {
      // Filtre par état
      switch (_statusFilter) {
        case TaskStatusFilter.all:
          break;
        case TaskStatusFilter.pending:
          if (task.isCompleted) return false;
        case TaskStatusFilter.completed:
          if (!task.isCompleted) return false;
        case TaskStatusFilter.overdue:
          if (!task.isOverdue) return false;
      }

      // Filtre par priorité
      if (_priorityFilter != null && task.priority != _priorityFilter) {
        return false;
      }

      // Filtre par catégorie
      if (_categoryFilterId != null && task.categoryId != _categoryFilterId) {
        return false;
      }

      // Recherche plein texte (titre, description ou nom de catégorie)
      if (query.isNotEmpty) {
        final String categoryName =
            categoryById(task.categoryId)?.name.toLowerCase() ?? '';
        final bool match =
            task.title.toLowerCase().contains(query) ||
            task.description.toLowerCase().contains(query) ||
            categoryName.contains(query);
        if (!match) return false;
      }

      return true;
    }).toList();

    result.sort(_compareTasks);
    return result;
  }

  int _compareTasks(Task a, Task b) {
    // Les tâches non terminées passent toujours avant les terminées
    // (sauf si l'utilisateur filtre uniquement les terminées).
    if (_statusFilter != TaskStatusFilter.completed &&
        a.isCompleted != b.isCompleted) {
      return a.isCompleted ? 1 : -1;
    }

    switch (_sortOption) {
      case TaskSortOption.dueDate:
        if (a.dueDate == null && b.dueDate == null) {
          return b.priority.weight.compareTo(a.priority.weight);
        }
        if (a.dueDate == null) return 1;
        if (b.dueDate == null) return -1;
        final int dateCmp = a.dueDate!.compareTo(b.dueDate!);
        if (dateCmp != 0) return dateCmp;
        return b.priority.weight.compareTo(a.priority.weight);

      case TaskSortOption.priority:
        final int prioCmp = b.priority.weight.compareTo(a.priority.weight);
        if (prioCmp != 0) return prioCmp;
        if (a.dueDate != null && b.dueDate != null) {
          return a.dueDate!.compareTo(b.dueDate!);
        }
        if (a.dueDate != null) return -1;
        if (b.dueDate != null) return 1;
        return b.createdAt.compareTo(a.createdAt);

      case TaskSortOption.createdAt:
        return b.createdAt.compareTo(a.createdAt);

      case TaskSortOption.title:
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    }
  }

  // -------------------------- Initialisation --------------------------

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_persistPreferences) {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        _isDarkMode = prefs.getBool(_themePrefKey) ?? false;
        final String? storedName = prefs.getString(_userNamePrefKey)?.trim();
        if (storedName != null && storedName.isNotEmpty) {
          _userName = storedName;
        }
      }

      final List<TaskCategory> categories = await _repository.fetchCategories();
      final List<Task> tasks = await _repository.fetchTasks();
      _categories = categories;
      _tasks = tasks;

      await _notificationScheduler.syncAllReminders(_tasks);
    } catch (error) {
      _errorMessage = 'Impossible de charger les données locales : $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ------------------------- Nom d'utilisateur ------------------------

  Future<void> setUserName(String name) async {
    final String cleaned = name.trim();
    if (cleaned.isEmpty) return;
    _userName = cleaned;
    notifyListeners();
    if (_persistPreferences) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userNamePrefKey, cleaned);
    }
  }

  // ---------------------------- Thème ---------------------------------

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    if (_persistPreferences) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themePrefKey, _isDarkMode);
    }
  }

  // --------------------------- Filtres & tri --------------------------

  void setStatusFilter(TaskStatusFilter filter) {
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    notifyListeners();
  }

  void setPriorityFilter(TaskPriority? priority) {
    _priorityFilter = _priorityFilter == priority ? null : priority;
    notifyListeners();
  }

  void setCategoryFilter(int? categoryId) {
    _categoryFilterId = _categoryFilterId == categoryId ? null : categoryId;
    notifyListeners();
  }

  void setSortOption(TaskSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearFilters() {
    _statusFilter = TaskStatusFilter.all;
    _priorityFilter = null;
    _categoryFilterId = null;
    _searchQuery = '';
    notifyListeners();
  }

  // --------------------------- CRUD Tâches ----------------------------

  Future<Task> addTask({
    required String title,
    String description = '',
    DateTime? dueDate,
    bool reminderEnabled = false,
    DateTime? reminderAt,
    TaskPriority priority = TaskPriority.medium,
    int? categoryId,
  }) async {
    final DateTime now = DateTime.now();
    final Task newTask = Task(
      title: title.trim(),
      description: description.trim(),
      dueDate: dueDate,
      reminderEnabled: reminderEnabled,
      reminderAt: reminderEnabled ? (reminderAt ?? dueDate) : null,
      priority: priority,
      categoryId: categoryId,
      isCompleted: false,
      createdAt: now,
      updatedAt: now,
    );

    final Task created = await _repository.createTask(newTask);
    _tasks = <Task>[created, ..._tasks];
    await _notificationScheduler.scheduleTaskReminders(created);
    notifyListeners();
    return created;
  }

  Future<void> updateTask(Task updatedTask) async {
    final Task withTimestamp = updatedTask.copyWith(updatedAt: DateTime.now());
    await _repository.updateTask(withTimestamp);
    _tasks = _tasks
        .map((task) => task.id == withTimestamp.id ? withTimestamp : task)
        .toList();
    if (withTimestamp.id != null) {
      if (withTimestamp.isCompleted ||
          !withTimestamp.reminderEnabled ||
          withTimestamp.effectiveReminderTime == null) {
        await _notificationScheduler.cancelTaskReminders(withTimestamp.id!);
      } else {
        await _notificationScheduler.scheduleTaskReminders(withTimestamp);
      }
    }
    notifyListeners();
  }

  Future<void> toggleTaskCompleted(Task task) async {
    await updateTask(task.copyWith(isCompleted: !task.isCompleted));
  }

  Future<void> deleteTask(Task task) async {
    if (task.id == null) return;
    await _repository.deleteTask(task.id!);
    await _notificationScheduler.cancelTaskReminders(task.id!);
    _tasks = _tasks.where((t) => t.id != task.id).toList();
    notifyListeners();
  }

  /// Restaure une tâche supprimée (utilisé pour l'action « Annuler » du SnackBar).
  Future<Task> restoreTask(Task task) async {
    final Task restored = await _repository.createTask(
      task.copyWith(updatedAt: DateTime.now()),
    );
    _tasks = <Task>[restored, ..._tasks];
    await _notificationScheduler.scheduleTaskReminders(restored);
    notifyListeners();
    return restored;
  }

  Future<int> clearCompletedTasks() async {
    final List<int> completedIds = _tasks
        .where((t) => t.isCompleted && t.id != null)
        .map((t) => t.id!)
        .toList();
    final int removed = await _repository.clearCompletedTasks();
    if (removed > 0) {
      for (final int id in completedIds) {
        await _notificationScheduler.cancelTaskReminders(id);
      }
      _tasks = _tasks.where((t) => !t.isCompleted).toList();
      notifyListeners();
    }
    return removed;
  }

  // ------------------------- CRUD Catégories --------------------------

  Future<TaskCategory> addCategory({
    required String name,
    required int colorValue,
    required int iconCodePoint,
  }) async {
    final TaskCategory category = TaskCategory(
      name: name.trim(),
      colorValue: colorValue,
      iconCodePoint: iconCodePoint,
    );
    final TaskCategory created = await _repository.createCategory(category);
    _categories = <TaskCategory>[..._categories, created]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
    return created;
  }

  Future<void> updateCategory(TaskCategory category) async {
    await _repository.updateCategory(category);
    _categories = _categories
        .map((c) => c.id == category.id ? category : c)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
  }

  Future<void> deleteCategory(TaskCategory category) async {
    if (category.id == null) return;
    await _repository.deleteCategory(category.id!);
    _categories = _categories.where((c) => c.id != category.id).toList();
    _tasks = _tasks
        .map(
          (task) => task.categoryId == category.id
              ? task.copyWith(clearCategory: true)
              : task,
        )
        .toList();
    if (_categoryFilterId == category.id) {
      _categoryFilterId = null;
    }
    notifyListeners();
  }
}
