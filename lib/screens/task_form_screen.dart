import 'package:material_ui/material_ui.dart';

import '../controllers/task_controller.dart';
import '../models/category.dart';
import '../models/priority.dart';
import '../models/task.dart';
import '../utils/date_formatter.dart';

/// Écran formulaire permettant d'ajouter une nouvelle tâche ou de modifier
/// une tâche existante.
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({
    super.key,
    required this.controller,
    this.initialTask,
    this.preselectedCategoryId,
    this.preselectedDueDate,
  });

  final TaskController controller;
  final Task? initialTask;
  final int? preselectedCategoryId;
  final DateTime? preselectedDueDate;

  bool get isEditing => initialTask != null;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late TaskPriority _priority;
  int? _categoryId;
  DateTime? _dueDate;
  bool _reminderEnabled = false;
  DateTime? _reminderAt;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final Task? task = widget.initialTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(text: task?.description ?? '');
    _priority = task?.priority ?? TaskPriority.medium;
    _categoryId = task?.categoryId ?? widget.preselectedCategoryId;
    _dueDate = task?.dueDate ?? widget.preselectedDueDate;
    _reminderEnabled = task?.reminderEnabled ?? false;
    _reminderAt = task?.reminderAt ?? task?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial = _dueDate ?? now;
    final DateTime firstDate = DateTime(now.year - 2);
    final DateTime lastDate = DateTime(now.year + 10);

    final DateTime clampedInitial = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Choisir une date limite',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );

    if (picked == null || !mounted) return;
    setState(() {
      final int hour = _dueDate?.hour ?? 18;
      final int minute = _dueDate?.minute ?? 0;
      _dueDate = DateTime(picked.year, picked.month, picked.day, hour, minute);
    });
  }

  Future<void> _pickTime() async {
    final TimeOfDay initialTime = _dueDate != null
        ? TimeOfDay(hour: _dueDate!.hour, minute: _dueDate!.minute)
        : const TimeOfDay(hour: 18, minute: 0);

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: "Choisir l'heure limite",
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );

    if (picked == null || !mounted) return;
    final DateTime base = _dueDate ?? DateTime.now();
    setState(() {
      _dueDate = DateTime(
        base.year,
        base.month,
        base.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _setQuickDate(int dayOffset) {
    final DateTime target = DateTime.now().add(Duration(days: dayOffset));
    setState(() {
      _dueDate = DateTime(
        target.year,
        target.month,
        target.day,
        _dueDate?.hour ?? 18,
        _dueDate?.minute ?? 0,
      );
      if (_reminderEnabled && _reminderAt == null) {
        _reminderAt = _dueDate;
      }
    });
  }

  Future<void> _pickReminderDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial = _reminderAt ?? _dueDate ?? now;
    final DateTime firstDate = DateTime(now.year - 1);
    final DateTime lastDate = DateTime(now.year + 10);
    final DateTime clamped = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clamped,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: "Choisir la date d'exécution",
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );
    if (picked == null || !mounted) return;
    setState(() {
      final int hour = _reminderAt?.hour ?? _dueDate?.hour ?? 9;
      final int minute = _reminderAt?.minute ?? _dueDate?.minute ?? 0;
      _reminderAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        hour,
        minute,
      );
    });
  }

  Future<void> _pickReminderTime() async {
    final DateTime base = _reminderAt ?? _dueDate ?? DateTime.now();
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
      helpText: "Choisir l'heure du rappel",
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _reminderAt = DateTime(
        base.year,
        base.month,
        base.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _setReminderOffsetFromDue(Duration offset) {
    final DateTime base = _dueDate ?? DateTime.now().add(const Duration(hours: 2));
    setState(() {
      _reminderEnabled = true;
      _reminderAt = base.subtract(offset);
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final DateTime? effectiveReminder = _reminderEnabled
        ? (_reminderAt ?? _dueDate ?? DateTime.now().add(const Duration(hours: 1)))
        : null;

    setState(() => _isSaving = true);
    try {
      if (widget.isEditing) {
        final Task updated = widget.initialTask!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priority: _priority,
          categoryId: _categoryId,
          clearCategory: _categoryId == null,
          dueDate: _dueDate,
          clearDueDate: _dueDate == null,
          reminderEnabled: _reminderEnabled,
          reminderAt: effectiveReminder,
          clearReminderAt: !_reminderEnabled || effectiveReminder == null,
        );
        await widget.controller.updateTask(updated);
      } else {
        await widget.controller.addTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priority: _priority,
          categoryId: _categoryId,
          dueDate: _dueDate,
          reminderEnabled: _reminderEnabled,
          reminderAt: effectiveReminder,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur lors de l'enregistrement : $error"),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<TaskCategory> categories = widget.controller.categories;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Modifier la tâche' : 'Nouvelle tâche',
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
            // Titre
            Text(
              'Informations principales',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Titre *',
                hintText: 'Ex. Préparer la présentation du projet',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              validator: (String? value) {
                final String trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Veuillez saisir un titre pour la tâche.';
                }
                if (trimmed.length < 2) {
                  return 'Le titre doit contenir au moins 2 caractères.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            // Description
            TextFormField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 4,
              minLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optionnel)',
                hintText: 'Ajoutez des notes, sous-étapes ou détails utiles...',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: Icon(Icons.notes_rounded),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Priorité
            Text(
              'Niveau de priorité',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 10),
            SegmentedButton<TaskPriority>(
              showSelectedIcon: false,
              segments: TaskPriority.values.map((TaskPriority priority) {
                return ButtonSegment<TaskPriority>(
                  value: priority,
                  label: Text(priority.label),
                  icon: Icon(priority.icon, size: 17, color: priority.color),
                );
              }).toList(),
              selected: <TaskPriority>{_priority},
              onSelectionChanged: (Set<TaskPriority> selection) {
                setState(() => _priority = selection.first);
              },
            ),
            const SizedBox(height: 24),

            // Date limite & heure
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Date limite',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.primary,
                    ),
                  ),
                ),
                if (_dueDate != null)
                  TextButton.icon(
                    onPressed: () => setState(() => _dueDate = null),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Retirer'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today_rounded, size: 18),
                            label: Text(
                              _dueDate == null
                                  ? 'Choisir une date'
                                  : DateFormatter.formatShortDate(_dueDate!),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _dueDate == null ? null : _pickTime,
                            icon: const Icon(Icons.schedule_rounded, size: 18),
                            label: Text(
                              _dueDate == null
                                  ? 'Heure'
                                  : DateFormatter.formatTime(_dueDate!),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        ActionChip(
                          label: const Text("Aujourd'hui"),
                          onPressed: () => _setQuickDate(0),
                        ),
                        ActionChip(
                          label: const Text('Demain'),
                          onPressed: () => _setQuickDate(1),
                        ),
                        ActionChip(
                          label: const Text('Dans 7 jours'),
                          onPressed: () => _setQuickDate(7),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Rappel & date d'exécution (notification locale)
            Text(
              "Rappel & date d'exécution",
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    value: _reminderEnabled,
                    onChanged: (bool value) {
                      setState(() {
                        _reminderEnabled = value;
                        if (value && _reminderAt == null) {
                          _reminderAt =
                              _dueDate ??
                              DateTime.now().add(const Duration(hours: 1));
                        }
                      });
                    },
                    secondary: Icon(
                      _reminderEnabled
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined,
                      color: _reminderEnabled
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                    title: const Text(
                      'Activer un rappel local',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Notification 15 min avant et à l’heure choisie',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                  if (_reminderEnabled) ...<Widget>[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _pickReminderDate,
                                  icon: const Icon(
                                    Icons.event_available_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _reminderAt == null
                                        ? 'Date à faire'
                                        : DateFormatter.formatShortDate(
                                            _reminderAt!,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _pickReminderTime,
                                  icon: const Icon(
                                    Icons.alarm_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _reminderAt == null
                                        ? 'Heure'
                                        : DateFormatter.formatTime(
                                            _reminderAt!,
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_dueDate != null) ...<Widget>[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: <Widget>[
                                ActionChip(
                                  label: const Text('15 min avant'),
                                  onPressed: () => _setReminderOffsetFromDue(
                                    const Duration(minutes: 15),
                                  ),
                                ),
                                ActionChip(
                                  label: const Text('30 min avant'),
                                  onPressed: () => _setReminderOffsetFromDue(
                                    const Duration(minutes: 30),
                                  ),
                                ),
                                ActionChip(
                                  label: const Text("À l'échéance"),
                                  onPressed: () => _setReminderOffsetFromDue(
                                    Duration.zero,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Catégorie
            Text(
              'Catégorie',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  label: const Text('Aucune'),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final TaskCategory category in categories)
                  ChoiceChip(
                    avatar: Icon(
                      category.icon,
                      size: 16,
                      color: category.color,
                    ),
                    label: Text(category.name),
                    selected: _categoryId == category.id,
                    onSelected: (_) => setState(() => _categoryId = category.id),
                  ),
              ],
            ),
            const SizedBox(height: 32),

            // Bouton principal d'enregistrement
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      widget.isEditing ? Icons.save_rounded : Icons.add_task_rounded,
                    ),
              label: Text(
                widget.isEditing ? 'Enregistrer les modifications' : 'Créer la tâche',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
