import 'package:material_ui/material_ui.dart';

import '../../core/domain/activity.dart';
import '../../core/domain/map/activity_colors.dart';
import '../../core/domain/map/feature_details.dart' show noActivityLabel;
import '../../core/domain/map/map_legend.dart';
import '../../core/map/feature_icons.dart';
import '../../core/map/property_marker.dart';

/// The legend's texts (S03-13 AC6).
abstract final class LegendTexts {
  /// The AppBar action's tooltip.
  static const action = 'Legend';
  static const title = 'Legend';
  static const boundary = 'Property boundary';

  /// The property marker's row (S04-4 AC4).
  static const propertyLocation = propertyLocationLabel;
  static const empty = 'Nothing to show. Change your filters to see features.';
  static const close = 'Close legend';
}

/// A disc of [activity]'s colour, grey for none (O10), from `activityColor`
/// only (S03-13 AC7), for the filter chips and the legend.
class ActivitySwatch extends StatelessWidget {
  const ActivitySwatch({super.key, required this.activity, this.size = 16});

  /// The activity, or null for "No activity".
  final Activity? activity;
  final double size;

  /// The colour drawn: always `activityColor(activity)`.
  Color get color => Color(activityColor(activity));

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(pointIconColor)),
    ),
  );
}

/// The boundary as the map draws it: a white dashed line, here on a dark
/// band so it shows on a light card too.
class BoundarySwatch extends StatelessWidget {
  const BoundarySwatch({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 32,
    height: 16,
    child: CustomPaint(painter: _DashedLinePainter()),
  );
}

class _DashedLinePainter extends CustomPainter {
  /// The band under the line: dark, as imagery mostly is.
  static const _band = Color(0xFF424242);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      Paint()..color = _band,
    );
    final paint = Paint()
      ..color = const Color(boundaryColor)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.butt;
    final y = size.height / 2;
    const dash = 6.0;
    const gap = 4.0;
    for (var x = 3.0; x < size.width - 3; x += dash + gap) {
      final end = (x + dash).clamp(0.0, size.width - 3);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) => false;
}

/// The legend over the map (S03-13 AC6): each activity on show with its
/// colour, "No activity" in grey, each point type on show with its icon,
/// the property boundary with a dashed line, and "Property location" with
/// the marker while it shows (S04-4 AC4); or a note when nothing is on
/// show. "Close legend" is its last row, so when larger text makes the
/// card scroll from its bottom, the button stays in view.
class MapLegendCard extends StatelessWidget {
  const MapLegendCard({super.key, required this.legend, required this.onClose});

  final MapLegend legend;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme.bodyMedium?.copyWith(color: colors.onSurface);
    Widget row(Widget swatch, String label, {Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 32, child: Center(child: swatch)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: text)),
        ],
      ),
    );
    return Card(
      key: const ValueKey('map-legend'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                LegendTexts.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 4),
            if (legend.isEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(LegendTexts.empty, style: text),
              ),
            for (final activity in legend.activities)
              row(
                ActivitySwatch(activity: activity),
                activity.label,
                key: ValueKey('legend-activity-${activity.name}'),
              ),
            if (legend.noActivity)
              row(
                const ActivitySwatch(activity: null),
                noActivityLabel,
                key: const ValueKey('legend-no-activity'),
              ),
            for (final type in legend.pointTypes)
              row(
                Icon(featureIcon(type), color: colors.onSurface),
                type.label,
                key: ValueKey('legend-type-${type.name}'),
              ),
            if (legend.boundary)
              row(
                const BoundarySwatch(),
                LegendTexts.boundary,
                key: const ValueKey('legend-boundary'),
              ),
            if (legend.propertyLocation)
              row(
                const PropertyMarker(size: 28),
                LegendTexts.propertyLocation,
                key: const ValueKey('legend-property-location'),
              ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: onClose,
                child: const Text(LegendTexts.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
