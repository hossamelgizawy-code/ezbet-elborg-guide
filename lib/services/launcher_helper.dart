import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class LauncherHelper {
  static Future<void> callPhone(BuildContext context, String rawPhone) async {
    final clean = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) {
      _toast(context, 'لا يوجد رقم هاتف متاح');
      return;
    }
    final uri = Uri(scheme: 'tel', path: clean);
    final ok = await _tryLaunch(uri, LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      await Clipboard.setData(ClipboardData(text: clean));
      if (context.mounted) {
        _toast(context, 'تعذّر فتح الاتصال — تم نسخ الرقم: $clean');
      }
    }
  }

  static Future<void> openWhatsApp(
    BuildContext context,
    String cleanWhatsapp, {
    String message = '',
  }) async {
    if (cleanWhatsapp.isEmpty) {
      _toast(context, 'لا يوجد رقم واتساب متاح');
      return;
    }
    final encoded = message.trim().isEmpty
        ? ''
        : '?text=${Uri.encodeComponent(message.trim())}';
    final uri = Uri.parse('https://wa.me/$cleanWhatsapp$encoded');
    final ok = await _tryLaunch(uri, LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      _toast(context, 'تعذّر فتح واتساب على هذا الجهاز');
    }
  }

  static Future<void> openMaps(
    BuildContext context,
    String name,
    String area,
  ) async {
    final query = Uri.encodeComponent('$name $area عزبة البرج دمياط');
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    final ok = await _tryLaunch(uri, LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      _toast(context, 'تعذّر فتح خرائط Google');
    }
  }

  static Future<void> copyText(
    BuildContext context,
    String text, {
    String message = 'تم النسخ إلى الحافظة',
  }) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) _toast(context, message);
  }

  static Future<bool> _tryLaunch(Uri uri, LaunchMode mode) async {
    try {
      return await launchUrl(uri, mode: mode);
    } catch (_) {
      return false;
    }
  }

  static void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          duration: const Duration(seconds: 2),
        ),
      );
  }
}
