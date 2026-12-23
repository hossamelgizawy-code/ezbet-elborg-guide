import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Renders an optional business/person logo or photo from either a compressed
/// `data:image/...;base64,...` URI (stored directly in Firestore) or an
/// `http(s)://` image URL, with a graceful icon fallback.
class EntityAvatar extends StatelessWidget {
  const EntityAvatar({
    super.key,
    required this.imageUrl,
    required this.fallbackIcon,
    required this.accentColor,
    this.size = 48,
    this.borderRadius = 12,
  });

  final String imageUrl;
  final IconData fallbackIcon;
  final Color accentColor;
  final double size;
  final double borderRadius;

  static Uint8List? tryDecodeDataUri(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('data:image/')) return null;
    final commaIdx = trimmed.indexOf(',');
    if (commaIdx <= 0 || commaIdx + 1 >= trimmed.length) return null;
    try {
      return base64Decode(trimmed.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }

  static bool isValidImageSource(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return true;
    return t.startsWith('https://') ||
        t.startsWith('http://') ||
        t.startsWith('data:image/jpeg;base64,') ||
        t.startsWith('data:image/jpg;base64,') ||
        t.startsWith('data:image/png;base64,') ||
        t.startsWith('data:image/webp;base64,');
  }

  @override
  Widget build(BuildContext context) {
    final clean = imageUrl.trim();
    final radius = BorderRadius.circular(borderRadius);

    Widget fallback() => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.12),
        borderRadius: radius,
      ),
      child: Icon(fallbackIcon, color: accentColor, size: size * 0.52),
    );

    if (clean.isEmpty) return fallback();

    final dataBytes = tryDecodeDataUri(clean);
    if (dataBytes != null) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          dataBytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback(),
        ),
      );
    }

    if (clean.startsWith('https://') || clean.startsWith('http://')) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.network(
          clean,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback(),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return fallback();
          },
        ),
      );
    }

    return fallback();
  }
}
