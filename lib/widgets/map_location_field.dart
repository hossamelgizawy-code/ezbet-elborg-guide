import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../services/launcher_helper.dart';

/// Owner-editor widget to attach an exact Google Maps link or GPS coordinates
/// directly to a service/place without requiring paid Maps SDK keys.
class MapLocationField extends StatefulWidget {
  const MapLocationField({
    super.key,
    required this.initialMapUrl,
    required this.onChanged,
  });

  final String initialMapUrl;
  final ValueChanged<String> onChanged;

  @override
  State<MapLocationField> createState() => _MapLocationFieldState();
}

class _MapLocationFieldState extends State<MapLocationField> {
  late final TextEditingController _ctrl;
  bool _locating = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialMapUrl.trim());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _captureCurrentGps() async {
    setState(() {
      _locating = true;
      _error = '';
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _error = 'يرجى تشغيل خدمة الموقع (GPS) على الهاتف أولاً.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _error = 'تم رفض إذن الموقع. فعّله من إعدادات الهاتف أو الصق رابط خرائط Google.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final coords =
          '${pos.latitude.toStringAsFixed(6)},${pos.longitude.toStringAsFixed(6)}';
      _ctrl.text = coords;
      widget.onChanged(coords);
      if (!mounted) return;
      setState(() => _locating = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تم تحديد الموقع الجغرافي الحالي بنجاح'),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _error = 'تعذّر قراءة GPS الآن. جرّب فتح خرائط Google ولصق الرابط.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasValidPin =
        _ctrl.text.trim().isNotEmpty &&
        LauncherHelper.isValidMapInput(_ctrl.text);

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
              Icon(Icons.pin_drop_rounded, color: scheme.primary, size: 19),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'الموقع الجغرافي على خرائط Google (اختياري)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              if (_ctrl.text.trim().isNotEmpty)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'مسح الموقع',
                  onPressed: () {
                    _ctrl.clear();
                    setState(() => _error = '');
                    widget.onChanged('');
                  },
                  icon: Icon(Icons.close_rounded, size: 18, color: scheme.error),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            textDirection: TextDirection.ltr,
            maxLength: 1000,
            decoration: const InputDecoration(
              isDense: true,
              counterText: '',
              labelText: 'رابط خرائط Google أو إحداثيات (lat,lng)',
              hintText: 'https://maps.app.goo.gl/... أو 31.5091,31.8382',
            ),
            onChanged: (v) {
              final trimmed = v.trim();
              setState(() {
                _error = trimmed.isNotEmpty &&
                        !LauncherHelper.isValidMapInput(trimmed)
                    ? 'أدخل رابط يبدأ بـ https:// أو إحداثيات مثل 31.5091,31.8382'
                    : '';
              });
              if (_error.isEmpty) widget.onChanged(trimmed);
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: _locating ? null : _captureCurrentGps,
                icon: _locating
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded, size: 16),
                label: const Text(
                  'موقعي الحالي (GPS)',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: () => LauncherHelper.openGoogleMapsPicker(context),
                icon: const Icon(Icons.map_outlined, size: 16),
                label: const Text(
                  'افتح خرائط Google',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              if (hasValidPin)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => LauncherHelper.openMaps(
                    context,
                    '',
                    '',
                    mapUrl: _ctrl.text.trim(),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text(
                    'معاينة الدبوس',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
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
