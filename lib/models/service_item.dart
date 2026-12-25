import 'package:material_ui/material_ui.dart';

enum ServiceCategory {
  emergency,
  government,
  doctors,
  pharmacies,
  labs,
  radiology,
  physio,
  sports,
  lawyers,
  marine,
  craftsmen,
  transport,
  markets,
  education,
  restaurants,
  cafes,
  places,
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
      case ServiceCategory.pharmacies:
        return 'صيدليات';
      case ServiceCategory.labs:
        return 'معامل التحاليل';
      case ServiceCategory.radiology:
        return 'مراكز الأشعة';
      case ServiceCategory.physio:
        return 'العلاج الطبيعي والتأهيل';
      case ServiceCategory.sports:
        return 'خدمات الرياضة';
      case ServiceCategory.lawyers:
        return 'محامون';
      case ServiceCategory.marine:
        return 'صيد ومراكب وجمعية الصيادين';
      case ServiceCategory.craftsmen:
        return 'صنايعية وحرف';
      case ServiceCategory.transport:
        return 'مواصلات ومعديات';
      case ServiceCategory.markets:
        return 'سوبر ماركت ومحلات';
      case ServiceCategory.education:
        return 'مدارس وتعليم';
      case ServiceCategory.restaurants:
        return 'مطاعم';
      case ServiceCategory.cafes:
        return 'كافيهات';
      case ServiceCategory.places:
        return 'معالم وأماكن';
    }
  }

  String get shortTitle {
    switch (this) {
      case ServiceCategory.government:
        return 'حكومي';
      case ServiceCategory.doctors:
        return 'أطباء';
      case ServiceCategory.labs:
        return 'تحاليل';
      case ServiceCategory.radiology:
        return 'أشعة';
      case ServiceCategory.physio:
        return 'علاج طبيعي';
      case ServiceCategory.sports:
        return 'رياضة';
      case ServiceCategory.marine:
        return 'صيد ومراكب';
      case ServiceCategory.craftsmen:
        return 'صنايعية';
      case ServiceCategory.transport:
        return 'معديات';
      case ServiceCategory.markets:
        return 'محلات';
      case ServiceCategory.education:
        return 'مدارس';
      default:
        return title;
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
      case ServiceCategory.pharmacies:
        return 'صيدليات وتوصيل أدوية';
      case ServiceCategory.labs:
        return 'تحاليل طبية وفحوصات شاملة';
      case ServiceCategory.radiology:
        return 'أشعة عادية، مقطعية، سونار';
      case ServiceCategory.physio:
        return 'علاج طبيعي وتأهيل رياضي';
      case ServiceCategory.sports:
        return 'مراكز شباب، جيم، ملاعب';
      case ServiceCategory.lawyers:
        return 'مدني، جنائي، أسرة وعقاري';
      case ServiceCategory.marine:
        return 'جمعية الصيادين، مراكب، شباك';
      case ServiceCategory.craftsmen:
        return 'سباك، كهربائي، نجار، تكييف';
      case ServiceCategory.transport:
        return 'معديات النيل، تاكسي، نقل';
      case ServiceCategory.markets:
        return 'سوبر ماركت، مخابز، حلويات';
      case ServiceCategory.education:
        return 'مدارس، حضانات، مكتبات';
      case ServiceCategory.restaurants:
        return 'أسماك، مشويات، وجبات';
      case ServiceCategory.cafes:
        return 'قهوة وجلسات على النيل';
      case ServiceCategory.places:
        return 'طابية عرابي، كورنيش ومرافق';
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
      case ServiceCategory.pharmacies:
        return Icons.local_pharmacy_rounded;
      case ServiceCategory.labs:
        return Icons.biotech_rounded;
      case ServiceCategory.radiology:
        return Icons.medical_information_rounded;
      case ServiceCategory.physio:
        return Icons.accessibility_new_rounded;
      case ServiceCategory.sports:
        return Icons.sports_soccer_rounded;
      case ServiceCategory.lawyers:
        return Icons.gavel_rounded;
      case ServiceCategory.marine:
        return Icons.directions_boat_rounded;
      case ServiceCategory.craftsmen:
        return Icons.handyman_rounded;
      case ServiceCategory.transport:
        return Icons.commute_rounded;
      case ServiceCategory.markets:
        return Icons.storefront_rounded;
      case ServiceCategory.education:
        return Icons.school_rounded;
      case ServiceCategory.restaurants:
        return Icons.restaurant_rounded;
      case ServiceCategory.cafes:
        return Icons.local_cafe_rounded;
      case ServiceCategory.places:
        return Icons.place_rounded;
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
      case ServiceCategory.pharmacies:
        return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
      case ServiceCategory.labs:
        return isDark ? const Color(0xFF67E8F9) : const Color(0xFF0E7490);
      case ServiceCategory.radiology:
        return isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF);
      case ServiceCategory.physio:
        return isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E);
      case ServiceCategory.sports:
        return isDark ? const Color(0xFFA3E635) : const Color(0xFF4D7C0F);
      case ServiceCategory.lawyers:
        return isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA);
      case ServiceCategory.marine:
        return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
      case ServiceCategory.craftsmen:
        return isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
      case ServiceCategory.transport:
        return isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
      case ServiceCategory.markets:
        return isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D);
      case ServiceCategory.education:
        return isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE);
      case ServiceCategory.restaurants:
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      case ServiceCategory.cafes:
        return isDark ? const Color(0xFFD6B59C) : const Color(0xFF7C4A2D);
      case ServiceCategory.places:
        return isDark ? const Color(0xFF86EFAC) : const Color(0xFF047857);
    }
  }

  /// Balanced 5x3 grid shown on HomeScreen (cafes & places sit in the paired banner below).
  static const List<ServiceCategory> homeGrid = [
    ServiceCategory.emergency,
    ServiceCategory.government,
    ServiceCategory.doctors,
    ServiceCategory.pharmacies,
    ServiceCategory.labs,
    ServiceCategory.radiology,
    ServiceCategory.physio,
    ServiceCategory.sports,
    ServiceCategory.lawyers,
    ServiceCategory.marine,
    ServiceCategory.craftsmen,
    ServiceCategory.transport,
    ServiceCategory.markets,
    ServiceCategory.education,
    ServiceCategory.restaurants,
  ];

  static ServiceCategory fromId(String raw) {
    final clean = raw.trim().toLowerCase();
    for (final value in ServiceCategory.values) {
      if (value.name == clean ||
          value.title == raw.trim() ||
          value.shortTitle == raw.trim()) {
        return value;
      }
    }
    if (clean.contains('طوار')) return ServiceCategory.emergency;
    if (clean.contains('حكوم')) return ServiceCategory.government;
    if (clean.contains('تحاليل') || clean.contains('معمل')) {
      return ServiceCategory.labs;
    }
    if (clean.contains('أشع') || clean.contains('اشع')) {
      return ServiceCategory.radiology;
    }
    if (clean.contains('علاج طبيعي') ||
        clean.contains('تاهيل') ||
        clean.contains('تأهيل')) {
      return ServiceCategory.physio;
    }
    if (clean.contains('رياض') ||
        clean.contains('شباب') ||
        clean.contains('جيم') ||
        clean.contains('ملعب')) {
      return ServiceCategory.sports;
    }
    if (clean.contains('صيدل')) return ServiceCategory.pharmacies;
    if (clean.contains('طبيب') ||
        clean.contains('أطب') ||
        clean.contains('اطب') ||
        clean.contains('مستشف')) {
      return ServiceCategory.doctors;
    }
    if (clean.contains('محام')) return ServiceCategory.lawyers;
    if (clean.contains('صيد') ||
        clean.contains('صياد') ||
        clean.contains('مركب') ||
        clean.contains('مراكب') ||
        clean.contains('بحر')) {
      return ServiceCategory.marine;
    }
    if (clean.contains('صنايع') ||
        clean.contains('حرف') ||
        clean.contains('سباك') ||
        clean.contains('نجار') ||
        clean.contains('كهربائ')) {
      return ServiceCategory.craftsmen;
    }
    if (clean.contains('معدي') ||
        clean.contains('مواصل') ||
        clean.contains('تاكس')) {
      return ServiceCategory.transport;
    }
    if (clean.contains('محل') ||
        clean.contains('ماركت') ||
        clean.contains('سوبر') ||
        clean.contains('مخبز')) {
      return ServiceCategory.markets;
    }
    if (clean.contains('مدرس') ||
        clean.contains('مدارس') ||
        clean.contains('تعليم') ||
        clean.contains('حضان')) {
      return ServiceCategory.education;
    }
    if (clean.contains('مطعم') || clean.contains('مطاع')) {
      return ServiceCategory.restaurants;
    }
    if (clean.contains('كافي') || clean.contains('مقه')) {
      return ServiceCategory.cafes;
    }
    if (clean.contains('معلم') ||
        clean.contains('معالم') ||
        clean.contains('مكان') ||
        clean.contains('أماكن') ||
        clean.contains('اماكن') ||
        clean.contains('مسجد')) {
      return ServiceCategory.places;
    }
    return ServiceCategory.government;
  }
}

