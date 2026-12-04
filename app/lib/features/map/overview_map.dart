import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/map_overview.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/overview.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';
import '../../core/map/map_surface.dart';
import '../../core/widgets/property_switcher_sheet.dart';
import '../../core/widgets/property_title.dart';

/// The camera move for the overview's start (S04-12 AC4, overview design
/// 4.5).
CameraMove overviewCameraMove(OverviewStart start) => switch (start) {
  OverviewFit(:final bounds, :final padding, :final maxZoom) => FitToBounds(
    bounds,
    padding: padding,
    maxZoom: maxZoom,
  ),
  OverviewCenter(:final point, :final zoom) => CenterOn(point, zoom),
};

/// The Map tab's overview of all properties (MAP-14, D28, S04-14).
///
/// A widget of its own, not a mode of the property's map, so no tool of
/// that map can run here, and leaving builds a fresh property map
/// (overview design 4.1). Its title reads "All properties" and opens
/// "Switch property"; there is no "Filters" and no legend, which belong to
/// one property. System back ends the overview and stays on the Map tab.
///
/// S04-14 builds the start that S04-15 fills: an empty scene, with the
/// camera where `overviewStart` puts it with no points (Texas).
class OverviewMap extends ConsumerStatefulWidget {
  const OverviewMap({super.key});

  @override
  ConsumerState<OverviewMap> createState() => _OverviewMapState();
}

class _OverviewMapState extends ConsumerState<OverviewMap> {
  final _controller = MapSurfaceController();

  /// The markers come in S04-15.
  final _scene = buildOverviewScene(const []);

  @override
  void initState() {
    super.initState();
    _controller.move(overviewCameraMove(overviewStart(const <GeoPoint>[])));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layers = ref.watch(baseLayersProvider);
    final Widget body;
    if (layers.hasError) {
      body = const _Centered("The map's imagery settings couldn't be read.");
    } else if (!layers.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = MapSurface(
        layer: layers.requireValue.defaultLayer,
        scene: _scene,
        controller: _controller,
      );
    }
    // System back returns to the current property's map (S04-14 AC4).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(mapOverviewProvider.notifier).end();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const PropertyTitle(
            name: allPropertiesLabel,
            offerAllProperties: true,
          ),
        ),
        body: body,
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
