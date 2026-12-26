# TaskFlow — Application de gestion des tâches personnelles (Projet 1)

Application mobile **Flutter / Dart** construite selon l'architecture **« Cockpit Quotidien »** en **4 onglets**, dans le cadre du module **Technologies Mobiles** (4ᵉ année Génie Informatique — École Polytechnique Privée d'Agadir, 2026/2027).

## Fonctionnalités principales

- **Écran d'accueil au premier lancement** (`WelcomeScreen`) : mise en page moderne séparée par une courbe fluide (zone claire illustrée + panneau vert foncé), champ unique « Nom d'utilisateur » enregistré dans `SharedPreferences` (sans mot de passe), animation d'entrée fondu/glissement et salutation dynamique selon l'heure (`Bonjour [Nom]`).
- **Architecture « Cockpit Quotidien » en 4 onglets** (`HomeShell` / `NavigationBar` Material 3) :
  1. **Aujourd'hui** (`TodayScreen`) : en-tête personnalisé avec **double jauge de progression** (jauge principale dédiée aux tâches du jour + mini-badge compact global), bandeau repliable **En retard** et liste des tâches du jour.
  2. **Tâches** (`TasksScreen`) : recherche instantanée, filtres combinés (état, priorité, catégorie), tri dynamique et **regroupement visuel par sections** (`En retard`, `Aujourd'hui`, `Demain`, `Cette semaine`, `Plus tard`, `Sans date`).
  3. **Dashboard** (`StatsScreen`) : tableau de bord **jour par jour** (`En retard`, `Aujourd'hui`, `Demain`, `Prochains jours`, `Sans date`) avec ratio `Terminées / Total`, mini barre de progression et listes dépliables (`ExpansionTile`), suivi de la **vue globale** (anneau circulaire, KPIs 2×2, répartition par priorité et par catégorie).
  4. **Catégories** (`CategoriesScreen`) : CRUD complet des catégories personnalisables (nom, couleur, icône) avec compteur de tâches restantes.
- **CRUD complet des tâches** : ajout, consultation détaillée, modification et suppression (confirmation, *swipe* latéral et annulation via `SnackBar`).
- **Date d'exécution (rappel) & notifications locales** : interrupteur dédié dans le formulaire, sélecteur date/heure avec raccourcis (`15 min avant`, `30 min avant`, `À l'échéance`), programmation automatique via `flutter_local_notifications` et `timezone` (**15 minutes avant** et **à l'heure exacte**), **icône cloche** sur les cartes ayant un rappel actif, et mise à jour/annulation automatique lors d'une modification, complétion ou suppression.
- **Persistance locale** : base **SQLite** `task_manager.db` (schéma **v2** avec migration `onUpgrade` ajoutant `reminder_enabled` et `reminder_at`) + préférences `SharedPreferences` (nom d'utilisateur et thème clair / sombre).

## Structure du projet

```text
lib/
├── main.dart                         # Point d'entrée, init notifications & onboarding
├── controllers/task_controller.dart  # ChangeNotifier + sections + DashboardDaySummary
├── database/database_helper.dart     # Singleton SQLite v2 (migration + seed 5 catégories / 8 tâches)
├── models/
│   ├── category.dart                 # Modèle TaskCategory (palette & icônes constantes)
│   ├── priority.dart                 # TaskPriority, TaskStatusFilter, TaskSortOption, TaskScheduleSection
│   └── task.dart                     # Modèle Task (dueDate, reminderEnabled, reminderAt, isOverdue)
├── repositories/task_repository.dart # Interface TaskRepository + SqliteTaskRepository
├── services/notification_service.dart# NotificationService (flutter_local_notifications + timezone)
├── screens/
│   ├── welcome_screen.dart           # Écran d'accueil au premier lancement
│   ├── home_shell.dart               # NavigationBar 4 onglets (Aujourd'hui, Tâches, Dashboard, Catégories)
│   ├── today_screen.dart             # Onglet 1 : Cockpit Quotidien
│   ├── tasks_screen.dart             # Onglet 2 : Recherche, filtres, tri & sections
│   ├── stats_screen.dart             # Onglet 3 : Dashboard jour par jour & vue globale
│   ├── categories_screen.dart        # Onglet 4 : CRUD des catégories
│   ├── task_form_screen.dart         # Formulaire Ajout / Modification + Rappel local
│   └── task_detail_screen.dart       # Vue détaillée (incluant état du rappel)
├── theme/app_theme.dart              # Thèmes Material Design 3 (clair & sombre)
├── utils/date_formatter.dart         # Formatage des dates & salutations en français
└── widgets/
    ├── category_badge.dart           # PriorityBadge & CategoryBadge
    ├── edit_user_name_dialog.dart    # Dialogue validé de modification du nom
    ├── empty_state.dart              # État vide réutilisable
    ├── filter_bar.dart               # Puces de filtres & menu de tri
    ├── summary_header.dart           # En-tête double jauge (jour vs global)
    └── task_card.dart                # Carte tâche (checkbox, swipe, badge rappel 🔔)
```

## Documentation & livrables

- [Cahier des charges](docs/cahier_des_charges.md)
- [Conception UML & modèle de données SQLite](docs/conception_uml.md)
- [Rapport technique](docs/rapport_technique.md)
- [Guide utilisateur](docs/guide_utilisateur.md)
- [Support de soutenance](docs/presentation_soutenance.md)

## Commandes utiles

```powershell
# Installer les dépendances
flutter pub get

# Analyser le code
flutter analyze

# Exécuter les tests unitaires et widgets
flutter test

# Lancer sur l'appareil ou l'émulateur Android connecté
flutter run

# Générer l'APK Android release
flutter build apk --release
```
