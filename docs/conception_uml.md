# Conception UML & Modèle de données — TaskFlow

## 1. Diagramme de cas d'utilisation

```mermaid
flowchart LR
    User(["Utilisateur"])

    subgraph App["Application TaskFlow — Cockpit Quotidien"]
        UC0["Saisir / modifier son nom d'utilisateur"]
        UC1["Consulter le cockpit Aujourd'hui (double jauge & retards)"]
        UC2["Consulter les tâches par sections, filtrer, rechercher & trier"]
        UC3["Consulter le Dashboard jour par jour & la vue globale"]
        UC4["Ajouter / modifier une tâche & activer un rappel"]
        UC5["Supprimer une tâche (avec Annuler)"]
        UC6["Marquer une tâche terminée / à faire"]
        UC7["Recevoir des notifications locales (15 min avant & à l'heure)"]
        UC8["Gérer les catégories (CRUD)"]
        UC9["Basculer le thème clair / sombre"]
    end

    User --> UC0
    User --> UC1
    User --> UC2
    User --> UC3
    User --> UC4
    User --> UC5
    User --> UC6
    User --> UC8
    User --> UC9
    UC4 -.->|include| UC7
```

---

## 2. Diagramme de classes

```mermaid
classDiagram
    class TaskPriority {
        <<enumeration>>
        low
        medium
        high
        +String dbValue
        +String label
        +int weight
        +Color color
        +IconData icon
        +fromDbValue(String?) TaskPriority
    }

    class TaskScheduleSection {
        <<enumeration>>
        overdue
        today
        tomorrow
        thisWeek
        later
        noDate
        +String label
        +IconData icon
        +Color color
    }

    class TaskCategory {
        +int? id
        +String name
        +int colorValue
        +int iconCodePoint
        +Color color
        +IconData icon
        +copyWith(...) TaskCategory
        +toMap() Map
        +fromMap(Map) TaskCategory
    }

    class Task {
        +int? id
        +String title
        +String description
        +DateTime? dueDate
        +bool reminderEnabled
        +DateTime? reminderAt
        +TaskPriority priority
        +int? categoryId
        +bool isCompleted
        +DateTime createdAt
        +DateTime updatedAt
        +bool isOverdue
        +bool isDueToday
        +DateTime? effectiveReminderTime
        +bool hasActiveReminder
        +isOverdueAt(DateTime) bool
        +copyWith(...) Task
        +toMap() Map
        +fromMap(Map) Task
    }

    class DashboardDaySummary {
        +String title
        +String subtitle
        +IconData icon
        +Color color
        +List~Task~ tasks
        +int totalCount
        +int completedCount
        +double completionRate
    }

    class TaskNotificationScheduler {
        <<interface>>
        +initialize() Future~void~
        +scheduleTaskReminders(Task) Future~void~
        +cancelTaskReminders(int) Future~void~
        +syncAllReminders(List~Task~) Future~void~
    }

    class NotificationService {
        +NotificationService instance$
        +preReminderId(int) int
        +exactTimeId(int) int
    }

    class TaskRepository {
        <<interface>>
        +fetchTasks() Future~List~Task~~
        +createTask(Task) Future~Task~
        +updateTask(Task) Future~void~
        +deleteTask(int) Future~void~
        +clearCompletedTasks() Future~int~
        +fetchCategories() Future~List~TaskCategory~~
        +createCategory(TaskCategory) Future~TaskCategory~
        +updateCategory(TaskCategory) Future~void~
        +deleteCategory(int) Future~void~
    }

    class SqliteTaskRepository {
        -DatabaseHelper _databaseHelper
    }

    class DatabaseHelper {
        +DatabaseHelper instance$
        +int databaseVersion$
        -Database? _database
        +database Future~Database~
        -_onUpgrade(Database, int, int) Future~void~
        +getAllTasks() Future~List~Task~~
        +insertTask(Task) Future~int~
        +updateTask(Task) Future~int~
        +deleteTask(int) Future~int~
        +getAllCategories() Future~List~TaskCategory~~
    }

    class TaskController {
        -TaskRepository _repository
        -TaskNotificationScheduler _notificationScheduler
        -String? _userName
        -bool _isDarkMode
        +List~Task~ todayTasks
        +List~Task~ overdueBeforeTodayTasks
        +double todayCompletionRate
        +double completionRate
        +bool hasCompletedOnboarding
        +setUserName(String) Future~void~
        +groupTasksBySection(List~Task~) Map
        +buildDashboardSummaries() List~DashboardDaySummary~
        +addTask(...) Future~Task~
        +updateTask(Task) Future~void~
        +toggleTaskCompleted(Task) Future~void~
        +deleteTask(Task) Future~void~
        +restoreTask(Task) Future~Task~
    }

    Task "0..*" --> "0..1" TaskCategory : appartient à
    Task --> TaskPriority : possède
    SqliteTaskRepository ..|> TaskRepository : implémente
    SqliteTaskRepository --> DatabaseHelper : utilise
    NotificationService ..|> TaskNotificationScheduler : implémente
    TaskController --> TaskRepository : dépend de
    TaskController --> TaskNotificationScheduler : programme
    TaskController ..> DashboardDaySummary : produit
    TaskController ..> TaskScheduleSection : classe selon
```

