import 'package:material_ui/material_ui.dart';

/// Modèle représentant une catégorie permettant d'organiser les tâches.
class TaskCategory {
  const TaskCategory({
    this.id,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
  });

  /// Identifiant unique auto-incrémenté dans SQLite (`null` avant insertion).
  final int? id;

  /// Nom affiché de la catégorie (ex. Travail, Études, Personnel).
  final String name;

  /// Couleur stockée sous forme d'entier ARGB (compatible SQLite).
  final int colorValue;

  /// CodePoint de l'icône Material (`Icons.*`).
  final int iconCodePoint;

  /// Objet [Color] correspondant à [colorValue].
  Color get color => Color(colorValue);

  /// Couleur de fond douce pour les badges.
  Color get backgroundColor => color.withValues(alpha: 0.14);

  /// Icône Material résolue depuis la liste des icônes autorisées.
  IconData get icon => categoryIconFromCodePoint(iconCodePoint);

  /// Crée une copie modifiée de la catégorie.
  TaskCategory copyWith({
    int? id,
    String? name,
    int? colorValue,
    int? iconCodePoint,
  }) {
    return TaskCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
    );
  }

  /// Conversion vers une [Map] compatible avec `sqflite`.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'name': name.trim(),
      'color_value': colorValue,
      'icon_code': iconCodePoint,
    };
  }

  /// Reconstruction depuis une ligne renvoyée par `sqflite`.
  factory TaskCategory.fromMap(Map<String, Object?> map) {
    return TaskCategory(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? 'Autre',
      colorValue: (map['color_value'] as int?) ?? 0xFF3F51B5,
      iconCodePoint:
          (map['icon_code'] as int?) ?? Icons.folder_rounded.codePoint,
    );
  }

  /// Palette de couleurs proposée lors de la création / édition d'une catégorie.
  static const List<Color> palette = <Color>[
    Color(0xFF3B6CF5), // Bleu
    Color(0xFF7C4DFF), // Violet
    Color(0xFF00897B), // Sarcelle
    Color(0xFF2E7D32), // Vert
    Color(0xFFEF6C00), // Orange
    Color(0xFFD81B60), // Framboise
    Color(0xFF546E7A), // Gris bleu
    Color(0xFF6D4C41), // Marron
  ];

  /// Icônes constantes proposées pour les catégories (garantit le tree-shaking
  /// des polices d'icônes lors du build release Android).
  static final List<IconData> availableIcons = <IconData>[
    Icons.work_rounded,
    Icons.school_rounded,
    Icons.person_rounded,
    Icons.shopping_bag_rounded,
    Icons.favorite_rounded,
    Icons.home_rounded,
    Icons.fitness_center_rounded,
    Icons.code_rounded,
    Icons.flight_rounded,
    Icons.payments_rounded,
    Icons.menu_book_rounded,
    Icons.folder_rounded,
  ];

  /// Retourne une instance constante d'[IconData] correspondant à [codePoint].
  static IconData categoryIconFromCodePoint(int codePoint) {
    for (final IconData icon in availableIcons) {
      if (icon.codePoint == codePoint) {
        return icon;
      }
    }
    return Icons.folder_rounded;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskCategory &&
        other.id == id &&
        other.name == name &&
        other.colorValue == colorValue &&
        other.iconCodePoint == iconCodePoint;
  }

  @override
  int get hashCode => Object.hash(id, name, colorValue, iconCodePoint);
}
