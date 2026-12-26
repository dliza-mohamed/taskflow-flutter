# Cahier des charges — TaskFlow (Projet 1 : Task Manager)

**Module** : Technologies Mobiles — 4ᵉ année Génie Informatique (2026/2027)  
**Établissement** : École Polytechnique Privée d'Agadir  
**Durée** : 3 semaines  
**Technologies** : Dart, Flutter (Material 3), SQLite (`sqflite`), `shared_preferences`, `flutter_local_notifications`, `timezone`

---

## 1. Contexte et expression du besoin

Les étudiants et professionnels gèrent au quotidien de nombreuses activités académiques, professionnelles et personnelles. Sans outil centralisé, clair et disponible hors ligne, le suivi des priorités, des échéances et des rappels devient difficile.

**TaskFlow** répond à ce besoin en proposant une application mobile structurée en **« Cockpit Quotidien »** (4 onglets), 100 % fonctionnelle hors ligne grâce à un stockage local **SQLite** et un système de **notifications locales programmées**.

## 2. Objectifs du projet

- Permettre à l'utilisateur de piloter ses tâches du jour dès l'ouverture grâce à un cockpit clair et personnalisé (`Bonjour [Nom]`).
- Garantir la persistance locale des données et des préférences après fermeture de l'application.
- Rappeler proactivement les tâches planifiées grâce à des notifications locales automatiques (**15 min avant** et **à l'heure exacte**).
- Respecter les principes **Material Design 3** (modes clair et sombre) et les bonnes pratiques d'architecture Dart/Flutter.

## 3. Utilisateur cible

Utilisateur individuel (étudiant, salarié ou particulier) souhaitant planifier, prioriser, recevoir des rappels et suivre l'avancement quotidien et global de ses tâches sur Android.

## 4. Fonctionnalités principales

| Réf. | Fonctionnalité | Description | Statut |
|---|---|---|---|
| F1 | Accueil premier lancement | Écran minimaliste (`WelcomeScreen`) sans mot de passe, courbe fluide, champ « Nom d'utilisateur » enregistré dans `SharedPreferences`, modifiable depuis l'en-tête. | Réalisé |
| F2 | Cockpit « Aujourd'hui » (Onglet 1) | Salutation selon l'heure, **double jauge** (tâches du jour vs progression globale), bandeau repliable **En retard** et liste des tâches du jour. | Réalisé |
| F3 | Liste structurée « Tâches » (Onglet 2) | Recherche instantanée, filtres combinés (état, priorité, catégorie), tri dynamique et regroupement visuel par sections (`En retard`, `Aujourd'hui`, `Demain`, `Cette semaine`, `Plus tard`, `Sans date`). | Réalisé |
| F4 | Tableau de bord « Dashboard » (Onglet 3) | Cartes récapitulatives **jour par jour** (`En retard`, `Aujourd'hui`, `Demain`, `Prochains jours`, `Sans date`) avec ratio, barre de progression et `ExpansionTile` + vue globale (anneau circulaire, KPIs, priorité, catégorie). | Réalisé |
| F5 | Gestion des catégories (Onglet 4) | CRUD complet des catégories personnalisables (nom, couleur, icône) avec compteur de tâches restantes et filtrage rapide. | Réalisé |
| F6 | CRUD complet des tâches | Ajout, consultation détaillée, modification et suppression (confirmation, *swipe* latéral et annulation via `SnackBar`). | Réalisé |
| F7 | Date d'exécution & notifications locales | Interrupteur de rappel dans le formulaire, sélecteur date/heure et raccourcis (`15 min avant`, `30 min avant`, `À l'échéance`). Notifications locales programmées **15 min avant** et **à l'heure exacte**, badge cloche sur les cartes, mise à jour/annulation automatique. | Réalisé |
| F8 | Thème clair / sombre | Bascule manuelle persistée localement via `SharedPreferences`. | Réalisé |

## 5. Contraintes techniques

- Langage : **Dart 3** (`>=3.14.3`) avec le framework **Flutter** (`>=3.47.0`, testé sur **3.50.3**).
- Interface : **Material Design 3** via `material_ui`.
- Android : `compileSdk = 37`, `coreLibraryDesugaring` activé (`desugar_jdk_libs:2.1.4`), permissions `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `VIBRATE`.
- Persistance : **SQLite** `task_manager.db` (version 2 avec migration progressive `onUpgrade`) + **`SharedPreferences`**.
- Qualité : `flutter analyze` sans avertissement ni erreur, tests unitaires et tests de widgets automatisés (`flutter test`).

## 6. Planning prévisionnel (3 semaines)

| Période | Phase | Livrables |
|---|---|---|
| Semaine 1 | Analyse et conception | Cahier des charges, diagrammes UML, schéma SQLite, maquettes et initialisation Flutter. |
| Semaine 2 | Développement | Modèles, SQLite v2, repository, contrôleur réactif, notifications locales, écran d'accueil et 4 onglets « Cockpit Quotidien ». |
| Semaine 3 | Tests et finalisation | Tests unitaires/widgets, validation de la persistance, compilation APK Android release, rapport technique, guide utilisateur et support de soutenance. |
