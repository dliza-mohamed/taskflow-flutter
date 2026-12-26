# Rapport technique — TaskFlow (Projet 1)

## 1. Architecture logicielle (« Cockpit Quotidien »)

L'application adopte une **architecture en couches** claire séparant strictement la présentation, la gestion d'état, les services système et la persistance locale :

```text
lib/
├── main.dart                         # Point d'entrée, init SQLite/notifications & onboarding
├── models/                           # Modèles immuables & énumérations
│   ├── priority.dart                 # TaskPriority, TaskStatusFilter, TaskSortOption, TaskScheduleSection
│   ├── category.dart                 # TaskCategory (palette & icônes constantes)
│   └── task.dart                     # Task (reminderEnabled, reminderAt, effectiveReminderTime, isOverdue)
├── database/
│   └── database_helper.dart          # Singleton SQLite v2 (migration onUpgrade, index, seed démo)
├── repositories/
│   └── task_repository.dart          # Interface TaskRepository + SqliteTaskRepository
├── services/
│   └── notification_service.dart     # TaskNotificationScheduler + NotificationService
├── controllers/
│   └── task_controller.dart          # ChangeNotifier : état, filtres, sections, DashboardDaySummary
├── theme/
│   └── app_theme.dart                # Thèmes clair & sombre Material Design 3
├── utils/
│   └── date_formatter.dart           # Formatage des dates & salutations en français
├── widgets/                          # Composants UI réutilisables
│   ├── category_badge.dart           # PriorityBadge & CategoryBadge
│   ├── edit_user_name_dialog.dart    # Dialogue validé (StatefulWidget) d'édition du nom
│   ├── empty_state.dart              # État vide configurable
│   ├── filter_bar.dart               # Puces de filtres & menu de tri
│   ├── summary_header.dart           # En-tête double jauge (jour vs global)
│   └── task_card.dart                # Carte interactive (checkbox, swipe, cloche 🔔)
└── screens/                          # Écrans & navigation en 4 onglets
    ├── welcome_screen.dart           # Écran d'accueil au premier lancement
    ├── home_shell.dart               # NavigationBar (Aujourd'hui, Tâches, Dashboard, Catégories)
    ├── today_screen.dart             # Onglet 1 : Cockpit Quotidien & bandeau « En retard »
    ├── tasks_screen.dart             # Onglet 2 : Recherche, filtres, tri & sections chronologiques
    ├── stats_screen.dart             # Onglet 3 : Dashboard jour par jour & vue globale
    ├── categories_screen.dart        # Onglet 4 : CRUD des catégories
    ├── task_form_screen.dart         # Formulaire Ajout / Modification + Rappel local
    └── task_detail_screen.dart       # Vue détaillée (incluant état du rappel)
```

### Points forts de l'architecture
1. **Découplage & testabilité** : les interfaces `TaskRepository` et `TaskNotificationScheduler` permettent d'exécuter l'intégralité des tests unitaires et widgets en mémoire (`InMemoryTaskRepository` et `FakeNotificationScheduler`).
2. **Séparation visuelle nette** : les composants d'interface (`SummaryHeader`, `TaskCard`, `FilterBar`, `EditUserNameDialog`) sont réutilisés dans plusieurs onglets.
3. **Migration SQLite sans perte de données** : le passage à la version **v2** ajoute les colonnes `reminder_enabled` et `reminder_at` via `onUpgrade`.

---

## 2. Choix technologiques

| Technologie / Package | Rôle | Justification |
|---|---|---|
| **Flutter 3.50 / Dart 3.14** | Framework & langage | Exigence du cahier des charges, rendu natif Android. |
| **`material_ui`** | Composants Material Design 3 | Package officiel du projet Flutter 3.47+. |
| **`sqflite`** | Base de données locale SQLite | Stockage relationnel persistant, indexé, clés étrangères `ON DELETE SET NULL`. |
| **`path`** | Chemins système | Construction fiable du chemin `task_manager.db`. |
| **`shared_preferences`** | Préférences légères | Persistance du nom d'utilisateur (`user_name`) et du thème (`is_dark_mode`). |
| **`flutter_local_notifications` (23.2.0)** | Notifications locales | Rappels programmés hors ligne **15 min avant** et **à l'heure exacte**. |
| **`timezone` (0.11.2)** | Horodatage UTC absolu | Fiabilité des rappels quel que soit le fuseau horaire système. |

---

## 3. Difficultés rencontrées et solutions apportées

1. **Cycle de vie du `TextEditingController` dans un `AlertDialog`**  
   *Problème* : appeler `controller.dispose()` juste après `await showDialog(...)` déclenchait une exception pendant l'animation de fermeture du dialogue.  
   *Solution* : extraction d'un `StatefulWidget` dédié (`_EditUserNameDialog` dans `edit_user_name_dialog.dart`) qui libère le contrôleur dans son propre `dispose()`.

2. **Compatibilité Android avec `flutter_local_notifications` v23.2.0**  
   *Problème* : erreurs `checkReleaseAarMetadata` et absence de support Java 8+ `java.time`.  
   *Solution* : passage à `compileSdk = 37`, activation de `isCoreLibraryDesugaringEnabled = true` (`desugar_jdk_libs:2.1.4`) et déclaration des permissions et receivers de boot dans `AndroidManifest.xml`.

3. **Fiabilité des notifications malgré les fuseaux horaires**  
   *Solution* : conversion systématique de l'heure locale de rappel vers son instant UTC absolu (`tz.TZDateTime.from(scheduledDate.toUtc(), tz.UTC)`), sans dépendre d'un plugin natif de fuseau horaire additionnel.

4. **Doublons visuels entre « En retard » et « Aujourd'hui »**  
   *Solution* : dans l'onglet **Aujourd'hui**, le bandeau repliable `En retard` regroupe uniquement les tâches échues **avant** le début du jour (`overdueBeforeTodayTasks`), tandis que la jauge du jour reflète exactement les tâches prévues aujourd'hui (`todayTasks`).

5. **Tree-shaking des icônes en compilation release**  
   *Solution* : résolution des icônes de catégories depuis une liste statique d'instances constantes (`TaskCategory.availableIcons`).

---

## 4. Stratégie de tests & validation

- **Tests unitaires (`test/task_controller_test.dart`)** : sérialisation `Task` (incluant `reminder_enabled` / `reminder_at`), calcul `isOverdueAt`, formatage `DateFormatter`, statistiques, filtres, CRUD, regroupement `groupTasksBySection`, `buildDashboardSummaries`, sauvegarde du nom d'utilisateur et cycle de vie des rappels (programmation / annulation / identifiants uniques).
- **Tests de widgets (`test/widget_test.dart`)** : écran d'accueil au premier lancement + validation + transition vers le cockpit `Aujourd'hui`, édition du nom, double jauge, bandeau repliable `En retard`, badge cloche, regroupement par sections dans `Tâches`, création avec rappel activé, et navigation sur les **4 onglets**.
- **Analyse statique** : `flutter analyze` validé sans erreur ni avertissement.
