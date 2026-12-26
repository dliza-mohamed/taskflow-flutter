import 'package:material_ui/material_ui.dart';

/// Affiche un dialogue validé permettant de modifier le nom d'utilisateur.
///
/// Utilise un [StatefulWidget] dédié afin que le [TextEditingController] soit
/// libéré proprement dans `dispose()` après la fin de l'animation de fermeture.
Future<String?> showEditUserNameDialog(
  BuildContext context, {
  required String initialName,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _EditUserNameDialog(initialName: initialName),
  );
}

class _EditUserNameDialog extends StatefulWidget {
  const _EditUserNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditUserNameDialog> createState() => _EditUserNameDialogState();
}

class _EditUserNameDialogState extends State<_EditUserNameDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_nameController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier votre nom'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: "Nom d'utilisateur",
            hintText: 'Ex. Mohamed',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
          validator: (String? value) {
            final String trimmed = value?.trim() ?? '';
            if (trimmed.isEmpty) {
              return 'Veuillez saisir votre nom.';
            }
            if (trimmed.length < 2) {
              return 'Minimum 2 caractères.';
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
