# Support de soutenance — TaskFlow (Projet 1)

Plan recommandé pour une présentation de **8 à 10 minutes** (diapositives + démonstration en direct).

---

## Diapositive 1 — Page de garde
- Titre : **TaskFlow — Cockpit Quotidien de gestion des tâches**
- Projet 1 — Module *Technologies Mobiles* (4ᵉ année Génie Informatique, 2026/2027)
- École Polytechnique Privée d'Agadir

## Diapositive 2 — Contexte & Problématique
- Difficulté de suivre ses tâches quotidiennes, ses retards et ses échéances au milieu de multiples responsabilités.
- Objectif : une application mobile **100 % hors ligne**, rapide, motivante et proactive grâce aux notifications locales.

## Diapositive 3 — Architecture « Cockpit Quotidien » (4 onglets)
1. **Aujourd'hui** : salutation personnalisée, double jauge (jour vs global), bandeau repliable *En retard*.
2. **Tâches** : recherche instantanée, filtres combinés, tri dynamique et sections chronologiques.
3. **Dashboard** : suivi jour par jour avec cartes dépliables (`ExpansionTile`) + vue globale analytique.
4. **Catégories** : CRUD complet personnalisé (couleurs, icônes) avec compteurs de tâches.

## Diapositive 4 — Architecture logicielle & Stack technique
- Flutter 3.50, Dart 3.14, Material Design 3 (`material_ui`).
- Persistance : SQLite **v2** (`sqflite`, migration `onUpgrade`) + `SharedPreferences`.
- Notifications : `flutter_local_notifications` (23.2.0) + `timezone` (0.11.2) — rappels 15 min avant et à l'heure exacte.
- Séparation stricte : `Models` → `DatabaseHelper` → `Repository` → `NotificationService` → `TaskController` → `Screens / Widgets`.

## Diapositive 5 — Conception UML & Base de données
- Diagramme de classes et modèle relationnel (`categories` 1 — 0..* `tasks` avec `ON DELETE SET NULL`).
- Migration SQLite v1 → v2 ajoutant `reminder_enabled` et `reminder_at`.
- Diagramme de séquence d'ajout de tâche avec programmation des notifications.

## Diapositive 6 — Scénario de démonstration en direct
1. **Premier lancement** : présenter l'écran d'accueil fluide, saisir son nom et cliquer sur *Commencer*.
2. **Cockpit Aujourd'hui** : montrer la double jauge (`Progression d'aujourd'hui` vs `GLOBAL`), déplier le bandeau *En retard* et modifier son nom depuis l'en-tête.
3. **Ajout avec rappel** : créer une tâche, activer l'interrupteur de rappel, montrer l'icône cloche sur la carte.
4. **Onglet Tâches** : montrer le regroupement par sections (`En retard`, `Aujourd'hui`, `Demain`, `Cette semaine`, `Plus tard`, `Sans date`), filtrer et rechercher.
5. **Onglet Dashboard** : déplier les cartes jour par jour, cocher une tâche et montrer la mise à jour instantanée des ratios et graphiques globaux.
6. **Catégories & Thème** : créer une catégorie personnalisée et basculer en mode sombre.
7. **Persistance** : fermer puis relancer l'application pour prouver la sauvegarde SQLite & `SharedPreferences` (l'écran d'accueil ne réapparaît pas).

## Diapositive 7 — Qualité, Tests & Build Android
- Tests unitaires (`task_controller_test.dart`) via `InMemoryTaskRepository` et `FakeNotificationScheduler`.
- Tests de widgets (`widget_test.dart`) couvrant l'écran d'accueil, les 4 onglets, le formulaire avec rappel et le filtrage.
- `flutter analyze` sans erreur ni avertissement et APK Android release compilé (`compileSdk = 37`, *desugaring* activé).

## Diapositive 8 — Bilan & Perspectives
- **Bilan** : toutes les exigences du cahier des charges et l'architecture Cockpit Quotidien sont opérationnelles.
- **Évolutions possibles** : tâches récurrentes, sous-tâches, synchronisation cloud (Firebase), widgets écran d'accueil Android.
