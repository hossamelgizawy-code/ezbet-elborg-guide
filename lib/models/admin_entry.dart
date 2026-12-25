/// Lowercases and trims an email address for deterministic `/admins/{email}` IDs.
String normalizeAdminEmail(String raw) => raw.trim().toLowerCase();

final RegExp _kAdminEmailPattern =
    RegExp(r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$');

bool isValidAdminEmail(String raw) {
  final clean = normalizeAdminEmail(raw);
  return clean.isNotEmpty &&
      clean.length <= 120 &&
      _kAdminEmailPattern.hasMatch(clean);
}

/// Co-admin entry managed strictly by the Super Owner under `/admins/{email}`.
class AdminEntry {
  const AdminEntry({
    required this.email,
    this.label = '',
    this.active = true,
    required this.addedAt,
  });

  final String email;
  final String label;
  final bool active;
  final String addedAt;

  factory AdminEntry.fromJson(Map<String, dynamic> json) {
    final emailRaw = normalizeAdminEmail((json['email'] ?? '').toString());
    final addedRaw = (json['addedAt'] ?? '').toString().trim();
    return AdminEntry(
      email: emailRaw,
      label: (json['label'] ?? '').toString().trim(),
      active: json['active'] is bool ? json['active'] as bool : true,
      addedAt:
          addedRaw.isEmpty ? DateTime.now().toUtc().toIso8601String() : addedRaw,
    );
  }

  Map<String, dynamic> toJson() => {
    'email': normalizeAdminEmail(email),
    'label': label.trim(),
    'active': active,
    'addedAt': addedAt,
  };

  /// Strict payload matching `firestore.rules` for `/admins/{adminEmail}`.
  Map<String, dynamic> toFirestoreJson({String? updatedAtIso}) => {
    'email': normalizeAdminEmail(email),
    'label': label.trim(),
    'active': active,
    'addedAt': addedAt,
    'updatedAt': updatedAtIso ?? DateTime.now().toUtc().toIso8601String(),
  };

  AdminEntry copyWith({
    String? email,
    String? label,
    bool? active,
    String? addedAt,
  }) {
    return AdminEntry(
      email: email ?? this.email,
      label: label ?? this.label,
      active: active ?? this.active,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
