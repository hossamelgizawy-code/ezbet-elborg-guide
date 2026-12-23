/// Central configuration for the app owner ("دليل عزبة البرج").
///
/// Update these values before publishing to Google Play / Apple App Store:
/// - [adminPhone] & [adminWhatsApp]: your contact phone/WhatsApp for residents
///   and business owners to request adding, editing, or deleting listings.
/// - [officialSheetCsvUrl]: the published read-only CSV link of your Google
///   Sheet (File -> Share -> Publish to web -> الخدمات -> CSV).
///   Only YOUR Google Account can edit that sheet — regular app users can only
///   read and sync updates from it.
class AppConfig {
  static const String appName = 'دليل عزبة البرج';

  /// Owner phone number displayed in the Contact tab (e.g. '01012345678').
  static const String adminPhone = '01222422455';

  /// Owner WhatsApp number in international format without '+' (e.g. '201012345678').
  static const String adminWhatsApp = '201222422455';

  /// Optional owner email for inquiries or removal requests.
  static const String adminEmail = '';

  /// Published read-only Google Sheet CSV URL used by the "تحديث الدليل" button.
  static const String officialSheetCsvUrl = '';

  /// Convenience PIN to keep local diagnostic/admin tools out of casual view.
  /// Real data security is enforced by Google Sheets permissions (only your
  /// Google Account has edit access to the published spreadsheet).
  static const String adminToolsPin = '2026';

  static bool get hasAdminPhone =>
      adminPhone.replaceAll(RegExp(r'[^0-9+]'), '').isNotEmpty;

  static bool get hasAdminWhatsApp =>
      adminWhatsApp.replaceAll(RegExp(r'[^0-9]'), '').isNotEmpty;

  static bool get hasOfficialSheet => officialSheetCsvUrl.trim().isNotEmpty;
}
