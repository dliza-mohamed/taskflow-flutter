import '../database/database_helper.dart';
import '../models/category.dart';
import '../models/task.dart';

/// Contrat d'accès aux données pour les tâches et les catégories.
///
/// Cette abstraction découple la logique applicative ([TaskController]) de
/// l'implémentation SQLite, ce qui facilite la maintenance et les tests unitaires.
abstract class TaskRepository {
  Future<List<Task>> fetchTasks();
  Future<Task> createTask(Task task);
  Future<void> updateTask(Task task);
  Future<void> deleteTask(int id);
  Future<int> clearCompletedTasks();

  Future<List<TaskCategory>> fetchCategories();
  Future<TaskCategory> createCategory(TaskCategory category);
  Future<void> updateCategory(TaskCategory category);
  Future<void> deleteCategory(int id);
}

/// Implémentation SQLite de [TaskRepository] appuyée sur [DatabaseHelper].
class SqliteTaskRepository implements TaskRepository {
  SqliteTaskRepository({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  @override
  Future<List<Task>> fetchTasks() => _databaseHelper.getAllTasks();

  @override
  Future<Task> createTask(Task task) async {
    final int id = await _databaseHelper.insertTask(task);
    return task.copyWith(id: id);
  }

  @override
  Future<void> updateTask(Task task) async {
    await _databaseHelper.updateTask(task);
  }

  @override
  Future<void> deleteTask(int id) async {
    await _databaseHelper.deleteTask(id);
  }

  @override
  Future<int> clearCompletedTasks() => _databaseHelper.deleteCompletedTasks();

  @override
  Future<List<TaskCategory>> fetchCategories() =>
      _databaseHelper.getAllCategories();

  @override
  Future<TaskCategory> createCategory(TaskCategory category) async {
    final int id = await _databaseHelper.insertCategory(category);
    return category.copyWith(id: id);
  }

  @override
  Future<void> updateCategory(TaskCategory category) async {
    await _databaseHelper.updateCategory(category);
  }

  @override
  Future<void> deleteCategory(int id) async {
    await _databaseHelper.deleteCategory(id);
  }
}
