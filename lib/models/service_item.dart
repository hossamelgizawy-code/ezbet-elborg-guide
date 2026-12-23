import 'package:material_ui/material_ui.dart';

enum ServiceCategory {
  emergency,
  government,
  doctors,
  lawyers,
  restaurants,
  cafes,
}

extension ServiceCategoryMeta on ServiceCategory {
  String get id => name;

  String get title {
    switch (this) {
      case ServiceCategory.emergency:
        return 'طوارئ';
      case ServiceCategory.government:
        return 'جهات حكومية';
      case ServiceCategory.doctors:
        return 'أطباء وعيادات';
      case ServiceCategory.lawyers:
        return 'محامون';
      case ServiceCategory.restaurants:
        return 'مطاعم';
      case ServiceCategory.cafes:
        return 'كافيهات';
    }
  }

  String get subtitle {
    switch (this) {
      case ServiceCategory.emergency:
        return 'إسعاف، نجدة، مطافئ، غاز';
      case ServiceCategory.government:
        return 'بريد، كهرباء، تموين، تأمينات';
      case ServiceCategory.doctors:
        return 'مستشفى، عيادات، تخصصات';
      case ServiceCategory.lawyers:
        return 'مدني، جنائي، أسرة وعقاري';
      case ServiceCategory.restaurants:
        return 'أسماك، مشويات، وجبات';
      case ServiceCategory.cafes:
        return 'قهوة وجلسات على النيل';
    }
  }

  IconData get icon {
    switch (this) {
      case ServiceCategory.emergency:
        return Icons.emergency_rounded;
      case ServiceCategory.government:
        return Icons.account_balance_rounded;
      case ServiceCategory.doctors:
        return Icons.local_hospital_rounded;
      case ServiceCategory.lawyers:
        return Icons.gavel_rounded;
      case ServiceCategory.restaurants:
        return Icons.restaurant_rounded;
      case ServiceCategory.cafes:
        return Icons.local_cafe_rounded;
    }
  }

  Color accentColor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (this) {
      case ServiceCategory.emergency:
        return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      case ServiceCategory.government:
        return isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F4C5C);
      case ServiceCategory.doctors:
        return isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
      case ServiceCategory.lawyers:
        return isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA);
      case ServiceCategory.restaurants:
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      case ServiceCategory.cafes:
        return isDark ? const Color(0xFFD6B59C) : const Color(0xFF7C4A2D);
    }
  }

  static ServiceCategory fromId(String raw) {
    final clean = raw.trim().toLowerCase();
    for (final value in ServiceCategory.values) {
      if (value.name == clean || value.title == raw.trim()) {
        return value;
      }
    }
    if (clean.contains('طوار')) return ServiceCategory.emergency;
    if (clean.contains('حكوم')) return ServiceCategory.government;
    if (clean.contains('طبيب') ||
        clean.contains('أطب') ||
        clean.contains('اطب') ||
        clean.contains('مستشف')) {
      return ServiceCategory.doctors;
    }
    if (clean.contains('محام')) return ServiceCategory.lawyers;
    if (clean.contains('مطعم') || clean.contains('مطاع')) {
      return ServiceCategory.restaurants;
    }
    if (clean.contains('كافي') || clean.contains('مقه')) {
      return ServiceCategory.cafes;
    }
    return ServiceCategory.government;
  }
}

