import 'package:material_ui/material_ui.dart';

/// Curated safe icon registry matching `isValidIconKey()` in `firestore.rules`.
const Map<String, IconData> kCustomCategoryIcons = {
  'build': Icons.build_rounded,
  'car_repair': Icons.car_repair_rounded,
  'checkroom': Icons.checkroom_rounded,
  'content_cut': Icons.content_cut_rounded,
  'pets': Icons.pets_rounded,
  'local_shipping': Icons.local_shipping_rounded,
  'real_estate_agent': Icons.real_estate_agent_rounded,
  'engineering': Icons.engineering_rounded,
  'camera_alt': Icons.camera_alt_rounded,
  'hotel': Icons.hotel_rounded,
  'fitness_center': Icons.fitness_center_rounded,
  'child_care': Icons.child_care_rounded,
  'electric_bolt': Icons.electric_bolt_rounded,
  'cleaning_services': Icons.cleaning_services_rounded,
  'computer': Icons.computer_rounded,
  'category': Icons.category_rounded,
};

/// Curated harmonious hex colors matching `#RRGGBB` in `firestore.rules`.
const List<String> kCustomCategoryColors = [
  '#0F4C5C',
  '#0284C7',
  '#15803D',
  '#0D9488',
  '#D97706',
  '#EA580C',
  '#7E22CE',
  '#BE185D',
];

const String kBuiltinCategoryOverridePrefix = 'builtin-';

String builtinCategoryDocId(String categoryId) =>
    '$kBuiltinCategoryOverridePrefix$categoryId';

bool isBuiltinCategoryOverrideId(String id) =>
    id.startsWith(kBuiltinCategoryOverridePrefix);

String colorToHex(Color color) {
  final r = (color.r * 255).round().clamp(0, 255);
  final g = (color.g * 255).round().clamp(0, 255);
  final b = (color.b * 255).round().clamp(0, 255);
  return '#${r.toRadixString(16).padLeft(2, '0')}'
      '${g.toRadixString(16).padLeft(2, '0')}'
      '${b.toRadixString(16).padLeft(2, '0')}'
      .toUpperCase();
}

Color parseHexColor(String hex, {Color fallback = const Color(0xFF0F4C5C)}) {
  final clean = hex.trim().replaceFirst('#', '');
  if (clean.length != 6) return fallback;
  final val = int.tryParse('FF$clean', radix: 16);
  return val == null ? fallback : Color(val);
}

/// Owner-defined custom profession / service category stored in `/categories`.
class CustomCategoryItem {
  const CustomCategoryItem({
    required this.id,
    required this.title,
    required this.shortTitle,
    this.subtitle = '',
    this.iconKey = 'category',
    this.colorHex = '#0F4C5C',
    this.active = true,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String shortTitle;
  final String subtitle;
  final String iconKey;
  final String colorHex;
  final bool active;
  final String createdAt;

  IconData get icon =>
      kCustomCategoryIcons[iconKey] ?? Icons.category_rounded;

  Color get color => parseHexColor(colorHex);

  factory CustomCategoryItem.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] ?? '').toString().trim();
    final shortRaw = (json['shortTitle'] ?? '').toString().trim();
    final iconRaw = (json['iconKey'] ?? 'category').toString().trim();
    final colorRaw = (json['colorHex'] ?? '#0F4C5C').toString().trim();
    return CustomCategoryItem(
      id: (json['id'] ?? '').toString().trim().isEmpty
          ? 'cat-${DateTime.now().microsecondsSinceEpoch}'
          : json['id'].toString().trim(),
      title: title,
      shortTitle: shortRaw.isEmpty ? title : shortRaw,
      subtitle: (json['subtitle'] ?? '').toString().trim(),
      iconKey: kCustomCategoryIcons.containsKey(iconRaw) ? iconRaw : 'category',
      colorHex: RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(colorRaw)
          ? colorRaw.toUpperCase()
          : '#0F4C5C',
      active: json['active'] is bool ? json['active'] as bool : true,
      createdAt: (json['createdAt'] ?? '').toString().trim().isEmpty
          ? DateTime.now().toUtc().toIso8601String()
          : json['createdAt'].toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'shortTitle': shortTitle,
    'subtitle': subtitle,
    'iconKey': iconKey,
    'colorHex': colorHex,
    'active': active,
    'createdAt': createdAt,
  };

  /// Strict payload matching `firestore.rules` for `/categories/{categoryId}`.
  Map<String, dynamic> toFirestoreJson({String? updatedAtIso}) => {
    'id': id,
    'title': title,
    'shortTitle': shortTitle,
    'subtitle': subtitle,
    'iconKey': iconKey,
    'colorHex': colorHex,
    'active': active,
    'createdAt': createdAt,
    'updatedAt': updatedAtIso ?? DateTime.now().toUtc().toIso8601String(),
  };

  CustomCategoryItem copyWith({
    String? id,
    String? title,
    String? shortTitle,
    String? subtitle,
    String? iconKey,
    String? colorHex,
    bool? active,
    String? createdAt,
  }) {
    return CustomCategoryItem(
      id: id ?? this.id,
      title: title ?? this.title,
      shortTitle: shortTitle ?? this.shortTitle,
      subtitle: subtitle ?? this.subtitle,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