enum ServiceZone {
  ezbetElBorg,
  rasElBar,
  sheikhDorgham,
  national,
}

extension ServiceZoneMeta on ServiceZone {
  String get id => name;

  String get label {
    switch (this) {
      case ServiceZone.ezbetElBorg:
        return 'عزبة البرج';
      case ServiceZone.rasElBar:
        return 'رأس البر';
      case ServiceZone.sheikhDorgham:
        return 'الشيخ ضرغام';
      case ServiceZone.national:
        return 'قومي / للكل';
    }
  }

  /// Zones selectable as individual town/area filters in the UI.
  static const List<ServiceZone> selectableZones = [
    ServiceZone.ezbetElBorg,
    ServiceZone.rasElBar,
    ServiceZone.sheikhDorgham,
  ];

  static ServiceZone fromId(
    String raw, {
    String fallbackArea = '',
    String fallbackName = '',
    ServiceCategory? category,
  }) {
    final clean = raw.trim().toLowerCase();
    for (final z in ServiceZone.values) {
      if (z.name.toLowerCase() == clean || z.label == raw.trim()) return z;
    }
    if (clean.contains('راس') || clean.contains('رأس')) {
      return ServiceZone.rasElBar;
    }
    if (clean.contains('ضرغام') || clean.contains('درغام')) {
      return ServiceZone.sheikhDorgham;
    }
    if (clean.contains('قومي') || clean.contains('national')) {
      return ServiceZone.national;
    }
    if (clean.contains('عزبه') || clean.contains('عزبة')) {
      return ServiceZone.ezbetElBorg;
    }
    // Smart fallback when importing older sheets without a zone column
    final hay = '$fallbackName $fallbackArea';
    if (hay.contains('الشيخ ضرغام') || hay.contains('الشيخ درغام')) {
      return ServiceZone.sheikhDorgham;
    }
    if (hay.contains('رأس البر') && !hay.contains('عزبة البرج')) {
      return ServiceZone.rasElBar;
    }
    if (category == ServiceCategory.emergency) {
      return ServiceZone.national;
    }
    return ServiceZone.ezbetElBorg;
  }
}

