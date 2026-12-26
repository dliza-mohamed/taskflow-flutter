import 'package:material_ui/material_ui.dart';

import '../controllers/task_controller.dart';
import '../models/task.dart';
import '../widgets/edit_user_name_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/summary_header.dart';
import '../widgets/task_card.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

/// Onglet 1 — « Aujourd'hui » (Cockpit Quotidien).
///
/// Présente :
/// - l'en-tête personnalisé avec double jauge (jour vs global)
/// - un bandeau repliable « En retard » s'il existe des tâches échues
/// - la liste des tâches dont la date limite est aujourd'hui
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.controller,
  });

  final TaskController controller;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool _overdueExpanded = true;

  Future<void> _editUserName() async {
    final String? newName = await showEditUserNameDialog(
      context,
      initialName: widget.controller.userName ?? '',
    );
    if (newName == null || !mounted) return;
    await widget.controller.setUserName(newName);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nom mis à jour : $newName')),
      );
    }
  }

  Future<void> _openTaskForm([Task? task]) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TaskFormScreen(
          controller: widget.controller,
          initialTask: task,
          preselectedDueDate: task == null ? _defaultTodayDueDate() : null,
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            task == null ? 'Tâche ajoutée.' : 'Tâche mise à jour.',
          ),
        ),
      );
    }
  }

  DateTime _defaultTodayDueDate() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 18, 0);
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
    final List<Task> overdueTasks = controller.overdueBeforeTodayTasks;
    final List<Task> todayTasks = controller.todayTasks;
    final ColorScheme colors = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: controller.loadInitialData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: <Widget>[
          SummaryHeader(
            userName: controller.userName,
            onEditUserName: _editUserName,
            todayCompletedCount: controller.todayCompletedCount,
            todayTotalCount: controller.todayTotalCount,
            todayCompletionRate: controller.todayCompletionRate,
            globalCompletedCount: controller.completedCount,
            globalTotalCount: controller.totalCount,
            globalCompletionRate: controller.completionRate,
            overdueCount: overdueTasks.length,
          ),
          const SizedBox(height: 16),

          // Bandeau repliable « En retard »
          if (overdueTasks.isNotEmpty) ...<Widget>[
            Card(
              color: colors.errorContainer.withValues(alpha: 0.32),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: colors.error.withValues(alpha: 0.35),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                initiallyExpanded: _overdueExpanded,
                onExpansionChanged: (bool expanded) {
                  setState(() => _overdueExpanded = expanded);
                },
                leading: Icon(
                  Icons.warning_amber_rounded,
                  color: colors.error,
                ),
                title: Text(
                  'En retard (${overdueTasks.length})',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colors.error,
                  ),
                ),
                subtitle: Text(
                  overdueTasks.length > 1
                      ? 'Tâches échues à traiter en priorité'
                      : 'Tâche échue à traiter en priorité',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: <Widget>[
                  for (int i = 0; i < overdueTasks.length; i++) ...<Widget>[
                    TaskCard(
                      task: overdueTasks[i],
                      category: controller.categoryById(
                        overdueTasks[i].categoryId,
                      ),
                      onToggleCompleted: () =>
                          controller.toggleTaskCompleted(overdueTasks[i]),
                      onTap: () => _openTaskDetail(overdueTasks[i]),
                      onEdit: () => _openTaskForm(overdueTasks[i]),
                      onDelete: () => _confirmAndDeleteTask(overdueTasks[i]),
                    ),
                    if (i < overdueTasks.length - 1)
                      const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // En-tête de section Aujourd'hui
          Row(
            children: <Widget>[
              Icon(Icons.wb_sunny_outlined, size: 18, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Tâches d'aujourd'hui",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${controller.todayCompletedCount}/${controller.todayTotalCount}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (todayTasks.isEmpty)
            EmptyState(
              icon: Icons.check_circle_outline_rounded,
              title: 'Journée dégagée !',
              message:
                  'Aucune tâche planifiée pour aujourd’hui. Profitez-en ou ajoutez une nouvelle tâche.',
              actionLabel: 'Planifier aujourd’hui',
              onAction: () => _openTaskForm(),
            )
          else
            for (int i = 0; i < todayTasks.length; i++) ...<Widget>[
              TaskCard(
                task: todayTasks[i],
                category: controller.categoryById(todayTasks[i].categoryId),
                onToggleCompleted: () =>
                    controller.toggleTaskCompleted(todayTasks[i]),
                onTap: () => _openTaskDetail(todayTasks[i]),
                onEdit: () => _openTaskForm(todayTasks[i]),
                onDelete: () => _confirmAndDeleteTask(todayTasks[i]),
              ),
              if (i < todayTasks.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
