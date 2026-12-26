import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/priority.dart';

/// Barre de filtres horizontale (état, priorité, catégorie) + sélecteur de tri.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.statusFilter,
    required this.priorityFilter,
    required this.categoryFilterId,
    required this.categories,
    required this.sortOption,
    required this.hasActiveFilters,
    required this.onStatusChanged,
    required this.onPriorityChanged,
    required this.onCategoryChanged,
    required this.onSortChanged,
    required this.onClearFilters,
  });

  final TaskStatusFilter statusFilter;
  final TaskPriority? priorityFilter;
  final int? categoryFilterId;
  final List<TaskCategory> categories;
  final TaskSortOption sortOption;
  final bool hasActiveFilters;

  final ValueChanged<TaskStatusFilter> onStatusChanged;
  final ValueChanged<TaskPriority?> onPriorityChanged;
  final ValueChanged<int?> onCategoryChanged;
  final ValueChanged<TaskSortOption> onSortChanged;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Ligne 1 : Filtres par état + bouton de tri
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              for (final TaskStatusFilter status in TaskStatusFilter.values) ...<Widget>[
                ChoiceChip(
                  label: Text(status.label),
                  selected: statusFilter == status,
                  onSelected: (_) => onStatusChanged(status),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
              ],
              PopupMenuButton<TaskSortOption>(
                initialValue: sortOption,
                onSelected: onSortChanged,
                tooltip: 'Trier les tâches',
                itemBuilder: (BuildContext context) {
                  return TaskSortOption.values.map((TaskSortOption option) {
                    final bool selected = option == sortOption;
                    return PopupMenuItem<TaskSortOption>(
                      value: option,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            selected
                                ? Icons.check_rounded
                                : Icons.sort_rounded,
                            size: 18,
                            color: selected ? colors.primary : null,
                          ),
                          const SizedBox(width: 10),
                          Text(option.label),
                        ],
                      ),
                    );
                  }).toList();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.sort_rounded, size: 16, color: colors.onSurface),
                      const SizedBox(width: 6),
                      Text(
                        sortOption.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Ligne 2 : Filtres par priorité & catégories
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              for (final TaskPriority priority in <TaskPriority>[
                TaskPriority.high,
                TaskPriority.medium,
                TaskPriority.low,
              ]) ...<Widget>[
                FilterChip(
                  avatar: Icon(
                    priority.icon,
                    size: 14,
                    color: priorityFilter == priority
                        ? colors.onPrimaryContainer
                        : priority.color,
                  ),
                  label: Text(priority.label),
                  selected: priorityFilter == priority,
                  onSelected: (_) => onPriorityChanged(priority),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  labelStyle: const TextStyle(fontSize: 12),
                ),
                const SizedBox(width: 6),
              ],
              if (categories.isNotEmpty)
                Container(
                  width: 1,
                  height: 20,
                  margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  color: colors.outlineVariant,
                ),
              for (final TaskCategory category in categories) ...<Widget>[
                FilterChip(
                  avatar: Icon(
                    category.icon,
                    size: 14,
                    color: categoryFilterId == category.id
                        ? colors.onPrimaryContainer
                        : category.color,
                  ),
                  label: Text(category.name),
                  selected: categoryFilterId == category.id,
                  onSelected: (_) => onCategoryChanged(category.id),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  labelStyle: const TextStyle(fontSize: 12),
                ),
                const SizedBox(width: 6),
              ],
              if (hasActiveFilters)
                TextButton.icon(
                  onPressed: onClearFilters,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 15),
                  label: const Text(
                    'Réinitialiser',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
