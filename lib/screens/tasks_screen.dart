import 'package:material_ui/material_ui.dart';

import '../controllers/task_controller.dart';
import '../models/priority.dart';
import '../models/task.dart';
import '../widgets/empty_state.dart';
import '../widgets/filter_bar.dart';
import '../widgets/task_card.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

/// Onglet 2 — « Tâches ».
///
/// Conserve la recherche instantanée, les filtres combinés (état, priorité,
/// catégorie) et le tri dynamique, tout en regroupant visuellement les tâches
/// par sections chronologiques (`En retard`, `Aujourd'hui`, `Demain`,
/// `Cette semaine`, `Plus tard`, `Sans date`).
class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.controller,
  });

  final TaskController controller;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.controller.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openTaskForm([Task? task]) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TaskFormScreen(
          controller: widget.controller,
          initialTask: task,
          preselectedCategoryId: task == null
              ? widget.controller.categoryFilterId
              : null,
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            task == null
                ? 'Tâche ajoutée avec succès.'
                : 'Tâche mise à jour.',
          ),
        ),
      );
    }
  }

  void _openTaskDetail(Task task) {
    if (task.id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailScreen(
          controller: widget.controller,
          taskId: task.id!,
        ),
      ),
    );
  }

  Future<bool> _confirmAndDeleteTask(Task task) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Supprimer la tâche ?'),
          content: Text(
            'Voulez-vous vraiment supprimer « ${task.title} » ?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return false;

    final Task backup = task;
    await widget.controller.deleteTask(task);
    if (!mounted) return true;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('« ${backup.title} » supprimée.'),
          action: SnackBarAction(
            label: 'Annuler',
            onPressed: () {
              widget.controller.restoreTask(backup);
            },
          ),
        ),
      );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final TaskController controller = widget.controller;
    final List<Task> tasks = controller.filteredTasks;
    final Map<TaskScheduleSection, List<Task>> grouped =
        controller.groupTasksBySection(tasks);
    final List<TaskScheduleSection> nonEmptySections = TaskScheduleSection
        .values
        .where((TaskScheduleSection s) => grouped[s]!.isNotEmpty)
        .toList();

    return RefreshIndicator(
      onRefresh: controller.loadInitialData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: controller.setSearchQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Rechercher une tâche ou une catégorie...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        controller.setSearchQuery('');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          FilterBar(
            statusFilter: controller.statusFilter,
            priorityFilter: controller.priorityFilter,
            categoryFilterId: controller.categoryFilterId,
            categories: controller.categories,
            sortOption: controller.sortOption,
            hasActiveFilters: controller.hasActiveFilters,
            onStatusChanged: controller.setStatusFilter,
            onPriorityChanged: controller.setPriorityFilter,
            onCategoryChanged: controller.setCategoryFilter,
            onSortChanged: controller.setSortOption,
            onClearFilters: () {
              _searchController.clear();
              controller.clearFilters();
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Text(
                '${tasks.length} tâche${tasks.length > 1 ? 's' : ''}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (controller.completedCount > 0)
                TextButton.icon(
                  onPressed: () async {
                    final int removed = await controller.clearCompletedTasks();
                    if (!context.mounted || removed == 0) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '$removed tâche${removed > 1 ? 's' : ''} terminée${removed > 1 ? 's' : ''} supprimée${removed > 1 ? 's' : ''}.',
                        ),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.cleaning_services_outlined, size: 16),
                  label: const Text(
                    'Nettoyer terminées',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),

          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: EmptyState(
                icon: controller.hasActiveFilters
                    ? Icons.filter_alt_off_rounded
                    : Icons.task_alt_rounded,
                title: controller.hasActiveFilters
                    ? 'Aucun résultat'
                    : 'Aucune tâche pour le moment',
                message: controller.hasActiveFilters
                    ? 'Aucune tâche ne correspond aux filtres ou à la recherche actuels.'
                    : 'Appuyez sur le bouton « Nouvelle tâche » pour organiser vos activités.',
                actionLabel: controller.hasActiveFilters
                    ? 'Réinitialiser les filtres'
                    : null,
                onAction: controller.hasActiveFilters
                    ? () {
                        _searchController.clear();
                        controller.clearFilters();
                      }
                    : null,
              ),
            )
          else
            for (final TaskScheduleSection section
                in nonEmptySections) ...<Widget>[
              _SectionHeader(
                section: section,
                count: grouped[section]!.length,
              ),
              const SizedBox(height: 8),
              for (int i = 0; i < grouped[section]!.length; i++) ...<Widget>[
                TaskCard(
                  task: grouped[section]![i],
                  category: controller.categoryById(
                    grouped[section]![i].categoryId,
                  ),
                  onToggleCompleted: () =>
                      controller.toggleTaskCompleted(grouped[section]![i]),
                  onTap: () => _openTaskDetail(grouped[section]![i]),
                  onEdit: () => _openTaskForm(grouped[section]![i]),
                  onDelete: () => _confirmAndDeleteTask(grouped[section]![i]),
                ),
                if (i < grouped[section]!.length - 1)
                  const SizedBox(height: 10),
              ],
              const SizedBox(height: 18),
            ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.section,
    required this.count,
  });

  final TaskScheduleSection section;
  final int count;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color fg = isDark
        ? Color.lerp(section.color, Colors.white, 0.35)!
        : section.color;

    return Row(
      children: <Widget>[
        Icon(section.icon, size: 17, color: fg),
        const SizedBox(width: 8),
        Text(
          section.label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: fg,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: section.color.withValues(alpha: isDark ? 0.22 : 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Divider(
            height: 1,
            color: section.color.withValues(alpha: 0.2),
          ),
        ),
      ],
    );
  }
}
