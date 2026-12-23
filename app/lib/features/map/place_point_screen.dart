import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geojson.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/new_feature_saved.dart';
import '../../core/map/property_crosshair.dart';
import '../../core/widgets/asked.dart';
import 'crosshair.dart' show CrosshairTexts;
import 'feature_form_screen.dart' show FeatureFormTexts;

/// A new point of [type] called [name], placed by hand (S12-3): the
/// property's map with a cross at its center, for "Log work" when the phone
/// has no position on the property. "Place point" opens the feature form at
/// the cross; once that saves, this closes with what it gave. Leaving the
/// form comes back here, to move the cross.
class PlacePointScreen extends ConsumerStatefulWidget {
  const PlacePointScreen({
    super.key,
    required this.propertyId,
    required this.type,
    required this.name,
  });

  final String propertyId;
  final MapFeatureType type;
  final String name;

  @override
  ConsumerState<PlacePointScreen> createState() => _PlacePointScreenState();
}

class _PlacePointScreenState extends ConsumerState<PlacePointScreen>
    with SheetAsking<PlacePointScreen> {
  var _formOpen = false;

  Future<void> _place(GeoPoint point) async {
    if (_formOpen) return;
    setState(() => _formOpen = true);
    final asked = ask();
    final Object? saved;
    try {
      saved = await context.push<Object?>(
        AppRoutes.newMapFeature(
          widget.propertyId,
          geometry: toGeoJson(PointGeometry(point)),
          type: widget.type.name,
          name: widget.name,
        ),
      );
    } finally {
      if (mounted) setState(() => _formOpen = false);
    }
    if (!asked.still) return;
    if (saved is NewFeatureSaved && mounted) context.pop(saved);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(FeatureFormTexts.newTitle(GeometryKind.point))),
    body: PropertyCrosshair(
      propertyId: widget.propertyId,
      hint: CrosshairTexts.prompt,
      actionLabel: CrosshairTexts.placePoint,
      busy: _formOpen,
      onCancel: () => context.pop(),
      onAction: _place,
    ),
  );
}
