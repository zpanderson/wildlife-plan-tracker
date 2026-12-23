import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/providers.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/map/property_crosshair.dart';
import 'property_texts.dart';

/// "Place on map" at `/properties/<id>/place-on-map` (S03-29 AC20): the
/// Map tab's map with a cross fixed at its center. "Save" stores the map's
/// center as the property's map point and returns; closing changes
/// nothing. It starts at the point placed before, if any.
class PlaceOnMapScreen extends ConsumerStatefulWidget {
  const PlaceOnMapScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  ConsumerState<PlaceOnMapScreen> createState() => _PlaceOnMapScreenState();
}

class _PlaceOnMapScreenState extends ConsumerState<PlaceOnMapScreen> {
  var _saving = false;

  Future<void> _save(GeoPoint center) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(propertyRepositoryProvider)
          .setMapPoint(widget.propertyId, center);
    } on Object catch (error) {
      // A refusal or a failed save; anything else is a bug and surfaces
      // (S05-21 AC3).
      if (!isWriteRefusal(error)) rethrow;
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(mapPointSaveFailedMessage)),
        );
      return;
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(placeOnMapTitle)),
    body: PropertyCrosshair(
      propertyId: widget.propertyId,
      hint: placeOnMapHint,
      actionLabel: saveLabel,
      startAtMapPoint: true,
      busy: _saving,
      onCancel: () => context.pop(),
      onAction: _save,
    ),
  );
}
