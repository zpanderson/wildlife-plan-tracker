import 'package:material_ui/material_ui.dart';

/// A crosshair at the centre of the space it is given: put it over the map,
/// outside the surface, so it marks the camera's centre (S03-9 AC4; S03-11's
/// "Add point"). It takes no touches, so the map pans under it.
///
/// It lives in `core/map/` so a map in another feature can use it (D10):
/// S03-29's "Place on map" puts the same cross over its map.
class MapCrosshair extends StatelessWidget {
  const MapCrosshair({super.key});

  /// The crosshair's size, in dp.
  static const size = 48.0;

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: Center(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _CrosshairPainter()),
      ),
    ),
  );
}

/// White lines on a black outline, so the crosshair shows on light and dark
/// imagery, with a gap at the centre so the spot itself stays visible.
class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final half = size.shortestSide / 2;
    const gap = 6.0;
    final segments = [
      (centre.translate(-half, 0), centre.translate(-gap, 0)),
      (centre.translate(gap, 0), centre.translate(half, 0)),
      (centre.translate(0, -half), centre.translate(0, -gap)),
      (centre.translate(0, gap), centre.translate(0, half)),
    ];
    final outline = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final line = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final paint in [outline, line]) {
      for (final (from, to) in segments) {
        canvas.drawLine(from, to, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CrosshairPainter oldDelegate) => false;
}
