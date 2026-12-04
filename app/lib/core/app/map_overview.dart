import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the Map tab shows the overview of all properties (MAP-14, D28)
/// instead of the current property's map.
///
/// It is a state of the Map tab and nothing else: kept for the app's run,
/// never stored, and never a property. It doesn't change the current
/// property (D25): Home, Entries and "Log work" go on showing it. Choosing a
/// property anywhere ends it (`CurrentPropertySelector.select`), as do
/// system back on the overview and a Map route that names a feature
/// (overview design 4.1).
class MapOverview extends Notifier<bool> {
  @override
  bool build() => false;

  /// The Map tab shows the overview ("All properties" chosen, S04-14 AC3).
  void show() => state = true;

  /// The Map tab shows the current property's map again (S04-14 AC4).
  void end() => state = false;
}

/// See [MapOverview].
final mapOverviewProvider = NotifierProvider<MapOverview, bool>(
  MapOverview.new,
);
