import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class LauncherHelper {
  static final RegExp _coordsRegex = RegExp(
    r'^-?[0-9]{1,2}\.[0-9]+,\s*-?[0-9]{1,3}\.[0-9]+$',
  );

  static bool isCoordinates(String raw) => _coordsRegex.hasMatch(raw.trim());

  static bool isValidMapInput(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return true;
    return t.startsWith('https://') ||
        t.startsWith('http://') ||
        isCoordinates(t);
  }

  static Uri? resolveMapUri(String name, String area, {String mapUrl = ''}) {
    final clean = mapUrl.trim();
    if (clean.startsWith('https://') || clean.startsWith('http://')) {
      return Uri.tryParse(clean);
    }
    if (isCoordinates(clean)) {
      final compact = clean.replaceAll(' ', '');
      return Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$compact',
      );
    }
    final query = Uri.encodeComponent('$name $area دمياط مصر');
    return Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
  }

  static Future<void> callPhone(BuildContext context, String rawPhone) async {
    final cleaned = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) {
      _showMessage(context, 'لا يوجد رقم هاتف متاح');
      return;
    }
    final uri = Uri(scheme: 'tel', path: cleaned);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      await copyText(context, rawPhone, message: 'تم نسخ الرقم: $rawPhone');
    }
  }

  static Future<void> openWhatsApp(
    BuildContext context,
    String cleanWhatsapp, {
    String? message,
  }) async {
    if (cleanWhatsapp.isEmpty) {
      _showMessage(context, 'رقم واتساب غير متاح لهذه الخدمة');
      return;
    }
    final query = (message != null && message.trim().isNotEmpty)
        ? '?text=${Uri.encodeComponent(message.trim())}'
        : '';
    final uri = Uri.parse('https://wa.me/$cleanWhatsapp$query');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      _showMessage(context, 'تعذّر فتح واتساب على هذا الجهاز');
    }
  }

  static Future<void> openMaps(
    BuildContext context,
    String name,
    String area, {
    String mapUrl = '',
  }) async {
    final uri = resolveMapUri(name, area, mapUrl: mapUrl);
    if (uri == null) {
      _showMessage(context, 'رابط الخريطة غير صالح');
      return;
    }
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      _showMessage(context, 'تعذّر فتح خرائط Google');
    }
  }

  static Future<void> openGoogleMapsPicker(BuildContext context) async {
    final uri = Uri.parse('https://www.google.com/maps');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      _showMessage(context, 'تعذّر فتح خرائط Google');
    }
  }

  static Future<void> copyText(
    BuildContext context,
    String text, {
    String? message,
  }) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      _showMessage(context, message ?? 'تم النسخ بنجاح');
    }
  }

  static void _showMessage(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}
