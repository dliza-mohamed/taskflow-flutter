import 'package:material_ui/material_ui.dart';

import '../controllers/task_controller.dart';
import '../models/category.dart';
import '../models/task.dart';
import '../utils/date_formatter.dart';
import '../widgets/category_badge.dart';
import 'task_form_screen.dart';

/// Écran de consultation détaillée d'une tâche.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({
    super.key,
    required this.controller,
    required this.taskId,
  });

  final TaskController controller;
  final int taskId;

  Task? _findTask() {
    for (final Task t in controller.allTasks) {
      if (t.id == taskId) return t;
    }
    return null;
  }

  Future<void> _confirmDelete(BuildContext context, Task task) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Supprimer cette tâche ?'),
          content: Text(
            'La tâche « ${task.title} » sera supprimée définitivement.',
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

    if (confirmed != true || !context.mounted) return;
    await controller.deleteTask(task);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final Task? task = _findTask();
        if (task == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Détail de la tâche')),
            body: const Center(child: Text('Cette tâche n’existe plus.')),
          );
        }

        final ColorScheme colors = Theme.of(context).colorScheme;
        final TaskCategory? category = controller.categoryById(task.categoryId);
        final bool overdue = task.isOverdue;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Détail de la tâche'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Modifier',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<bool>(
                      builder: (_) => TaskFormScreen(
                        controller: controller,
                        initialTask: task,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Supprimer',
                icon: Icon(Icons.delete_outline_rounded, color: colors.error),
                onPressed: () => _confirmDelete(context, task),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: <Widget>[
              // Carte d'en-tête
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          _StatusBanner(
                            isCompleted: task.isCompleted,
                            isOverdue: overdue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        task.title,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          PriorityBadge(priority: task.priority, compact: false),
                          if (category != null)
                            CategoryBadge(category: category, compact: false),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Description
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.notes_rounded, size: 18, color: colors.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Description',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        task.description.trim().isEmpty
                            ? 'Aucune description renseignée pour cette tâche.'
                            : task.description.trim(),
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: task.description.trim().isEmpty
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                          fontStyle: task.description.trim().isEmpty
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Métadonnées & échéance
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: <Widget>[
                      _InfoRow(
                        icon: overdue
                            ? Icons.warning_amber_rounded
                            : Icons.event_rounded,
                        iconColor: overdue ? colors.error : colors.primary,
                        label: 'Date limite',
                        value: task.dueDate == null
                            ? 'Non définie'
                            : DateFormatter.formatLongDateTime(task.dueDate!),
                        valueColor: overdue ? colors.error : null,
                      ),
                      const Divider(height: 24),
                      _InfoRow(
                        icon: task.hasActiveReminder
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_outlined,
                        iconColor: task.hasActiveReminder
                            ? const Color(0xFF0E6B4F)
                            : colors.outline,
                        label: 'Rappel programmé',
                        value: !task.reminderEnabled ||
                                task.effectiveReminderTime == null
                            ? 'Aucun rappel activé'
                            : (task.isCompleted
                                  ? 'Désactivé (tâche terminée)'
                                  : DateFormatter.formatLongDateTime(
                                      task.effectiveReminderTime!,
                                    )),
                      ),
                      const Divider(height: 24),
                      _InfoRow(
                        icon: Icons.folder_outlined,
                        iconColor: category?.color ?? colors.outline,
                        label: 'Catégorie',
                        value: category?.name ?? 'Aucune catégorie',
                      ),
                      const Divider(height: 24),
                      _InfoRow(
                        icon: Icons.add_circle_outline_rounded,
                        iconColor: colors.onSurfaceVariant,
                        label: 'Créée le',
                        value: DateFormatter.formatLongDateTime(task.createdAt),
                      ),
                      const Divider(height: 24),
                      _InfoRow(
                        icon: Icons.update_rounded,
                        iconColor: colors.onSurfaceVariant,
                        label: 'Dernière mise à jour',
                        value: DateFormatter.formatLongDateTime(task.updatedAt),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton.icon(
                onPressed: () => controller.toggleTaskCompleted(task),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: task.isCompleted
                      ? colors.secondary
                      : Colors.green.shade700,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  task.isCompleted
                      ? Icons.replay_rounded
                      : Icons.check_circle_rounded,
                ),
                label: Text(
                  task.isCompleted
                      ? 'Marquer comme à faire'
                      : 'Marquer comme terminée',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.isCompleted,
    required this.isOverdue,
  });

  final bool isCompleted;
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    final String label;

    if (isCompleted) {
      color = Colors.green.shade700;
      icon = Icons.check_circle_rounded;
      label = 'Terminée';
    } else if (isOverdue) {
      color = Theme.of(context).colorScheme.error;
      icon = Icons.warning_amber_rounded;
      label = 'En retard';
    } else {
      color = Theme.of(context).colorScheme.primary;
      icon = Icons.pending_actions_rounded;
      label = 'En cours';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
