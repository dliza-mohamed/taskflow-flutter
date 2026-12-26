import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/priority.dart';

/// Badge compact affichant le niveau de priorité d'une tâche.
class PriorityBadge extends StatelessWidget {
  const PriorityBadge({
    super.key,
    required this.priority,
    this.compact = true,
  });

  final TaskPriority priority;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = isDark
        ? priority.color.withValues(alpha: 0.22)
        : priority.backgroundColor;
    final Color fg = isDark
        ? Color.lerp(priority.color, Colors.white, 0.35)!
        : priority.color;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(priority.icon, size: compact ? 12 : 14, color: fg),
          const SizedBox(width: 4),
          Text(
            priority.label,
            style: TextStyle(
              color: fg,
              fontSize: compact ? 11 : 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge compact affichant la catégorie associée à une tâche.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.category,
    this.compact = true,
  });

  final TaskCategory category;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = isDark
        ? category.color.withValues(alpha: 0.22)
        : category.backgroundColor;
    final Color fg = isDark
        ? Color.lerp(category.color, Colors.white, 0.35)!
        : category.color;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(category.icon, size: compact ? 12 : 14, color: fg),
          const SizedBox(width: 4),
          Text(
            category.name,
            style: TextStyle(
              color: fg,
              fontSize: compact ? 11 : 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