class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.category,
    this.customCategoryId = '',
    required this.subcategory,
    required this.phone,
    required this.area,
    this.mapUrl = '',
    this.zone = ServiceZone.ezbetElBorg,
    this.whatsapp = '',
    this.hours = '',
    this.notes = '',
    this.is24h = false,
    this.verified = false,
    this.featured = false,
    this.sortOrder = 0,
    this.imageUrl = '',
    this.isCustom = false,
    this.isSynced = false,
  });

  final String id;
  final String name;
  final ServiceCategory category;
  final String customCategoryId;
  final String subcategory;
  final ServiceZone zone;
  final String phone;
  final String whatsapp;
  final String area;
  final String mapUrl;
  final String hours;
  final String notes;
  final bool is24h;
  final bool verified;
  final bool featured;

  /// Display priority inside categories and search results.
  /// `1` appears first, `2` second, etc. `0` means default order
  /// (after prioritized items, with `featured` ranked ahead of regular items).
  final int sortOrder;
  final String imageUrl;
  final bool isCustom;
  final bool isSynced;

  bool get hasExactMapPin => mapUrl.trim().isNotEmpty;

  String get dialablePhone => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  bool get hasPhone => dialablePhone.isNotEmpty;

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
      ..writeln('المنطقة: ${zone.label}')
      ..writeln('القسم: ${category.title} — $subcategory');
    if (hasPhone) buffer.writeln('الهاتف: $phone');
    buffer.writeln('العنوان: $area');
    if (hours.trim().isNotEmpty) buffer.writeln('المواعيد: $hours');
    if (notes.trim().isNotEmpty) buffer.writeln('ملاحظات: $notes');
    buffer.write('— تطبيق دليلك');
    return buffer.toString();
  }

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    final category =
        ServiceCategoryMeta.fromId((json['category'] ?? '').toString());
    final name = (json['name'] ?? '').toString().trim();
    final area = (json['area'] ?? '').toString().trim();
    return ServiceItem(
      id: (json['id'] ?? '').toString().trim().isEmpty
          ? 'item-${DateTime.now().microsecondsSinceEpoch}'
          : json['id'].toString(),
      name: name,
      category: category,
      customCategoryId: (json['customCategoryId'] ?? '').toString().trim(),
      subcategory: (json['subcategory'] ?? '').toString().trim(),
      zone: ServiceZoneMeta.fromId(
        (json['zone'] ?? '').toString(),
        fallbackArea: area,
        fallbackName: name,
        category: category,
      ),
      phone: (json['phone'] ?? '').toString().trim(),
      whatsapp: (json['whatsapp'] ?? '').toString().trim(),
      area: area,
      mapUrl: (json['mapUrl'] ?? '').toString().trim(),
      hours: (json['hours'] ?? '').toString().trim(),
      notes: (json['notes'] ?? '').toString().trim(),
      is24h: _parseBool(json['is24h']),
      verified: _parseBool(json['verified']),
      featured: _parseBool(json['featured']),
      sortOrder: _parseSortOrder(json['sortOrder']),
      imageUrl: (json['imageUrl'] ?? '').toString().trim(),
      isCustom: _parseBool(json['isCustom']),
      isSynced: _parseBool(json['isSynced']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category.id,
    'customCategoryId': customCategoryId,
    'subcategory': subcategory,
    'zone': zone.id,
    'phone': phone,
    'whatsapp': whatsapp,
    'area': area,
    'mapUrl': mapUrl,
    'hours': hours,
    'notes': notes,
    'is24h': is24h,
    'verified': verified,
    'featured': featured,
    'sortOrder': sortOrder,
    'imageUrl': imageUrl,
    'isCustom': isCustom,
    'isSynced': isSynced,
  };

  /// Strict payload matching `firestore.rules` (`hasOnlyAllowedFields`).
  /// Excludes local-only flags (`isCustom`, `isSynced`).
  Map<String, dynamic> toFirestoreJson({String? updatedAtIso}) => {
    'id': id,
    'name': name,
    'category': category.id,
    'customCategoryId': customCategoryId,
    'subcategory': subcategory,
    'zone': zone.id,
    'phone': phone,
    'whatsapp': whatsapp,
    'area': area,
    'mapUrl': mapUrl,
    'hours': hours,
    'notes': notes,
    'is24h': is24h,
    'verified': verified,
    'featured': featured,
    'sortOrder': sortOrder,
    'imageUrl': imageUrl,
    'updatedAt':
        updatedAtIso ?? DateTime.now().toUtc().toIso8601String(),
  };

  ServiceItem copyWith({
    String? id,
    String? name,
    ServiceCategory? category,
    String? customCategoryId,
    String? subcategory,
    ServiceZone? zone,
    String? phone,
    String? whatsapp,
    String? area,
    String? mapUrl,
    String? hours,
    String? notes,
    bool? is24h,
    bool? verified,
    bool? featured,
    int? sortOrder,
    String? imageUrl,
    bool? isCustom,
    bool? isSynced,
  }) {
    return ServiceItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      customCategoryId: customCategoryId ?? this.customCategoryId,
      subcategory: subcategory ?? this.subcategory,
      zone: zone ?? this.zone,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      area: area ?? this.area,
      mapUrl: mapUrl ?? this.mapUrl,
      hours: hours ?? this.hours,
      notes: notes ?? this.notes,
      is24h: is24h ?? this.is24h,
      verified: verified ?? this.verified,
      featured: featured ?? this.featured,
      sortOrder: sortOrder ?? this.sortOrder,
      imageUrl: imageUrl ?? this.imageUrl,
      isCustom: isCustom ?? this.isCustom,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  static const String csvHeader =
      'id,name,category,subcategory,zone,phone,whatsapp,area,hours,is24h,verified,featured,notes';

  String toCsvRow() {
    String q(String v) => '"${v.replaceAll('"', '""')}"';
    return [
      q(id),
      q(name),
      q(category.id),
      q(subcategory),
      q(zone.id),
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
    if (name.isEmpty) continue;

    final rawId = getCell(row, ['id', 'المعرف']);
    items.add(
      ServiceItem.fromJson({
        'id': rawId.isEmpty ? 'sheet-$r' : rawId,
        'name': name,
        'category': getCell(row, ['category', 'القسم']),
        'subcategory': getCell(row, ['subcategory', 'التخصص', 'التصنيف الفرعي']),
        'zone': getCell(row, ['zone', 'city', 'المدينة']),
        'phone': getCell(row, ['phone', 'الهاتف', 'رقم الهاتف']),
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

int _parseSortOrder(dynamic value) {
  if (value is int) return value.clamp(0, 9999);
  if (value is num) return value.toInt().clamp(0, 9999);
  if (value is String) {
    final parsed = int.tryParse(value.trim());
    if (parsed != null) return parsed.clamp(0, 9999);
  }
  return 0;
}

/// Combined ranking comparator for categories, search results, and featured items:
/// 1. Explicit positive `sortOrder` (`1`, `2`, `3`...) always comes first ascending.
/// 2. Items with `featured == true` rank ahead of non-featured items on ties / `0`.
/// 3. Remaining ties sort alphabetically by Arabic name.
int compareServiceItems(ServiceItem a, ServiceItem b) {
  final aHasOrder = a.sortOrder > 0;
  final bHasOrder = b.sortOrder > 0;
  if (aHasOrder && bHasOrder) {
    final byOrder = a.sortOrder.compareTo(b.sortOrder);
    if (byOrder != 0) return byOrder;
  } else if (aHasOrder != bHasOrder) {
    return aHasOrder ? -1 : 1;
  }
  if (a.featured != b.featured) return a.featured ? -1 : 1;
  return a.name.compareTo(b.name);
}
