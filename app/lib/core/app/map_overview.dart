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

  /// What ends the overview later, taken now: it calls [end] only while
  /// this notifier is still mounted, so once the whole provider scope is
  /// disposed (the app closing, or a test ending) it does nothing
  /// (S04-35 AC14). Only a disposal unmounts this notifier, since it
  /// depends on no other provider (see [mapOverviewProvider]).
  void Function() ender() {
    final ref = this.ref;
    return () {
      if (ref.mounted) end();
    };
  }
}

/// See [MapOverview].
///
/// `CurrentPropertySelector.select` takes this notifier's [MapOverview.ender]
/// before its write and ends the overview after the write and the
/// read-back (S04-16 AC9, D28). It relies on this provider depending on no
/// other provider, so that the notifier it took outlives a rebuild of the
/// selector (a restore reopening the database) and is unmounted only when
/// the whole scope is disposed. A `mapOverviewProvider` that watched
/// another provider would get a new notifier at each rebuild of that one:
/// the one taken would be unmounted and the overview would stay on, so
/// whoever makes that change changes the selector's ender too (for
/// example, to read the notifier again at the end while the selector is
/// mounted).
final mapOverviewProvider = NotifierProvider<MapOverview, bool>(
  MapOverview.new,
);
