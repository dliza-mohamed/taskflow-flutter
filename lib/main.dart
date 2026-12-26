import 'package:material_ui/material_ui.dart';

import 'controllers/task_controller.dart';
import 'repositories/task_repository.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final NotificationService notificationService = NotificationService.instance;
  await notificationService.initialize();

  final TaskRepository repository = SqliteTaskRepository();
  final TaskController controller = TaskController(
    repository: repository,
    notificationScheduler: notificationService,
  );
  await controller.loadInitialData();

  runApp(TaskManagerApp(controller: controller));
}

/// Widget racine de l'application de gestion des tâches personnelles.
class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({
    super.key,
    required this.controller,
  });

  final TaskController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final bool showWelcome = !controller.hasCompletedOnboarding;

        return MaterialApp(
          title: 'TaskFlow — Gestion de tâches',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: showWelcome
                ? WelcomeScreen(
                    key: const ValueKey<String>('welcome'),
                    onComplete: controller.setUserName,
                  )
                : HomeShell(
                    key: const ValueKey<String>('home'),
                    controller: controller,
                  ),
          ),
        );
      },
    );
  }
}
