import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/task.dart';
import '../utils/date_formatter.dart';
import 'category_badge.dart';

/// Carte de tâche réutilisable prenant en charge :
/// - validation rapide via case à cocher animée
/// - ouverture du détail au clic
/// - glissement vers la droite pour terminer/réouvrir
/// - glissement vers la gauche pour supprimer (avec confirmation)
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    this.category,
    required this.onToggleCompleted,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Task task;
  final TaskCategory? category;
  final VoidCallback onToggleCompleted;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final Future<bool> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool overdue = task.isOverdue;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Dismissible(
      key: ValueKey<String>('task-${task.id ?? task.hashCode}'),
      background: _SwipeBackground(
        alignment: Alignment.centerLeft,
        color: task.isCompleted ? Colors.orange.shade700 : Colors.green.shade700,
        icon: task.isCompleted ? Icons.undo_rounded : Icons.check_rounded,
        label: task.isCompleted ? 'À faire' : 'Terminée',
      ),
      secondaryBackground: _SwipeBackground(
        alignment: Alignment.centerRight,
        color: colors.error,
        icon: Icons.delete_outline_rounded,
        label: 'Supprimer',
      ),
      confirmDismiss: (DismissDirection direction) async {
        if (direction == DismissDirection.startToEnd) {
          onToggleCompleted();
          return false; // On conserve la carte pour permettre l'animation de mise à jour.
        }
        return onDelete();
      },
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Bandeau latéral indiquant la priorité
                Container(
                  width: 5,
                  color: task.isCompleted
                      ? colors.outlineVariant.withValues(alpha: 0.6)
                      : task.priority.color,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 12, 8, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // Case à cocher circulaire personnalisée
                        InkResponse(
                          onTap: onToggleCompleted,
                          radius: 22,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: task.isCompleted
                                    ? colors.primary
                                    : Colors.transparent,
                                border: Border.all(
                                  color: task.isCompleted
                                      ? colors.primary
                                      : (overdue
                                            ? colors.error
                                            : colors.outline),
                                  width: 2,
                                ),
                              ),
                              child: task.isCompleted
                                  ? Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: colors.onPrimary,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Contenu principal
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                task.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  decoration: task.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: task.isCompleted
                                      ? colors.onSurfaceVariant
                                      : colors.onSurface,
                                ),
                              ),
                              if (task.description.trim().isNotEmpty) ...<Widget>[
                                const SizedBox(height: 4),
                                Text(
                                  task.description.trim(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.3,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  PriorityBadge(priority: task.priority),
                                  if (category != null)
                                    CategoryBadge(category: category!),
                                  if (task.dueDate != null)
                                    _DueDatePill(
                                      dueDate: task.dueDate!,
                                      isOverdue: overdue,
                                      isCompleted: task.isCompleted,
                                      isDark: isDark,
                                    ),
                                  if (task.hasActiveReminder)
                                    _ReminderBellPill(
                                      reminderTime: task.effectiveReminderTime!,
                                      isDark: isDark,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Menu contextuel rapide
                        PopupMenuButton<String>(
                          icon: Icon(
                            Icons.more_vert_rounded,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                          tooltip: 'Actions',
                          onSelected: (String action) {
                            if (action == 'edit') {
                              onEdit();
                            } else if (action == 'toggle') {
                              onToggleCompleted();
                            } else if (action == 'delete') {
                              onDelete();
                            }
                          },
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                                PopupMenuItem<String>(
                                  value: 'toggle',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        task.isCompleted
                                            ? Icons.replay_rounded
                                            : Icons.check_circle_outline_rounded,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        task.isCompleted
                                            ? 'Marquer à faire'
                                            : 'Marquer terminée',
                                      ),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(Icons.edit_outlined, size: 18),
                                      SizedBox(width: 10),
                                      Text('Modifier'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: colors.error,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'Supprimer',
                                        style: TextStyle(color: colors.error),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DueDatePill extends StatelessWidget {
  const _DueDatePill({
    required this.dueDate,
    required this.isOverdue,
    required this.isCompleted,
    required this.isDark,
  });

  final DateTime dueDate;
  final bool isOverdue;
  final bool isCompleted;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color fg = isOverdue
        ? (isDark ? const Color(0xFFFF8A80) : const Color(0xFFC62828))
        : (isCompleted ? colors.onSurfaceVariant : colors.onSurfaceVariant);
    final Color bg = isOverdue
        ? colors.error.withValues(alpha: isDark ? 0.24 : 0.12)
        : colors.surfaceContainerHighest.withValues(alpha: 0.7);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            isOverdue ? Icons.warning_amber_rounded : Icons.event_rounded,
            size: 12,
            color: fg,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              isOverdue
                  ? 'En retard · ${DateFormatter.formatDueDate(dueDate)}'
                  : DateFormatter.formatDueDate(dueDate),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: isOverdue ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderBellPill extends StatelessWidget {
  const _ReminderBellPill({
    required this.reminderTime,
    required this.isDark,
  });

  final DateTime reminderTime;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color fg = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF0E6B4F);
    final Color bg = isDark
        ? const Color(0xFF10B981).withValues(alpha: 0.18)
        : const Color(0xFF10B981).withValues(alpha: 0.12);

    return Tooltip(
      message: 'Rappel : ${DateFormatter.formatLongDateTime(reminderTime)}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.notifications_active_rounded, size: 12, color: fg),
            const SizedBox(width: 4),
            Text(
              DateFormatter.formatTime(reminderTime),
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final bool isLeft = alignment == Alignment.centerLeft;
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (isLeft) ...<Widget>[
            Icon(icon, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ] else ...<Widget>[
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, color: Colors.white),
          ],
        ],
      ),
    );
  }
}