class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.category,
    required this.subcategory,
    required this.phone,
    required this.area,
    this.whatsapp = '',
    this.hours = '',
    this.notes = '',
    this.is24h = false,
    this.verified = false,
    this.featured = false,
    this.isCustom = false,
    this.isSynced = false,
  });

  final String id;
  final String name;
  final ServiceCategory category;
  final String subcategory;
  final String phone;
  final String whatsapp;
  final String area;
  final String hours;
  final String notes;
  final bool is24h;
  final bool verified;
  final bool featured;
  final bool isCustom;
  final bool isSynced;

  String get dialablePhone => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  String get cleanWhatsapp {
    var digits = whatsapp.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('01') && digits.length == 11) {
      digits = '2$digits';
    }
    return digits;
  }

  String get shareSummary {
    final buffer = StringBuffer()
      ..writeln(name)
      ..writeln('القسم: ${category.title} — $subcategory')
      ..writeln('الهاتف: $phone')
      ..writeln('العنوان: $area');
    if (hours.trim().isNotEmpty) buffer.writeln('المواعيد: $hours');
    if (notes.trim().isNotEmpty) buffer.writeln('ملاحظات: $notes');
    buffer.write('— تطبيق دليل عزبة البرج');
    return buffer.toString();
  }

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    return ServiceItem(
      id: (json['id'] ?? '').toString().trim().isEmpty
          ? 'item-${DateTime.now().microsecondsSinceEpoch}'
          : json['id'].toString(),
      name: (json['name'] ?? '').toString().trim(),
      category: ServiceCategoryMeta.fromId((json['category'] ?? '').toString()),
      subcategory: (json['subcategory'] ?? '').toString().trim(),
      phone: (json['phone'] ?? '').toString().trim(),
      whatsapp: (json['whatsapp'] ?? '').toString().trim(),
      area: (json['area'] ?? '').toString().trim(),
      hours: (json['hours'] ?? '').toString().trim(),
      notes: (json['notes'] ?? '').toString().trim(),
      is24h: _parseBool(json['is24h']),
      verified: _parseBool(json['verified']),
      featured: _parseBool(json['featured']),
      isCustom: _parseBool(json['isCustom']),
      isSynced: _parseBool(json['isSynced']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category.id,
    'subcategory': subcategory,
    'phone': phone,
    'whatsapp': whatsapp,
    'area': area,
    'hours': hours,
    'notes': notes,
    'is24h': is24h,
    'verified': verified,
    'featured': featured,
    'isCustom': isCustom,
    'isSynced': isSynced,
  };

  static const String csvHeader =
      'id,name,category,subcategory,phone,whatsapp,area,hours,is24h,verified,featured,notes';

  String toCsvRow() {
    String q(String v) => '"${v.replaceAll('"', '""')}"';
    return [
      q(id),
      q(name),
      q(category.id),
      q(subcategory),
      q(phone),
      q(whatsapp),
      q(area),
      q(hours),
      is24h ? 'true' : 'false',
      verified ? 'true' : 'false',
      featured ? 'true' : 'false',
      q(notes),
    ].join(',');
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    final s = value?.toString().trim().toLowerCase() ?? '';
    return s == 'true' || s == '1' || s == 'yes' || s == 'نعم';
  }
}

/// Normalizes Arabic text for forgiving search (ignores hamza variants,
/// ta marbuta / ha, alif maqsura / ya, and diacritics).
String normalizeArabic(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// RFC-4180 compliant CSV parser for Google Sheets published CSV exports.
List<ServiceItem> parseServicesCsv(String rawCsv) {
  final cleaned = rawCsv.replaceFirst('\uFEFF', '');
  final rows = <List<String>>[];
  var currentRow = <String>[];
  var currentField = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < cleaned.length; i++) {
    final ch = cleaned[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < cleaned.length && cleaned[i + 1] == '"') {
          currentField.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        currentField.write(ch);
      }
    } else {
      if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        currentRow.add(currentField.toString().trim());
        currentField = StringBuffer();
      } else if (ch == '\r') {
        if (i + 1 < cleaned.length && cleaned[i + 1] == '\n') i++;
        currentRow.add(currentField.toString().trim());
        if (currentRow.any((cell) => cell.isNotEmpty)) rows.add(currentRow);
        currentRow = <String>[];
        currentField = StringBuffer();
      } else if (ch == '\n') {
        currentRow.add(currentField.toString().trim());
        if (currentRow.any((cell) => cell.isNotEmpty)) rows.add(currentRow);
        currentRow = <String>[];
        currentField = StringBuffer();
      } else {
        currentField.write(ch);
      }
    }
  }
  currentRow.add(currentField.toString().trim());
  if (currentRow.any((cell) => cell.isNotEmpty)) rows.add(currentRow);

  if (rows.length < 2) return const [];

  final headers = rows.first.map((h) => h.trim().toLowerCase()).toList();
  String getCell(List<String> row, List<String> aliases) {
    for (final alias in aliases) {
      final idx = headers.indexOf(alias.toLowerCase());
      if (idx >= 0 && idx < row.length) return row[idx];
    }
    return '';
  }

  final items = <ServiceItem>[];
  for (var r = 1; r < rows.length; r++) {
    final row = rows[r];
    final name = getCell(row, ['name', 'الاسم']);
    final phone = getCell(row, ['phone', 'الهاتف', 'رقم الهاتف']);
    if (name.isEmpty || phone.isEmpty) continue;

    final rawId = getCell(row, ['id', 'المعرف']);
    items.add(
      ServiceItem.fromJson({
        'id': rawId.isEmpty ? 'sheet-$r' : rawId,
        'name': name,
        'category': getCell(row, ['category', 'القسم']),
        'subcategory': getCell(row, ['subcategory', 'التخصص', 'التصنيف الفرعي']),
        'phone': phone,
        'whatsapp': getCell(row, ['whatsapp', 'واتساب']),
        'area': getCell(row, ['area', 'address', 'العنوان', 'المنطقة']),
        'hours': getCell(row, ['hours', 'المواعيد', 'مواعيد العمل']),
        'is24h': getCell(row, ['is24h', '24 ساعة']),
        'verified': getCell(row, ['verified', 'موثق']),
        'featured': getCell(row, ['featured', 'مميز']),
        'notes': getCell(row, ['notes', 'ملاحظات']),
        'isSynced': true,
      }),
    );
  }
  return items;
}
