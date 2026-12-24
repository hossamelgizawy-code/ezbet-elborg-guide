import 'package:material_ui/material_ui.dart';

/// Clean vector silhouette of the app's signature lighthouse and double sea waves.
///
/// Scales sharply at every DPI and adapts smoothly to both light and dark themes
/// with zero bundled raster asset overhead.
class LighthouseWatermark extends StatelessWidget {
  const LighthouseWatermark({
    super.key,
    required this.size,
    required this.color,
    this.opacity = 1.0,
    this.showLightBeams = false,
  });

  final double size;
  final Color color;
  final double opacity;
  final bool showLightBeams;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: CustomPaint(
          size: Size.square(size),
          painter: _LighthousePainter(
            color: color,
            showLightBeams: showLightBeams,
          ),
        ),
      ),
    );
  }
}

class _LighthousePainter extends CustomPainter {
  const _LighthousePainter({
    required this.color,
    required this.showLightBeams,
  });

  final Color color;
  final bool showLightBeams;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // Optional soft radiating lighthouse beams behind the lantern room
    if (showLightBeams) {
      final beamPaint = Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      final leftBeam = Path()
        ..moveTo(s * 0.45, s * 0.25)
        ..lineTo(s * 0.04, s * 0.14)
        ..lineTo(s * 0.04, s * 0.31)
        ..close();
      final rightBeam = Path()
        ..moveTo(s * 0.55, s * 0.25)
        ..lineTo(s * 0.96, s * 0.14)
        ..lineTo(s * 0.96, s * 0.31)
        ..close();
      canvas.drawPath(leftBeam, beamPaint);
      canvas.drawPath(rightBeam, beamPaint);
    }

    // Finial knob
    canvas.drawCircle(Offset(s * 0.50, s * 0.105), s * 0.025, fill);

    // Dome roof
    final dome = Path()
      ..moveTo(s * 0.38, s * 0.215)
      ..quadraticBezierTo(s * 0.50, s * 0.06, s * 0.62, s * 0.215)
      ..close();
    canvas.drawPath(dome, fill);

    // Dome eave rim
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(s * 0.355, s * 0.205, s * 0.645, s * 0.228),
        Radius.circular(s * 0.015),
      ),
      fill,
    );

    // Lantern room side pillars (leaving crisp hollow window center)
    stroke.strokeWidth = s * 0.022;
    canvas.drawLine(
      Offset(s * 0.395, s * 0.225),
      Offset(s * 0.395, s * 0.31),
      stroke,
    );
    canvas.drawLine(
      Offset(s * 0.605, s * 0.225),
      Offset(s * 0.605, s * 0.31),
      stroke,
    );
    stroke.strokeWidth = s * 0.014;
    canvas.drawLine(
      Offset(s * 0.455, s * 0.225),
      Offset(s * 0.455, s * 0.31),
      stroke,
    );
    canvas.drawLine(
      Offset(s * 0.545, s * 0.225),
      Offset(s * 0.545, s * 0.31),
      stroke,
    );

    // Gallery deck + railing
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(s * 0.315, s * 0.305, s * 0.685, s * 0.335),
        Radius.circular(s * 0.015),
      ),
      fill,
    );
    stroke.strokeWidth = s * 0.018;
    canvas.drawLine(
      Offset(s * 0.33, s * 0.305),
      Offset(s * 0.33, s * 0.275),
      stroke,
    );
    canvas.drawLine(
      Offset(s * 0.67, s * 0.305),
      Offset(s * 0.67, s * 0.275),
      stroke,
    );
    canvas.drawLine(
      Offset(s * 0.33, s * 0.278),
      Offset(s * 0.67, s * 0.278),
      stroke,
    );

    // Tapered tower silhouette with arched window & doorway punched out (evenOdd)
    final tower = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(s * 0.375, s * 0.335)
      ..lineTo(s * 0.625, s * 0.335)
      ..lineTo(s * 0.69, s * 0.725)
      ..lineTo(s * 0.31, s * 0.725)
      ..close();

    // Small arched upper window
    final windowRect = RRect.fromRectAndCorners(
      Rect.fromLTRB(s * 0.468, s * 0.425, s * 0.532, s * 0.505),
      topLeft: Radius.circular(s * 0.032),
      topRight: Radius.circular(s * 0.032),
    );
    tower.addRRect(windowRect);

    // Arched doorway at base
    final doorRect = RRect.fromRectAndCorners(
      Rect.fromLTRB(s * 0.455, s * 0.605, s * 0.545, s * 0.725),
      topLeft: Radius.circular(s * 0.045),
      topRight: Radius.circular(s * 0.045),
    );
    tower.addRRect(doorRect);

    canvas.drawPath(tower, fill);

    // Upper flowing sea wave arc
    final wave1 = Path()
      ..moveTo(s * 0.08, s * 0.79)
      ..quadraticBezierTo(s * 0.30, s * 0.64, s * 0.51, s * 0.75)
      ..quadraticBezierTo(s * 0.72, s * 0.85, s * 0.92, s * 0.73)
      ..quadraticBezierTo(s * 0.73, s * 0.91, s * 0.49, s * 0.80)
      ..quadraticBezierTo(s * 0.30, s * 0.70, s * 0.08, s * 0.79)
      ..close();
    canvas.drawPath(wave1, fill);

    // Lower gentler wave arc
    final wave2 = Path()
      ..moveTo(s * 0.16, s * 0.85)
      ..quadraticBezierTo(s * 0.33, s * 0.76, s * 0.50, s * 0.84)
      ..quadraticBezierTo(s * 0.63, s * 0.90, s * 0.74, s * 0.87)
      ..quadraticBezierTo(s * 0.61, s * 0.94, s * 0.47, s * 0.88)
      ..quadraticBezierTo(s * 0.32, s * 0.80, s * 0.16, s * 0.85)
      ..close();
    canvas.drawPath(wave2, fill);
  }

  @override
  bool shouldRepaint(covariant _LighthousePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.showLightBeams != showLightBeams;
}
