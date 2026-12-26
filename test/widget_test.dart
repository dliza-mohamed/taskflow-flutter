import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:projet1/controllers/task_controller.dart';
import 'package:projet1/main.dart';
import 'package:projet1/models/category.dart';
import 'package:projet1/models/priority.dart';
import 'package:projet1/models/task.dart';

import 'task_controller_test.dart';

void main() {
  Future<TaskController> createSeededController({
    String? userName = 'Mohamed',
  }) async {
    final InMemoryTaskRepository repository = InMemoryTaskRepository();
    final DateTime now = DateTime.now();
    final DateTime todayAt18 = DateTime(now.year, now.month, now.day, 18, 0);

    repository.seedCategories(<TaskCategory>[
      TaskCategory(
        id: 1,
        name: 'Études',
        colorValue: 0xFF7C4DFF,
        iconCodePoint: Icons.school_rounded.codePoint,
      ),
      TaskCategory(
        id: 2,
        name: 'Personnel',
        colorValue: 0xFF00897B,
        iconCodePoint: Icons.person_rounded.codePoint,
      ),
    ]);

    repository.seedTasks(<Task>[
      Task(
        id: 1,
        title: 'Finaliser le rapport',
        description: 'Inclure les captures',
        dueDate: todayAt18,
        reminderEnabled: true,
        reminderAt: DateTime(now.year, now.month, now.day, 17, 30),
        priority: TaskPriority.high,
        categoryId: 1,
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
      ),
      Task(
        id: 2,
        title: 'Faire du sport',
        dueDate: todayAt18,
        priority: TaskPriority.low,
        categoryId: 2,
        isCompleted: true,
        createdAt: now,
        updatedAt: now,
      ),
      Task(
        id: 3,
        title: 'Rendre le livre',
        dueDate: now.subtract(const Duration(days: 2)),
        priority: TaskPriority.medium,
        categoryId: 2,
        isCompleted: false,
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
      Task(
        id: 4,
        title: 'Préparer les slides',
        dueDate: now.add(const Duration(days: 1)),
        priority: TaskPriority.high,
        categoryId: 1,
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
      ),
    ]);

    final TaskController controller = TaskController(
      repository: repository,
      persistPreferences: false,
      initialUserName: userName,
    );
    await controller.loadInitialData();
    return controller;
  }

  testWidgets('Écran d’accueil affiché au premier lancement puis Cockpit Aujourd’hui', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final TaskController controller = await createSeededController(
      userName: null,
    );
    await tester.pumpWidget(TaskManagerApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Commencer'), findsOneWidget);

    // Validation champ vide
    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();
    expect(
      find.text("Veuillez saisir votre nom d'utilisateur."),
      findsOneWidget,
    );

    // Saisie du nom et entrée dans le Cockpit Quotidien
    await tester.enterText(
      find.widgetWithText(TextFormField, "Nom d'utilisateur"),
      'Mohamed',
    );
    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Mohamed'), findsOneWidget);
    expect(find.text("Progression d'aujourd'hui"), findsOneWidget);
    expect(find.text('GLOBAL'), findsOneWidget);
    expect(find.text('En retard (1)'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_active_rounded), findsWidgets);

    // Modification du nom depuis l'en-tête
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, "Nom d'utilisateur"),
      'Salma',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Salma'), findsWidgets);
    expect(find.text('Nom mis à jour : Salma'), findsOneWidget);
    expect(controller.userName, 'Salma');
  });

  testWidgets('Onglet Tâches regroupe par sections et filtre par état', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final TaskController controller = await createSeededController();
    await tester.pumpWidget(TaskManagerApp(controller: controller));
    await tester.pumpAndSettle();

    // Navigation vers l'onglet Tâches
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tâches'));
    await tester.pumpAndSettle();

    expect(find.text('Mes tâches'), findsOneWidget);
    expect(find.text('Finaliser le rapport'), findsOneWidget);
    expect(find.text('Préparer les slides'), findsOneWidget);
    expect(find.text('Demain'), findsOneWidget);

    // Filtre "Terminées"
    await tester.tap(find.widgetWithText(ChoiceChip, 'Terminées'));
    await tester.pumpAndSettle();

    expect(find.text('Faire du sport'), findsOneWidget);
    expect(find.text('Finaliser le rapport'), findsNothing);
  });

  testWidgets('Ajoute une nouvelle tâche avec validation et option de rappel', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final TaskController controller = await createSeededController();
    await tester.pumpWidget(TaskManagerApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nouvelle tâche'));
    await tester.pumpAndSettle();

    final Finder formScrollable = find.byType(Scrollable).first;

    // Soumission vide -> message de validation
    await tester.scrollUntilVisible(
      find.text('Créer la tâche'),
      300,
      scrollable: formScrollable,
    );
    await tester.tap(find.text('Créer la tâche'));
    await tester.pumpAndSettle();
    expect(
      find.text('Veuillez saisir un titre pour la tâche.'),
      findsOneWidget,
    );

    // Remonter jusqu'au champ Titre
    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Titre *'),
      -300,
      scrollable: formScrollable,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre *'),
      'Préparer la démo Android',
    );
    await tester.scrollUntilVisible(
      find.text('Activer un rappel local'),
      250,
      scrollable: formScrollable,
    );
    await tester.tap(find.text('Activer un rappel local'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Créer la tâche'),
      300,
      scrollable: formScrollable,
    );
    await tester.tap(find.text('Créer la tâche'));
    await tester.pumpAndSettle();

    expect(find.text('Préparer la démo Android'), findsOneWidget);
    expect(controller.totalCount, 5);
    expect(
      controller.allTasks
          .firstWhere((t) => t.title == 'Préparer la démo Android')
          .reminderEnabled,
      isTrue,
    );
  });

  testWidgets('Navigation sur les 4 onglets (Aujourd’hui, Tâches, Dashboard, Catégories)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final TaskController controller = await createSeededController();
    await tester.pumpWidget(TaskManagerApp(controller: controller));
    await tester.pumpAndSettle();

    // Onglet 3 : Dashboard
    await tester.tap(find.widgetWithText(NavigationDestination, 'Dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('Suivi jour par jour'), findsOneWidget);
    expect(find.text('Prochains jours'), findsOneWidget);
    expect(find.text('Sans date'), findsOneWidget);
    expect(find.text('Vue globale'), findsOneWidget);
    expect(find.text('Progression globale'), findsOneWidget);

    // Onglet 4 : Catégories
    await tester.tap(find.widgetWithText(NavigationDestination, 'Catégories'));
    await tester.pumpAndSettle();
    expect(find.text('Études'), findsOneWidget);
    expect(find.text('Personnel'), findsOneWidget);
  });
}
