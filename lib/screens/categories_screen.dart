import 'package:material_ui/material_ui.dart';

import '../controllers/task_controller.dart';
import '../models/category.dart';
import '../widgets/empty_state.dart';

/// Écran de gestion des catégories de tâches (CRUD complet + compteur de tâches).
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({
    super.key,
    required this.controller,
    required this.onSelectCategory,
  });

  final TaskController controller;
  final ValueChanged<int> onSelectCategory;

  Future<void> _showCategoryEditor(
    BuildContext context, {
    TaskCategory? existing,
  }) async {
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return _CategoryEditorSheet(
          controller: controller,
          existing: existing,
        );
      },
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Catégorie ajoutée.'
                : 'Catégorie modifiée.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TaskCategory category,
  ) async {
    final int count = controller.taskCountForCategory(category.id);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Supprimer la catégorie ?'),
          content: Text(
            count > 0
                ? 'La catégorie « ${category.name} » contient $count tâche${count > 1 ? 's' : ''}. '
                  'Les tâches seront conservées sans catégorie.'
                : 'Voulez-vous supprimer la catégorie « ${category.name} » ?',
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
    await controller.deleteCategory(category);
  }

  @override
  Widget build(BuildContext context) {
    final List<TaskCategory> categories = controller.categories;
    final ColorScheme colors = Theme.of(context).colorScheme;

    if (categories.isEmpty) {
      return EmptyState(
        icon: Icons.folder_open_rounded,
        title: 'Aucune catégorie',
        message: 'Créez des catégories pour mieux organiser vos tâches.',
        actionLabel: 'Ajouter une catégorie',
        onAction: () => _showCategoryEditor(context),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: categories.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Touchez une catégorie pour filtrer les tâches correspondantes.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          );
        }

        final TaskCategory category = categories[index - 1];
        final int total = controller.taskCountForCategory(category.id);
        final int pending = controller.pendingCountForCategory(category.id);

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            onTap: () {
              if (category.id != null) {
                onSelectCategory(category.id!);
              }
            },
            leading: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(category.icon, color: category.color),
            ),
            title: Text(
              category.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              total == 0
                  ? 'Aucune tâche'
                  : '$pending à faire · $total au total',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (String value) {
                if (value == 'edit') {
                  _showCategoryEditor(context, existing: category);
                } else if (value == 'delete') {
                  _confirmDelete(context, category);
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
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
          ),
        );
      },
    );
  }
}

class _CategoryEditorSheet extends StatefulWidget {
  const _CategoryEditorSheet({
    required this.controller,
    this.existing,
  });

  final TaskController controller;
  final TaskCategory? existing;

  @override
  State<_CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<_CategoryEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late int _colorValue;
  late int _iconCodePoint;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _colorValue =
        widget.existing?.colorValue ?? TaskCategory.palette.first.toARGB32();
    _iconCodePoint =
        widget.existing?.iconCodePoint ?? TaskCategory.availableIcons.first.codePoint;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      if (widget.existing == null) {
        await widget.controller.addCategory(
          name: _nameController.text.trim(),
          colorValue: _colorValue,
          iconCodePoint: _iconCodePoint,
        );
      } else {
        await widget.controller.updateCategory(
          widget.existing!.copyWith(
            name: _nameController.text.trim(),
            colorValue: _colorValue,
            iconCodePoint: _iconCodePoint,
          ),
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Une catégorie portant ce nom existe déjà.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final Color selectedColor = Color(_colorValue);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                widget.existing == null
                    ? 'Nouvelle catégorie'
                    : 'Modifier la catégorie',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Nom de la catégorie *',
                  hintText: 'Ex. Projet, Sport, Famille...',
                  errorText: _errorText,
                  prefixIcon: Icon(
                    TaskCategory.categoryIconFromCodePoint(_iconCodePoint),
                    color: selectedColor,
                  ),
                ),
                validator: (String? value) {
                  final String trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Veuillez saisir un nom.';
                  }
                  if (trimmed.length < 2) {
                    return 'Minimum 2 caractères.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              Text(
                'Couleur',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: TaskCategory.palette.map((Color color) {
                  final bool isSelected = color.toARGB32() == _colorValue;
                  return InkWell(
                    onTap: () => setState(() => _colorValue = color.toARGB32()),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 3,
                              )
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Text(
                'Icône',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: TaskCategory.availableIcons.map((IconData icon) {
                  final bool isSelected = icon.codePoint == _iconCodePoint;
                  return InkWell(
                    onTap: () =>
                        setState(() => _iconCodePoint = icon.codePoint),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? selectedColor.withValues(alpha: 0.2)
                            : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                                  .withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected
                            ? Border.all(color: selectedColor, width: 2)
                            : null,
                      ),
                      child: Icon(
                        icon,
                        color: isSelected
                            ? selectedColor
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  widget.existing == null ? 'Créer' : 'Enregistrer',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Helper public pour ouvrir la feuille de création de catégorie depuis l'AppShell.
Future<bool?> showAddCategorySheet(
  BuildContext context,
  TaskController controller,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CategoryEditorSheet(controller: controller),
  );
}
