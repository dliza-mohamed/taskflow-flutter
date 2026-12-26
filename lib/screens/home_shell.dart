import 'package:material_ui/material_ui.dart';

import '../controllers/task_controller.dart';
import 'categories_screen.dart';
import 'stats_screen.dart';
import 'task_form_screen.dart';
import 'tasks_screen.dart';
import 'today_screen.dart';

/// Coquille de navigation principale « Cockpit Quotidien » en 4 onglets :
/// 1. Aujourd'hui
/// 2. Tâches
/// 3. Dashboard
/// 4. Catégories
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
  });

  final TaskController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const List<String> _titles = <String>[
    "Aujourd'hui",
    'Mes tâches',
    'Dashboard',
    'Catégories',
  ];

  Future<void> _onFabPressed() async {
    if (_selectedIndex == 3) {
      final bool? created = await showAddCategorySheet(
        context,
        widget.controller,
      );
      if (created == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catégorie ajoutée.')),
        );
      }
      return;
    }

    final DateTime? defaultDueDate = _selectedIndex == 0
        ? DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
            18,
            0,
          )
        : null;

    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TaskFormScreen(
          controller: widget.controller,
          preselectedCategoryId: _selectedIndex == 1
              ? widget.controller.categoryFilterId
              : null,
          preselectedDueDate: defaultDueDate,
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tâche ajoutée avec succès.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        final TaskController controller = widget.controller;

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_selectedIndex]),
            actions: <Widget>[
              IconButton(
                tooltip: controller.isDarkMode
                    ? 'Passer en mode clair'
                    : 'Passer en mode sombre',
                icon: Icon(
                  controller.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                onPressed: controller.toggleTheme,
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: _buildBody(controller),
          floatingActionButton: _selectedIndex == 2
              ? null
              : FloatingActionButton.extended(
                  onPressed: _onFabPressed,
                  icon: Icon(
                    _selectedIndex == 3
                        ? Icons.create_new_folder_outlined
                        : Icons.add_rounded,
                  ),
                  label: Text(
                    _selectedIndex == 3 ? 'Catégorie' : 'Nouvelle tâche',
                  ),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const <NavigationDestination>[
              NavigationDestination(
                icon: Icon(Icons.today_outlined),
                selectedIcon: Icon(Icons.today_rounded),
                label: "Aujourd'hui",
              ),
              NavigationDestination(
                icon: Icon(Icons.task_alt_outlined),
                selectedIcon: Icon(Icons.task_alt_rounded),
                label: 'Tâches',
              ),
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.folder_outlined),
                selectedIcon: Icon(Icons.folder_rounded),
                label: 'Catégories',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(TaskController controller) {
    if (controller.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement de vos tâches...'),
          ],
        ),
      );
    }

    if (controller.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                controller.errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: controller.loadInitialData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    switch (_selectedIndex) {
      case 0:
        return TodayScreen(controller: controller);
      case 1:
        return TasksScreen(controller: controller);
      case 2:
        return StatsScreen(controller: controller);
      case 3:
        return CategoriesScreen(
          controller: controller,
          onSelectCategory: (int categoryId) {
            controller.clearFilters();
            controller.setCategoryFilter(categoryId);
            setState(() => _selectedIndex = 1);
          },
        );
      default:
        return TodayScreen(controller: controller);
    }
  }
}
