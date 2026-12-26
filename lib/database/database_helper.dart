import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category.dart';
import '../models/priority.dart';
import '../models/task.dart';

/// Gestionnaire singleton de la base de données locale SQLite (`task_manager.db`).
///
/// Tables :
/// - `categories` : catégories personnalisables des tâches
/// - `tasks` : tâches liées optionnellement à une catégorie (`ON DELETE SET NULL`)
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String databaseName = 'task_manager.db';
  static const int databaseVersion = 2;

  static const String tableCategories = 'categories';
  static const String tableTasks = 'tasks';

  Database? _database;

  /// Retourne l'instance active de la base (l'ouvre et l'initialise si besoin).
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String fullPath = p.join(dbPath, databaseName);

    return openDatabase(
      fullPath,
      version: databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Active les contraintes de clés étrangères dans SQLite.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Migration progressive du schéma SQLite pour préserver les données existantes.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE $tableTasks '
        'ADD COLUMN reminder_enabled INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $tableTasks ADD COLUMN reminder_at TEXT',
      );
    }
  }

  /// Crée le schéma initial et insère un jeu de données de démonstration.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableCategories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        color_value INTEGER NOT NULL,
        icon_code INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableTasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        due_date TEXT,
        reminder_enabled INTEGER NOT NULL DEFAULT 0,
        reminder_at TEXT,
        priority TEXT NOT NULL DEFAULT 'medium',
        category_id INTEGER,
        is_completed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES $tableCategories (id)
          ON DELETE SET NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tasks_category_id ON $tableTasks (category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_tasks_completed ON $tableTasks (is_completed)',
    );
    await db.execute(
      'CREATE INDEX idx_tasks_due_date ON $tableTasks (due_date)',
    );

    await _seedInitialData(db);
  }

  /// Insère les catégories par défaut et quelques tâches d'exemple réalistes.
  Future<void> _seedInitialData(Database db) async {
    final List<TaskCategory> defaultCategories = <TaskCategory>[
      TaskCategory(
        name: 'Études',
        colorValue: const Color(0xFF7C4DFF).toARGB32(),
        iconCodePoint: Icons.school_rounded.codePoint,
      ),
      TaskCategory(
        name: 'Travail',
        colorValue: const Color(0xFF3B6CF5).toARGB32(),
        iconCodePoint: Icons.work_rounded.codePoint,
      ),
      TaskCategory(
        name: 'Personnel',
        colorValue: const Color(0xFF00897B).toARGB32(),
        iconCodePoint: Icons.person_rounded.codePoint,
      ),
      TaskCategory(
        name: 'Courses',
        colorValue: const Color(0xFFEF6C00).toARGB32(),
        iconCodePoint: Icons.shopping_bag_rounded.codePoint,
      ),
      TaskCategory(
        name: 'Santé',
        colorValue: const Color(0xFFD81B60).toARGB32(),
        iconCodePoint: Icons.favorite_rounded.codePoint,
      ),
    ];

    final Map<String, int> categoryIds = <String, int>{};
    for (final TaskCategory category in defaultCategories) {
      final int id = await db.insert(tableCategories, category.toMap());
      categoryIds[category.name] = id;
    }

    final DateTime now = DateTime.now();
    DateTime atDayOffset(int days, int hour, int minute) {
      final DateTime day = now.add(Duration(days: days));
      return DateTime(day.year, day.month, day.day, hour, minute);
    }

    final List<Task> sampleTasks = <Task>[
      Task(
        title: 'Finaliser le rapport Flutter',
        description:
            'Ajouter les captures d’écran, le diagramme de classes UML et vérifier la bibliographie.',
        dueDate: atDayOffset(1, 18, 0),
        reminderEnabled: true,
        reminderAt: atDayOffset(1, 17, 30),
        priority: TaskPriority.high,
        categoryId: categoryIds['Études'],
        isCompleted: false,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      Task(
        title: 'Préparer la soutenance du mini-projet',
        description:
            'Structurer les diapositives et préparer une démonstration fluide sur Android.',
        dueDate: atDayOffset(3, 14, 30),
        reminderEnabled: true,
        reminderAt: atDayOffset(3, 14, 0),
        priority: TaskPriority.high,
        categoryId: categoryIds['Études'],
        isCompleted: false,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      Task(
        title: 'Réunion d’avancement hebdomadaire',
        description: 'Partager le compte rendu et les prochaines échéances.',
        dueDate: atDayOffset(0, 16, 0),
        reminderEnabled: true,
        reminderAt: atDayOffset(0, 15, 45),
        priority: TaskPriority.medium,
        categoryId: categoryIds['Travail'],
        isCompleted: false,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      Task(
        title: 'Faire les courses de la semaine',
        description: 'Fruits frais, légumes, pâtes complètes, eau et café.',
        dueDate: atDayOffset(0, 19, 30),
        priority: TaskPriority.low,
        categoryId: categoryIds['Courses'],
        isCompleted: false,
        createdAt: now.subtract(const Duration(hours: 12)),
        updatedAt: now.subtract(const Duration(hours: 12)),
      ),
      Task(
        title: 'Renouveler la carte de bibliothèque',
        description: 'Apporter la carte étudiante au guichet principal.',
        dueDate: atDayOffset(-1, 17, 0),
        priority: TaskPriority.medium,
        categoryId: categoryIds['Personnel'],
        isCompleted: false,
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
      Task(
        title: 'Séance de course à pied (30 min)',
        description: 'Échauffement de 5 minutes puis allure modérée.',
        dueDate: atDayOffset(0, 8, 30),
        priority: TaskPriority.low,
        categoryId: categoryIds['Santé'],
        isCompleted: true,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
      Task(
        title: 'Planifier les vacances d’été',
        description: 'Comparer les destinations et préparer le budget.',
        dueDate: atDayOffset(12, 11, 0),
        priority: TaskPriority.low,
        categoryId: categoryIds['Personnel'],
        isCompleted: false,
        createdAt: now.subtract(const Duration(hours: 6)),
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      Task(
        title: 'Lire un chapitre sur l’architecture mobile',
        description: 'Notes à intégrer dans le rapport technique.',
        priority: TaskPriority.low,
        categoryId: categoryIds['Études'],
        isCompleted: false,
        createdAt: now.subtract(const Duration(hours: 4)),
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
    ];

    for (final Task task in sampleTasks) {
      await db.insert(tableTasks, task.toMap());
    }
  }

  // ---------------------------- Catégories ----------------------------

  Future<List<TaskCategory>> getAllCategories() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      tableCategories,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(TaskCategory.fromMap).toList();
  }

  Future<int> insertCategory(TaskCategory category) async {
    final Database db = await database;
    return db.insert(
      tableCategories,
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> updateCategory(TaskCategory category) async {
    final Database db = await database;
    return db.update(
      tableCategories,
      category.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[category.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> deleteCategory(int id) async {
    final Database db = await database;
    return db.delete(
      tableCategories,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  // ------------------------------ Tâches ------------------------------

  Future<List<Task>> getAllTasks() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      tableTasks,
      orderBy: 'is_completed ASC, created_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<int> insertTask(Task task) async {
    final Database db = await database;
    return db.insert(tableTasks, task.toMap());
  }

  Future<int> updateTask(Task task) async {
    final Database db = await database;
    return db.update(
      tableTasks,
      task.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[task.id],
    );
  }

  Future<int> deleteTask(int id) async {
    final Database db = await database;
    return db.delete(
      tableTasks,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<int> deleteCompletedTasks() async {
    final Database db = await database;
    return db.delete(
      tableTasks,
      where: 'is_completed = ?',
      whereArgs: <Object?>[1],
    );
  }

  /// Ferme proprement la connexion SQLite (utile pour les tests / maintenance).
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
