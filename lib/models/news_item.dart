import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import 'service_item.dart';

enum NewsType {
  opening,
  offer,
  alert,
  general,
}

extension NewsTypeMeta on NewsType {
  String get id => name;

  String get label {
    switch (this) {
      case NewsType.opening:
        return 'افتتاح جديد';
      case NewsType.offer:
        return 'عرض خاص';
      case NewsType.alert:
        return 'تنبيه مهم';
      case NewsType.general:
        return 'خبر عام';
    }
  }

  IconData get icon {
    switch (this) {
      case NewsType.opening:
        return Icons.storefront_rounded;
      case NewsType.offer:
        return Icons.local_offer_rounded;
      case NewsType.alert:
        return Icons.campaign_rounded;
      case NewsType.general:
        return Icons.newspaper_rounded;
    }
  }

  Color badgeColor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (this) {
      case NewsType.opening:
        return isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
      case NewsType.offer:
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      case NewsType.alert:
        return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      case NewsType.general:
        return isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F4C5C);
    }
  }

  static NewsType fromId(String raw) {
    final clean = raw.trim().toLowerCase();
    for (final v in NewsType.values) {
      if (v.name == clean || v.label == raw.trim()) return v;
    }
    return NewsType.general;
  }
}

class NewsItem {
  const NewsItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.zone,
    this.phone = '',
    this.whatsapp = '',
    this.imageUrl = '',
    this.active = true,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final NewsType type;
  final ServiceZone zone;
  final String phone;
  final String whatsapp;
  final String imageUrl;
  final bool active;
  final String createdAt;

  String get dialablePhone => phone.replaceAll(RegExp(r'[^0-9+]'), '');
  bool get hasPhone => dialablePhone.isNotEmpty;

  String get cleanWhatsapp {
    var digits = whatsapp.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('01') && digits.length == 11) {
      digits = '2$digits';
    }
    return digits;
  }

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      id: (json['id'] ?? '').toString().trim().isEmpty
          ? 'news-${DateTime.now().microsecondsSinceEpoch}'
          : json['id'].toString().trim(),
      title: (json['title'] ?? '').toString().trim(),
      body: (json['body'] ?? '').toString().trim(),
      type: NewsTypeMeta.fromId((json['type'] ?? '').toString()),
      zone: ServiceZoneMeta.fromId((json['zone'] ?? 'national').toString()),
      phone: (json['phone'] ?? '').toString().trim(),
      whatsapp: (json['whatsapp'] ?? '').toString().trim(),
      imageUrl: (json['imageUrl'] ?? '').toString().trim(),
      active: json['active'] is bool ? json['active'] as bool : true,
      createdAt: (json['createdAt'] ?? '').toString().trim().isEmpty
          ? DateTime.now().toUtc().toIso8601String()
          : json['createdAt'].toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type.id,
    'zone': zone.id,
    'phone': phone,
    'whatsapp': whatsapp,
    'imageUrl': imageUrl,
    'active': active,
    'createdAt': createdAt,
  };

  /// Strict payload matching `firestore.rules` for `/news/{newsId}`.
  Map<String, dynamic> toFirestoreJson({String? updatedAtIso}) => {
    'id': id,
    'title': title,
    'body': body,
    'type': type.id,
    'zone': zone.id,
    'phone': phone,
    'whatsapp': whatsapp,
    'imageUrl': imageUrl,
    'active': active,
    'createdAt': createdAt,
    'updatedAt': updatedAtIso ?? DateTime.now().toUtc().toIso8601String(),
  };

  NewsItem copyWith({
    String? id,
    String? title,
    String? body,
    NewsType? type,
    ServiceZone? zone,
    String? phone,
    String? whatsapp,
    String? imageUrl,
    bool? active,
    String? createdAt,
  }) {
    return NewsItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      zone: zone ?? this.zone,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      imageUrl: imageUrl ?? this.imageUrl,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AppDisplaySettings {
  const AppDisplaySettings({
    this.appName = AppConfig.appName,
    this.appSubtitle = AppConfig.appSubtitle,
    this.tickerEnabled = true,
  });

  final String appName;
  final String appSubtitle;
  final bool tickerEnabled;

  factory AppDisplaySettings.fromJson(Map<String, dynamic> json) {
    final name = (json['appName'] ?? '').toString().trim();
    final sub = (json['appSubtitle'] ?? '').toString().trim();
    return AppDisplaySettings(
      appName: name.isEmpty ? AppConfig.appName : name,
      appSubtitle: sub.isEmpty ? AppConfig.appSubtitle : sub,
      tickerEnabled:
          json['tickerEnabled'] is bool ? json['tickerEnabled'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() => {
    'appName': appName,
    'appSubtitle': appSubtitle,
    'tickerEnabled': tickerEnabled,
  };

  /// Strict payload matching `firestore.rules` for `/settings/app`.
  Map<String, dynamic> toFirestoreJson({String? updatedAtIso}) => {
    'appName': appName,
    'appSubtitle': appSubtitle,
    'tickerEnabled': tickerEnabled,
    'updatedAt': updatedAtIso ?? DateTime.now().toUtc().toIso8601String(),
  };

  AppDisplaySettings copyWith({
    String? appName,
    String? appSubtitle,
    bool? tickerEnabled,
  }) {
    return AppDisplaySettings(
      appName: appName ?? this.appName,
      appSubtitle: appSubtitle ?? this.appSubtitle,
      tickerEnabled: tickerEnabled ?? this.tickerEnabled,
    );
  }
}
