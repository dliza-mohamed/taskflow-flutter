import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:projet1/controllers/task_controller.dart';
import 'package:projet1/models/category.dart';
import 'package:projet1/models/priority.dart';
import 'package:projet1/models/task.dart';
import 'package:projet1/repositories/task_repository.dart';
import 'package:projet1/services/notification_service.dart';
import 'package:projet1/utils/date_formatter.dart';

/// Faux planificateur permettant de vérifier les appels de programmation
/// et d'annulation des notifications locales dans les tests unitaires.
class FakeNotificationScheduler implements TaskNotificationScheduler {
  final List<int> scheduledTaskIds = <int>[];
  final List<int> cancelledTaskIds = <int>[];
  bool synced = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> scheduleTaskReminders(Task task) async {
    if (task.id != null) {
      scheduledTaskIds.add(task.id!);
    }
  }

  @override
  Future<void> cancelTaskReminders(int taskId) async {
    cancelledTaskIds.add(taskId);
  }

  @override
  Future<void> syncAllReminders(List<Task> tasks) async {
    synced = true;
  }
}

/// Implémentation en mémoire de [TaskRepository] dédiée aux tests unitaires.
class InMemoryTaskRepository implements TaskRepository {
  final List<Task> _tasks = <Task>[];
  final List<TaskCategory> _categories = <TaskCategory>[];
  int _nextTaskId = 1;
  int _nextCategoryId = 1;

  void seedCategories(List<TaskCategory> items) {
    for (final TaskCategory item in items) {
      final int id = item.id ?? _nextCategoryId++;
      if (id >= _nextCategoryId) _nextCategoryId = id + 1;
      _categories.add(item.copyWith(id: id));
    }
  }

  void seedTasks(List<Task> items) {
    for (final Task item in items) {
      final int id = item.id ?? _nextTaskId++;
      if (id >= _nextTaskId) _nextTaskId = id + 1;
      _tasks.add(item.copyWith(id: id));
    }
  }

  @override
  Future<List<Task>> fetchTasks() async => List<Task>.from(_tasks);

  @override
  Future<Task> createTask(Task task) async {
    final Task saved = task.copyWith(id: _nextTaskId++);
    _tasks.add(saved);
    return saved;
  }

  @override
  Future<void> updateTask(Task task) async {
    final int idx = _tasks.indexWhere((t) => t.id == task.id);
    if (idx != -1) _tasks[idx] = task;
  }

  @override
  Future<void> deleteTask(int id) async {
    _tasks.removeWhere((t) => t.id == id);
  }

  @override
  Future<int> clearCompletedTasks() async {
    final int before = _tasks.length;
    _tasks.removeWhere((t) => t.isCompleted);
    return before - _tasks.length;
  }

  @override
  Future<List<TaskCategory>> fetchCategories() async =>
      List<TaskCategory>.from(_categories);

  @override
  Future<TaskCategory> createCategory(TaskCategory category) async {
    final bool duplicate = _categories.any(
      (c) => c.name.toLowerCase() == category.name.toLowerCase(),
    );
    if (duplicate) {
      throw StateError('Duplicate category');
    }
    final TaskCategory saved = category.copyWith(id: _nextCategoryId++);
    _categories.add(saved);
    return saved;
  }

  @override
  Future<void> updateCategory(TaskCategory category) async {
    final int idx = _categories.indexWhere((c) => c.id == category.id);
    if (idx != -1) _categories[idx] = category;
  }

  @override
  Future<void> deleteCategory(int id) async {
    _categories.removeWhere((c) => c.id == id);
    for (int i = 0; i < _tasks.length; i++) {
      if (_tasks[i].categoryId == id) {
        _tasks[i] = _tasks[i].copyWith(clearCategory: true);
      }
    }
  }
}

