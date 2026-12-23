import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'entity_avatar.dart';

/// Reusable owner-editor field to pick a compressed logo/photo from the phone
/// gallery OR paste a direct HTTPS image URL.
class ImageInputField extends StatefulWidget {
  const ImageInputField({
    super.key,
    required this.initialUrl,
    required this.fallbackIcon,
    required this.accentColor,
    required this.onChanged,
    this.label = 'صورة أو لوجو (اختياري)',
  });

  final String initialUrl;
  final IconData fallbackIcon;
  final Color accentColor;
  final ValueChanged<String> onChanged;
  final String label;

  @override
  State<ImageInputField> createState() => _ImageInputFieldState();
}

class _ImageInputFieldState extends State<ImageInputField> {
  static const int _maxDataUriLength = 120000;

  late String _currentValue;
  late final TextEditingController _urlCtrl;
  final _picker = ImagePicker();
  bool _picking = false;
  String _error = '';

  bool get _isDataUri => _currentValue.startsWith('data:image/');

  @override
  void initState() {
    super.initState();
    _currentValue = widget.initialUrl.trim();
    _urlCtrl = TextEditingController(text: _isDataUri ? '' : _currentValue);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    setState(() {
      _picking = true;
      _error = '';
    });
    try {
      // Compress tightly first so the Base64 data URI stays small in Firestore
      // and loads instantaneously even on slow mobile connections / offline.
      XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 240,
        maxHeight: 240,
        imageQuality: 65,
      );
      if (file == null) {
        if (mounted) setState(() => _picking = false);
        return;
      }

      var bytes = await file.readAsBytes();
      var ext = _inferMimeSubtype(file.name);
      var dataUri = 'data:image/$ext;base64,${base64Encode(bytes)}';

      // Retry with tighter bounds if the chosen image was unusually detailed.
      if (dataUri.length > _maxDataUriLength) {
        file = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 160,
          maxHeight: 160,
          imageQuality: 50,
        );
        if (file == null) {
          if (mounted) setState(() => _picking = false);
          return;
        }
        bytes = await file.readAsBytes();
        ext = _inferMimeSubtype(file.name);
        dataUri = 'data:image/$ext;base64,${base64Encode(bytes)}';
      }

      if (dataUri.length > _maxDataUriLength) {
        if (!mounted) return;
        setState(() {
          _picking = false;
          _error =
              'حجم الصورة كبير جداً. اختر صورة أصغر أو الصق رابط https مباشر.';
        });
        return;
      }

      _urlCtrl.clear();
      if (!mounted) return;
      setState(() {
        _currentValue = dataUri;
        _picking = false;
      });
      widget.onChanged(dataUri);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _picking = false;
        _error = 'تعذّر فتح معرض الصور. جرّب لصق رابط الصورة مباشرةً.';
      });
    }
  }

  String _inferMimeSubtype(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'png';
    if (lower.endsWith('.webp')) return 'webp';
    return 'jpeg';
  }

  void _clear() {
    _urlCtrl.clear();
    setState(() {
      _currentValue = '';
      _error = '';
    });
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EntityAvatar(
                imageUrl: _currentValue,
                fallbackIcon: widget.fallbackIcon,
                accentColor: widget.accentColor,
                size: 54,
                borderRadius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: _picking ? null : _pickFromGallery,
                          icon: _picking
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.photo_library_outlined,
                                  size: 16,
                                ),
                          label: const Text(
                            'من الهاتف',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        if (_currentValue.isNotEmpty)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: scheme.error,
                            ),
                            onPressed: _clear,
                            icon: const Icon(Icons.close_rounded, size: 16),
                            label: const Text(
                              'إزالة',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _urlCtrl,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              isDense: true,
              labelText: 'أو الصق رابط صورة مباشر (https://...)',
              hintText: _isDataUri
                  ? 'تم اختيار صورة من الهاتف (مضغوطة تلقائياً)'
                  : 'https://example.com/logo.jpg',
            ),
            onChanged: (v) {
              final trimmed = v.trim();
              setState(() {
                _error = trimmed.isNotEmpty &&
                        !EntityAvatar.isValidImageSource(trimmed)
                    ? 'يجب أن يبدأ الرابط بـ https:// أو http://'
                    : '';
                _currentValue = trimmed;
              });
              if (_error.isEmpty) widget.onChanged(trimmed);
            },
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _error,
              style: TextStyle(fontSize: 11.5, color: scheme.error),
            ),
          ],
        ],
      ),
    );
  }
}
