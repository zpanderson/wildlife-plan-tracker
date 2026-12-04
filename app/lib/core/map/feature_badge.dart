import 'package:material_ui/material_ui.dart';

import '../domain/activity.dart';
import '../domain/map/activity_colors.dart';
import '../domain/map/symbol_library.dart';
import 'map_symbol_icon.dart';

/// A feature's [picture] in black on a disc of its activity's color, gray
/// with no activity (section 1, O10), as the map draws a point. For the
/// feature sheet and the entry form's location picker (S03-10). The caller
/// gives the picture its property shows for the feature's symbol
/// (`SymbolChoices.pictureFor`, S04-6 AC6); the badge never chooses one.
class FeatureBadge extends StatelessWidget {
  const FeatureBadge({
    super.key,
    required this.picture,
    required this.activity,
    this.size = 40,
  });

  final SymbolPicture picture;
  final Activity? activity;

  /// The disc's diameter, in dp.
  final double size;

  @override
  Widget build(BuildContext context) => SymbolDisc(
    picture: picture,
    color: Color(activityColor(activity)),
    iconColor: const Color(pointIconColor),
    size: size,
  );
}