void main() {
  group('Modèles Dart & sérialisation', () {
    test('Task toMap / fromMap conserve tous les attributs', () {
      final DateTime now = DateTime(2026, 12, 22, 10, 30);
      final DateTime due = DateTime(2026, 12, 25, 18, 0);
      final Task original = Task(
        id: 42,
        title: 'Réviser Flutter',
        description: 'SQLite et formulaires',
        dueDate: due,
        reminderEnabled: true,
        reminderAt: due.subtract(const Duration(minutes: 30)),
        priority: TaskPriority.high,
        categoryId: 2,
        isCompleted: true,
        createdAt: now,
        updatedAt: now,
      );

      final Map<String, Object?> map = original.toMap();
      final Task restored = Task.fromMap(map);

      expect(restored, equals(original));
      expect(map['is_completed'], 1);
      expect(map['reminder_enabled'], 1);
      expect(map['priority'], 'high');
    });

    test('isOverdueAt retourne true uniquement pour une tâche non terminée échue', () {
      final DateTime ref = DateTime(2026, 12, 22, 12, 0);
      final Task overdue = Task(
        title: 'En retard',
        dueDate: ref.subtract(const Duration(hours: 2)),
        createdAt: ref,
        updatedAt: ref,
      );
      final Task completedPast = overdue.copyWith(isCompleted: true);
      final Task future = overdue.copyWith(
        dueDate: ref.add(const Duration(hours: 2)),
      );

      expect(overdue.isOverdueAt(ref), isTrue);
      expect(completedPast.isOverdueAt(ref), isFalse);
      expect(future.isOverdueAt(ref), isFalse);
    });

    test('DateFormatter formate les échéances relatives en français', () {
      final DateTime ref = DateTime(2026, 12, 22, 10, 0);
      expect(
        DateFormatter.formatDueDate(DateTime(2026, 12, 22, 18, 30), now: ref),
        "Aujourd'hui · 18:30",
      );
      expect(
        DateFormatter.formatDueDate(DateTime(2026, 12, 23, 9, 0), now: ref),
        'Demain · 09:00',
      );
      expect(
        DateFormatter.formatDueDate(DateTime(2026, 12, 21, 14, 0), now: ref),
        'Hier · 14:00',
      );
    });
  });

  group('TaskController — CRUD, filtres, tri et statistiques', () {
    late InMemoryTaskRepository repository;
    late FakeNotificationScheduler scheduler;
    late TaskController controller;

    setUp(() async {
      repository = InMemoryTaskRepository();
      scheduler = FakeNotificationScheduler();
      final DateTime now = DateTime.now();

      repository.seedCategories(<TaskCategory>[
        TaskCategory(
          id: 1,
          name: 'Études',
          colorValue: 0xFF7C4DFF,
          iconCodePoint: Icons.school_rounded.codePoint,
        ),
        TaskCategory(
          id: 2,
          name: 'Travail',
          colorValue: 0xFF3B6CF5,
          iconCodePoint: Icons.work_rounded.codePoint,
        ),
      ]);

      repository.seedTasks(<Task>[
        Task(
          id: 1,
          title: 'Préparer le rapport UML',
          description: 'Diagrammes de classes et cas d’utilisation',
          dueDate: now.add(const Duration(days: 2)),
          priority: TaskPriority.high,
          categoryId: 1,
          isCompleted: false,
          createdAt: now,
          updatedAt: now,
        ),
        Task(
          id: 2,
          title: 'Envoyer le compte rendu',
          dueDate: now.subtract(const Duration(days: 1)),
          priority: TaskPriority.medium,
          categoryId: 2,
          isCompleted: false,
          createdAt: now,
          updatedAt: now,
        ),
        Task(
          id: 3,
          title: 'Installer Android Studio',
          priority: TaskPriority.low,
          categoryId: 1,
          isCompleted: true,
          createdAt: now,
          updatedAt: now,
        ),
      ]);

      controller = TaskController(
        repository: repository,
        persistPreferences: false,
        notificationScheduler: scheduler,
        initialUserName: 'Mohamed',
      );
      await controller.loadInitialData();
    });

    test('calcule correctement les compteurs et le taux de complétion', () {
      expect(controller.totalCount, 3);
      expect(controller.completedCount, 1);
      expect(controller.pendingCount, 2);
      expect(controller.overdueCount, 1);
      expect(controller.completionRate, closeTo(1 / 3, 0.001));
    });

    test('filtre par état, priorité, catégorie et recherche textuelle', () {
      controller.setStatusFilter(TaskStatusFilter.completed);
      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Installer Android Studio');

      controller.setStatusFilter(TaskStatusFilter.overdue);
      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Envoyer le compte rendu');

      controller.clearFilters();
      controller.setPriorityFilter(TaskPriority.high);
      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Préparer le rapport UML');

      controller.clearFilters();
      controller.setCategoryFilter(2);
      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.categoryId, 2);

      controller.clearFilters();
      controller.setSearchQuery('diagrammes');
      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.id, 1);
    });

    test('ajoute, modifie, bascule, supprime et restaure une tâche', () async {
      final Task added = await controller.addTask(
        title: 'Tester l’application',
        priority: TaskPriority.high,
        categoryId: 1,
      );
      expect(controller.totalCount, 4);

      await controller.toggleTaskCompleted(added);
      expect(
        controller.allTasks.firstWhere((t) => t.id == added.id).isCompleted,
        isTrue,
      );

      final Task updated = added.copyWith(
        title: 'Tester sur appareil réel',
        isCompleted: true,
      );
      await controller.updateTask(updated);
      expect(
        controller.allTasks.firstWhere((t) => t.id == added.id).title,
        'Tester sur appareil réel',
      );

      await controller.deleteTask(updated);
      expect(controller.totalCount, 3);

      await controller.restoreTask(updated);
      expect(controller.totalCount, 4);
    });

    test('supprimer une catégorie conserve les tâches sans catégorie', () async {
      final TaskCategory etudes = controller.categoryById(1)!;
      controller.setCategoryFilter(1);
      await controller.deleteCategory(etudes);

      expect(controller.categoryById(1), isNull);
      expect(controller.categoryFilterId, isNull);
      expect(controller.totalCount, 3);
      expect(
        controller.allTasks.where((t) => t.categoryId == null).length,
        2,
      );
    });

    test('nettoie les tâches terminées', () async {
      final int removed = await controller.clearCompletedTasks();
      expect(removed, 1);
      expect(controller.completedCount, 0);
      expect(controller.totalCount, 2);
      expect(scheduler.cancelledTaskIds, contains(3));
    });

    test('programme et annule les rappels selon le cycle de vie des tâches', () async {
      expect(scheduler.synced, isTrue);

      final Task created = await controller.addTask(
        title: 'Réviser Dart',
        dueDate: DateTime.now().add(const Duration(hours: 4)),
        reminderEnabled: true,
        reminderAt: DateTime.now().add(const Duration(hours: 3)),
      );
      expect(scheduler.scheduledTaskIds, contains(created.id));
      expect(created.hasActiveReminder, isTrue);

      // Marquer terminée -> annule les notifications
      await controller.toggleTaskCompleted(created);
      expect(scheduler.cancelledTaskIds, contains(created.id));

      // Supprimer -> annule de nouveau
      await controller.deleteTask(created);
      expect(
        scheduler.cancelledTaskIds.where((id) => id == created.id).length,
        greaterThanOrEqualTo(2),
      );
    });

    test('regroupe les tâches par sections chronologiques et construit le dashboard', () {
      final DateTime now = DateTime.now();
      final Task overdue = Task(
        id: 10,
        title: 'Hier',
        dueDate: now.subtract(const Duration(days: 2)),
        createdAt: now,
        updatedAt: now,
      );
      final Task today = Task(
        id: 11,
        title: "Aujourd'hui",
        dueDate: now,
        isCompleted: true,
        createdAt: now,
        updatedAt: now,
      );
      final Task tomorrow = Task(
        id: 12,
        title: 'Demain',
        dueDate: now.add(const Duration(days: 1)),
        createdAt: now,
        updatedAt: now,
      );
      final Task thisWeek = Task(
        id: 13,
        title: 'Cette semaine',
        dueDate: now.add(const Duration(days: 4)),
        createdAt: now,
        updatedAt: now,
      );
      final Task later = Task(
        id: 14,
        title: 'Plus tard',
        dueDate: now.add(const Duration(days: 15)),
        createdAt: now,
        updatedAt: now,
      );
      final Task noDate = Task(
        id: 15,
        title: 'Sans date',
        createdAt: now,
        updatedAt: now,
      );

      final Map<TaskScheduleSection, List<Task>> grouped =
          controller.groupTasksBySection(
        <Task>[overdue, today, tomorrow, thisWeek, later, noDate],
        reference: now,
      );

      expect(grouped[TaskScheduleSection.overdue], <Task>[overdue]);
      expect(grouped[TaskScheduleSection.today], <Task>[today]);
      expect(grouped[TaskScheduleSection.tomorrow], <Task>[tomorrow]);
      expect(grouped[TaskScheduleSection.thisWeek], <Task>[thisWeek]);
      expect(grouped[TaskScheduleSection.later], <Task>[later]);
      expect(grouped[TaskScheduleSection.noDate], <Task>[noDate]);

      final List<DashboardDaySummary> summaries =
          controller.buildDashboardSummaries(reference: now);
      expect(summaries.length, 5);
      expect(summaries.first.title, 'En retard');
      expect(summaries[1].title, "Aujourd'hui");
      expect(summaries[2].title, 'Demain');
      expect(summaries[3].title, 'Prochains jours');
      expect(summaries[4].title, 'Sans date');
    });

    test('enregistre et met à jour le nom utilisateur', () async {
      final TaskController fresh = TaskController(
        repository: repository,
        persistPreferences: false,
      );
      expect(fresh.hasCompletedOnboarding, isFalse);

      await fresh.setUserName('  Amina  ');
      expect(fresh.hasCompletedOnboarding, isTrue);
      expect(fresh.userName, 'Amina');
    });

    test('calcule les identifiants uniques des deux rappels par tâche', () {
      expect(
        NotificationService.preReminderId(10),
        isNot(NotificationService.exactTimeId(10)),
      );
      expect(
        NotificationService.exactTimeId(10),
        isNot(NotificationService.preReminderId(11)),
      );
    });
  });
}
