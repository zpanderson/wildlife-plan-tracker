import 'package:material_ui/material_ui.dart';

import '../../core/domain/map/activity_colors.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/feature_form.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_symbol.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/map/map_scene.dart';

/// "Move" (S03-10 AC5): the bar's prompt, its action, and the dialog's
/// buttons.
abstract final class MoveTexts {
  static String prompt(String name) =>
      'Drag $name to its new place, or use your location.';
  static const useMyLocation = 'Use my location';
  static const cancel = 'Cancel';
  static const move = 'Move';
  static const saveFailed = "The point couldn't be moved.";
}

/// The point [feature] being moved: draggable, drawn selected, at [to] or
/// where it is (S03-10 AC5), with the picture [choices] give its symbol
/// (S04-6 AC5).
ScenePoint movingScenePoint(
  MapFeatureInfo feature,
  GeoPoint? to,
  SymbolChoices choices,
) {
  final symbol = featureSymbol(feature.type, feature.activity);
  return ScenePoint(
    featureId: feature.id,
    point: to ?? (feature.geometry! as PointGeometry).point,
    type: feature.type,
    symbol: symbol,
    picture: choices.pictureFor(symbol),
    color: activityColor(feature.activity),
    outlineColor: selectedPointOutlineColor,
    outlineWidth: selectedPointOutlineWidth,
    selected: true,
    draggable: true,
  );
}

/// "Move Feeder 4 here?" with "Cancel" and "Move" (S03-10 AC5): where to,
/// and for a GPS fix its accuracy line and S03-9 AC2's warning. It closes
/// with true for "Move".
class MovePointDialog extends StatelessWidget {
  const MovePointDialog({
    super.key,
    required this.name,
    required this.to,
    this.accuracyMeters,
  });

  final String name;
  final GeoPoint to;
  final double? accuracyMeters;

  @override
  Widget build(BuildContext context) {
    // Neither for an accuracy too large to show (S04-37 AC4).
    final accuracy = accuracyLabel(accuracyMeters);
    final warning = moveRoughPositionWarning(accuracyMeters);
    return AlertDialog(
      title: Text(moveFeatureTitle(name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatCoordinates(to), key: const ValueKey('move-coordinates')),
          if (accuracy != null)
            Text(accuracy, key: const ValueKey('move-accuracy')),
          if (warning != null) ...[
            const SizedBox(height: 8),
            Text(warning, key: const ValueKey('move-warning')),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(MoveTexts.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(MoveTexts.move),
        ),
      ],
    );
  }
}
