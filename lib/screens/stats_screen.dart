import 'package:material_ui/material_ui.dart';

import '../controllers/task_controller.dart';
import '../models/category.dart';
import '../models/priority.dart';
import '../models/task.dart';
import '../utils/date_formatter.dart';
import 'task_detail_screen.dart';

/// Onglet 3 — « Dashboard ».
///
/// Combine :
/// 1. Un tableau de bord récapitulatif jour par jour (`En retard`, `Aujourd'hui`,
///    `Demain`, `Prochains jours`, `Sans date`) avec ratio Terminées / Total,
///    pourcentage, mini barre de progression et `ExpansionTile` des tâches.
/// 2. La vue globale (indicateur circulaire, KPIs, répartition par priorité et
///    par catégorie).
class StatsScreen extends StatelessWidget {
  const StatsScreen({
    super.key,
    required this.controller,
  });

  final TaskController controller;

  void _openTaskDetail(BuildContext context, Task task) {
    if (task.id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailScreen(
          controller: controller,
          taskId: task.id!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int total = controller.totalCount;
    final int completed = controller.completedCount;
    final int pending = controller.pendingCount;
    final int overdue = controller.overdueCount;
    final int dueToday = controller.dueTodayCount;
    final double rate = controller.completionRate;
    final int percent = (rate * 100).round();

    final List<DashboardDaySummary> daySummaries =
        controller.buildDashboardSummaries();
    final Map<TaskPriority, int> priorityCounts =
        controller.countByPriority(pendingOnly: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        // Section 1 : Récapitulatif jour par jour
        Row(
          children: <Widget>[
            Icon(
              Icons.calendar_view_day_rounded,
              size: 19,
              color: colors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Suivi jour par jour',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (int i = 0; i < daySummaries.length; i++) ...<Widget>[
          _DaySummaryCard(
            summary: daySummaries[i],
            initiallyExpanded: daySummaries[i].title == "Aujourd'hui",
            onToggleTask: controller.toggleTaskCompleted,
            onOpenTask: (Task task) => _openTaskDetail(context, task),
          ),
          if (i < daySummaries.length - 1) const SizedBox(height: 10),
        ],
        const SizedBox(height: 24),

        // Section 2 : Vue globale
        Row(
          children: <Widget>[
            Icon(Icons.insights_rounded, size: 19, color: colors.primary),
            const SizedBox(width: 8),
            Text(
              'Vue globale',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Progression globale circulaire
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: CircularProgressIndicator(
                          value: rate,
                          strokeWidth: 10,
                          strokeCap: StrokeCap.round,
                          backgroundColor: colors.primaryContainer.withValues(
                            alpha: 0.45,
                          ),
                        ),
                      ),
                      Text(
                        '$percent %',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Progression globale',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        total == 0
                            ? 'Ajoutez vos premières tâches pour suivre votre avancement.'
                            : '$completed tâche${completed > 1 ? 's' : ''} terminée${completed > 1 ? 's' : ''} sur $total.',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Grille KPI 2x2
        Row(
          children: <Widget>[
            Expanded(
              child: _KpiTile(
                label: 'À faire',
                value: '$pending',
                icon: Icons.radio_button_unchecked_rounded,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiTile(
                label: 'Terminées',
                value: '$completed',
                icon: Icons.check_circle_rounded,
                color: Colors.green.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _KpiTile(
                label: "Aujourd'hui",
                value: '$dueToday',
                icon: Icons.today_rounded,
                color: Colors.orange.shade700,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiTile(
                label: 'En retard',
                value: '$overdue',
                icon: Icons.warning_amber_rounded,
                color: colors.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Répartition par priorité
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Répartition par priorité',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                for (final TaskPriority priority in <TaskPriority>[
                  TaskPriority.high,
                  TaskPriority.medium,
                  TaskPriority.low,
                ]) ...<Widget>[
                  _DistributionBar(
                    label: priority.label,
                    icon: priority.icon,
                    color: priority.color,
                    count: priorityCounts[priority] ?? 0,
                    total: total,
                  ),
                  if (priority != TaskPriority.low) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Répartition par catégorie
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Répartition par catégorie',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                if (controller.categories.isEmpty)
                  Text(
                    'Aucune catégorie définie.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  )
                else
                  for (int i = 0; i < controller.categories.length; i++) ...<Widget>[
                    Builder(
                      builder: (BuildContext context) {
                        final TaskCategory category = controller.categories[i];
                        return _DistributionBar(
                          label: category.name,
                          icon: category.icon,
                          color: category.color,
                          count: controller.taskCountForCategory(category.id),
                          total: total,
                        );
                      },
                    ),
                    if (i < controller.categories.length - 1)
                      const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DaySummaryCard extends StatelessWidget {
  const _DaySummaryCard({
    required this.summary,
    required this.initiallyExpanded,
    required this.onToggleTask,
    required this.onOpenTask,
  });

  final DashboardDaySummary summary;
  final bool initiallyExpanded;
  final ValueChanged<Task> onToggleTask;
  final ValueChanged<Task> onOpenTask;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final int percent = (summary.completionRate * 100).round();
    final Color accent = isDark
        ? Color.lerp(summary.color, Colors.white, 0.3)!
        : summary.color;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded && summary.totalCount > 0,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: summary.color.withValues(alpha: isDark ? 0.22 : 0.13),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(summary.icon, color: accent, size: 21),
        ),
        title: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                summary.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            Text(
              '${summary.completedCount}/${summary.totalCount}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: summary.color.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$percent %',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: summary.completionRate,
              minHeight: 6,
              backgroundColor: summary.color.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: summary.tasks.isEmpty
            ? <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Aucune tâche dans cette période.',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ]
            : summary.tasks.map((Task task) {
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: IconButton(
                    icon: Icon(
                      task.isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: task.isCompleted ? colors.primary : accent,
                      size: 20,
                    ),
                    onPressed: () => onToggleTask(task),
                  ),
                  title: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration:
                          task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
                  subtitle: task.dueDate != null
                      ? Text(
                          DateFormatter.formatDueDate(task.dueDate!),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.onSurfaceVariant,
                          ),
                        )
                      : null,
                  trailing: task.hasActiveReminder
                      ? Icon(
                          Icons.notifications_active_rounded,
                          size: 16,
                          color: isDark
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFF0E6B4F),
                        )
                      : const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () => onOpenTask(task),
                );
              }).toList(),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({
    required this.label,
    required this.icon,
    required this.color,
    required this.count,
    required this.total,
  });

  final String label;
  final IconData icon;
  final Color color;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final double ratio = total == 0 ? 0.0 : count / total;
    final int percent = (ratio * 100).round();

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '$count ($percent %)',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
