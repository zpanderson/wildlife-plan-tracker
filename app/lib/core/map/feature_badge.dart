import 'package:material_ui/material_ui.dart';

import '../domain/activity.dart';
import '../domain/map/activity_colors.dart';
import '../domain/map/map_feature.dart';
import 'feature_icons.dart';

/// A feature's type icon in black on a disc of its activity's colour, grey
/// with no activity (section 1, O10), as the map draws a point. For the
/// feature sheet and the entry form's location picker (S03-10).
class FeatureBadge extends StatelessWidget {
  const FeatureBadge({
    super.key,
    required this.type,
    required this.activity,
    this.size = 40,
  });

  final MapFeatureType type;
  final Activity? activity;

  /// The disc's diameter, in dp.
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Color(activityColor(activity)),
      shape: BoxShape.circle,
      border: Border.all(color: const Color(pointIconColor)),
    ),
    child: Icon(
      featureIcon(type),
      size: size * 0.55,
      color: const Color(pointIconColor),
    ),
  );
}