---

## 3. Schéma relationnel SQLite (`task_manager.db` — version 2)

```mermaid
erDiagram
    CATEGORIES ||--o{ TASKS : "classifie (ON DELETE SET NULL)"

    CATEGORIES {
        INTEGER id PK "AUTOINCREMENT"
        TEXT name UK "NOT NULL"
        INTEGER color_value "NOT NULL (ARGB)"
        INTEGER icon_code "NOT NULL"
    }

    TASKS {
        INTEGER id PK "AUTOINCREMENT"
        TEXT title "NOT NULL"
        TEXT description "NOT NULL DEFAULT ''"
        TEXT due_date "NULLABLE (ISO-8601)"
        INTEGER reminder_enabled "NOT NULL DEFAULT 0 (0 ou 1)"
        TEXT reminder_at "NULLABLE (ISO-8601)"
        TEXT priority "NOT NULL ('low'|'medium'|'high')"
        INTEGER category_id FK "NULLABLE"
        INTEGER is_completed "NOT NULL (0 ou 1)"
        TEXT created_at "NOT NULL (ISO-8601)"
        TEXT updated_at "NOT NULL (ISO-8601)"
    }
```

### Migration v1 → v2 (`_onUpgrade`)
- `ALTER TABLE tasks ADD COLUMN reminder_enabled INTEGER NOT NULL DEFAULT 0;`
- `ALTER TABLE tasks ADD COLUMN reminder_at TEXT;`

### Index créés
- `idx_tasks_category_id` sur `tasks(category_id)`
- `idx_tasks_completed` sur `tasks(is_completed)`
- `idx_tasks_due_date` sur `tasks(due_date)`

### Données de démonstration initiales (`onCreate`)
- **5 catégories** : `Études`, `Travail`, `Personnel`, `Courses`, `Santé`.
- **8 tâches** couvrant toutes les sections (`En retard`, `Aujourd'hui`, `Demain`, `Cette semaine`, `Plus tard`, `Sans date`), tous les niveaux de priorité et 3 rappels actifs pré-configurés.

---

## 4. Diagramme de séquence — Ajout d'une tâche avec rappel local

```mermaid
sequenceDiagram
    actor U as Utilisateur
    participant UI as TaskFormScreen
    participant C as TaskController
    participant R as SqliteTaskRepository
    participant DB as DatabaseHelper (SQLite)
    participant N as NotificationService

    U->>UI: Remplit le titre, l'échéance et active le rappel
    UI->>UI: Form.validate()
    UI->>C: addTask(..., reminderEnabled: true, reminderAt)
    C->>R: createTask(newTask)
    R->>DB: insertTask(task)
    DB-->>R: id auto-incrémenté
    R-->>C: Task sauvegardée (avec id)
    C->>N: scheduleTaskReminders(created)
    N->>N: cancelTaskReminders(id)
    N->>N: zonedSchedule (15 min avant + à l'heure exacte)
    C->>C: notifyListeners()
    C-->>UI: Future complété
    UI-->>U: Retour à l'écran + badge cloche 🔔 affiché
```
