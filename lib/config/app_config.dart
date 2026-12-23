/// Central configuration for the app owner ("دليلك").
class AppConfig {
  static const String appName = 'دليلك';

  /// Default subtitle under the app header (also editable live via Firestore).
  static const String appSubtitle =
      'عزبة البرج • رأس البر • الشيخ ضرغام (دمياط)';

  /// Owner phone number displayed in the Contact tab.
  static const String adminPhone = '01222422455';

  /// Owner WhatsApp number in international format without '+'.
  static const String adminWhatsApp = '20122422455';

  /// Verified Google account allowed to add / edit / delete directory entries.
  /// Enforced server-side by Cloud Firestore Security Rules (`firestore.rules`).
  static const String ownerEmail = 'hossamelgizawy@gmail.com';

  /// Named Cloud Firestore Enterprise database ID.
  static const String firebaseDatabaseId = 'ezbet-elborg-db';

  /// Optional owner email for inquiries or removal requests.
  static const String adminEmail = '';

  /// Optional backup published Google Sheet CSV URL (legacy fallback).
  static const String officialSheetCsvUrl = '';

  static bool get hasAdminPhone =>
      adminPhone.replaceAll(RegExp(r'[^0-9+]'), '').isNotEmpty;

  static bool get hasAdminWhatsApp =>
      adminWhatsApp.replaceAll(RegExp(r'[^0-9]'), '').isNotEmpty;

  static bool get hasOfficialSheet => officialSheetCsvUrl.trim().isNotEmpty;
}
