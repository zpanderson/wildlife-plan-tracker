import 'package:material_ui/material_ui.dart';

import '../domain/map/map_shown.dart';

// D44 (S05-18): an answer that arrives after a wait is used only while what
// it was asked for is still current. A State that waits takes one token
// before its first wait, and after every wait goes on only while the token
// is still current, always spelled with the token's one getter:
//
//     final asked = ask();
//     final result = await somethingSlow();
//     if (!asked.still) return;
//
// A source scan (`test/support/late_answer_scan.dart`) fails a wait in the
// Map tab's screens and sheets that isn't followed by that check, or marked
// with its reason (`// No check: …`).

/// One run of a map tool (D44, S05-18 AC1): it begins when the tool starts
/// and ends when the tool ends. What the tool holds may change many times
/// in one run (a point added to a drawing, a handle or a marker dragged),
/// and the run goes on; a token taken for it stays current until [end].
final class ToolRun {
  var _going = true;

  /// Whether the tool is still running.
  bool get going => _going;

  /// The tool has ended: every token taken for this run is stale from now.
  void end() => _going = false;
}

/// A token for what a wait's answer is for (D44). It is still current
/// ([still]) only while the State that took it is mounted and:
/// - for a map ([MapAsking.ask]): the same property is current and the
///   same view shows ([MapShown]); with a tool's run, while that run goes
///   on ([ToolRun]); taken `onScreen`, while the map is what the user sees
///   (S04-30);
/// - for a sheet ([SheetAsking.ask]): while its route is current, so a
///   sheet the Map tab has already popped never pops again (D04-17).
final class Asked {
  Asked._map(
    MapAsking<StatefulWidget> map, {
    required this.propertyId,
    required this.view,
    this.run,
    this.onScreen = false,
  }) : _state = map,
       _map = map,
       _route = null;

  Asked._sheet(State<StatefulWidget> state, ModalRoute<Object?>? route)
    : _state = state,
      _map = null,
      _route = route,
      propertyId = null,
      view = null,
      run = null,
      onScreen = false;

  final State<StatefulWidget> _state;
  final MapAsking<StatefulWidget>? _map;
  final ModalRoute<Object?>? _route;

  /// The property the map showed when the token was taken: the one a write
  /// after the wait names (D04-13). Null for a sheet's token, and for the
  /// overview of every property.
  final String? propertyId;

  /// The view the map showed when the token was taken; null for a sheet's.
  final MapShown? view;

  /// The tool's run the token was taken for, if any.
  final ToolRun? run;

  /// Whether the token also needs the map to be what the user sees.
  final bool onScreen;

  /// Whether what the answer was asked for is still current: the one
  /// check after every wait.
  bool get still {
    if (!_state.mounted) return false;
    if (run case final run? when !run.going) return false;
    final map = _map;
    if (map == null) return _route?.isCurrent ?? false;
    return map.shownPropertyId == propertyId &&
        map.shownView == view &&
        (!onScreen || map.isOnScreen);
  }

  /// The same token without its tool's run, for what follows once the run
  /// has ended: the boundary's acreage offered after its save ended the
  /// drawing or the edit (S03-12 AC3, AC6). The property and the view are
  /// still those from before the first wait.
  Asked withoutRun() => switch (_map) {
    final map? => Asked._map(
      map,
      propertyId: propertyId,
      view: view,
      onScreen: onScreen,
    ),
    null => this,
  };
}

/// A map's State that waits (D44): the Map tab's property map and the
/// overview of every property. It says what it shows now; [ask] takes a
/// token for it.
mixin MapAsking<T extends StatefulWidget> on State<T> {
  /// The property this map shows now; null for the overview of every
  /// property.
  String? get shownPropertyId;

  /// The view this map shows now (S05-18 AC6): today's, until S05-3 and
  /// S05-12 add a year and a date.
  MapShown get shownView => MapShown.today;

  /// Whether this map is what the user sees now, for a token taken with
  /// `onScreen` (S04-30).
  bool get isOnScreen => mounted;

  /// A token for what this map shows now; with [run], for that run of a
  /// tool; with [onScreen], current only while the map is what the user
  /// sees (S04-30: a position found while it isn't is dropped, as if the
  /// user had canceled). Take it before the first wait.
  Asked ask({ToolRun? run, bool onScreen = false}) => Asked._map(
    this,
    propertyId: shownPropertyId,
    view: shownView,
    run: run,
    onScreen: onScreen,
  );
}

/// A sheet's State that waits (D44): its token is its route, current only
/// while the route is (D04-17).
mixin SheetAsking<T extends StatefulWidget> on State<T> {
  /// A token for this sheet's route. Take it before the first wait.
  Asked ask() => Asked._sheet(this, ModalRoute.of(context));
}
