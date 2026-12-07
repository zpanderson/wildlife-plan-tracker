// D47 (S05-30, S05-31; `docs/design/map-overlays-small-screens.md`
// section 6): one checker that holds the Map tab's body to the rule, at
// any size, text size and message. Nothing on the body is squeezed: what
// shows is whole, and what has no room isn't shown. The grid in
// `test/features/map/map_overlays_layout_test.dart` calls it before a
// message, while it shows and after it goes.
//
// It imports only `lib/` and packages (T2), so it keeps its own small rect
// helpers rather than the layout test's.
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show RenderBox, RenderFlex;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/map/map_credit.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

/// Rounding slack, in dp, for the comparisons of edges.
const _slack = 0.01;

/// The longest of S03-9 AC3's three location messages, chosen by length
/// and not by name, so a reworded message can't leave the tests on a
/// shorter one (S05-30 AC2; D05-16). Today it is [locationDeniedMessage].
String get longestLocationMessage => [
  locationDeniedMessage,
  locationOffMessage,
  locationTimeoutMessage,
].reduce((a, b) => b.length > a.length ? b : a);

/// The property map's buttons in their order (S03-8, S05-26): the order
/// they are kept in when not all fit (D47, S05-31).
const mapBodyButtonTips = [
  'Zoom in',
  'Zoom out',
  'Go to my location',
  showPropertyLabel,
];

/// The keys of the tool bars under the map: the crosshair's and "Move"'s
/// (`CrosshairBar`), and the two that lift over a message (S04-32 AC2).
const _fixedBarKey = ValueKey('crosshair-bar');
const _liftingBarKeys = [ValueKey('drawing-bar'), ValueKey('shape-edit-bar')];

/// The checker's seven checks (the overlays design's section 6).
enum MapBodyCheck {
  /// 1. No exception, and no `RenderFlex` whose children are longer than
  /// it ([overflowingFlexes]).
  noOverflow,

  /// 2. Every map button that shows is at least 48 by 48 dp and whole on
  /// the map, and they are the first of the list, in order.
  buttonsWhole,

  /// 3. No shown button overlaps another, the status cards' visible box,
  /// "Add", the credit's text or the message, and the status cards don't
  /// cover the credit's text; with a bar showing, neither the buttons nor
  /// the status cards overlap the 48 dp square at the map's center.
  nothingCovered,

  /// 4. The "More" chip, when it shows, is at least 48 by 48 dp and wholly
  /// inside the cards' visible box.
  chipWhole,

  /// 5. With a bar: it starts at the map's bottom edge and ends above the
  /// navigation bar; "Cancel" and its main button are at least 56 dp high
  /// and wholly inside it.
  barWhole,

  /// 6. With a lifting bar and a message: both buttons end above the
  /// message whenever the body, less the message, is at least as tall as
  /// the bar.
  barAboveMessage,

  /// 7. "Add", when it shows, is whole on the map, above the message.
  addAboveMessage,
}

/// Every `RenderFlex` on screen whose children are longer than it along
/// its axis: those that overflow (S05-26 AC6; moved here by S05-30).
List<RenderFlex> overflowingFlexes(WidgetTester tester) => [
  for (final flex in tester.allRenderObjects.whereType<RenderFlex>())
    if (flexOverflow(flex) > _slack) flex,
];

/// How far [flex]'s children run past it along its axis, in dp (0 or less
/// when they fit).
double flexOverflow(RenderFlex flex) {
  double extent(RenderBox box) =>
      flex.direction == Axis.vertical ? box.size.height : box.size.width;
  var total = 0.0;
  for (
    var child = flex.firstChild;
    child != null;
    child = flex.childAfter(child)
  ) {
    total += extent(child);
  }
  return total - extent(flex);
}

/// The problems the checker finds on the Map tab's body as it is now, in
/// [moment]'s words; empty when it holds to D47. [bar] says whether a
/// tool's bar should show. Only [checks] are run.
List<String> mapBodyProblems(
  WidgetTester tester, {
  required bool bar,
  String moment = '',
  Set<MapBodyCheck> checks = const {...MapBodyCheck.values},
}) {
  final problems = <String>[];
  void bad(MapBodyCheck check, String what) =>
      problems.add('${check.index + 1}. ${check.name}: $what');

  // 1. Nothing throws or overflows. Without this check an exception is
  // left for the test to fail on, not taken and dropped (QA round 18,
  // 2026-12-07).
  if (checks.contains(MapBodyCheck.noOverflow)) {
    final error = tester.takeException();
    if (error != null) {
      bad(MapBodyCheck.noOverflow, 'threw ${'$error'.split('\n').first}');
    }
    for (final flex in overflowingFlexes(tester)) {
      bad(
        MapBodyCheck.noOverflow,
        'overflow of ${flexOverflow(flex).toStringAsFixed(1)} dp in '
        '${'${flex.debugCreator}'.split(' ← ').take(3).join(' ← ')}',
      );
    }
  }

  final map = tester.getRect(find.byType(MapSurface));
  final cross = Rect.fromCenter(
    center: map.center,
    width: MapCrosshair.size,
    height: MapCrosshair.size,
  );
  final credit = _rectOrNull(
    tester,
    find.descendant(of: find.byType(MapCredit), matching: find.byType(Text)),
  );
  final message = _rectOrNull(tester, find.byType(SnackBar));
  final add = _rectOrNull(tester, find.byType(FloatingActionButton));
  final cards = _statusCards(tester);
  final chip = _rectOrNull(
    tester,
    find.byKey(const ValueKey('map-status-more')),
  );

  // 2. The buttons that show are whole, and the first of the list.
  final shown = <String, Rect>{};
  for (final tip in mapBodyButtonTips) {
    final finder = find.byTooltip(tip);
    if (finder.evaluate().isEmpty) continue;
    shown[tip] = tester.getRect(finder);
  }
  if (checks.contains(MapBodyCheck.buttonsWhole)) {
    final first = mapBodyButtonTips.take(shown.length).toList();
    if (!listEquals(shown.keys.toList(), first)) {
      bad(MapBodyCheck.buttonsWhole, 'shown ${shown.keys}, not the first');
    }
    for (final MapEntry(key: tip, value: rect) in shown.entries) {
      if (rect.width < 48 - _slack || rect.height < 48 - _slack) {
        bad(MapBodyCheck.buttonsWhole, '"$tip" under 48 dp: $rect');
      }
      if (!_inside(rect, map)) {
        bad(MapBodyCheck.buttonsWhole, '"$tip" $rect not whole on $map');
      }
      final visible = _visibleRect(tester, find.byTooltip(tip));
      if (!_same(visible, rect)) {
        bad(MapBodyCheck.buttonsWhole, '"$tip" cut to $visible');
      }
    }
  }

  // 3. Nothing covers anything it mustn't.
  if (checks.contains(MapBodyCheck.nothingCovered)) {
    final names = shown.keys.toList();
    for (var i = 0; i < names.length; i++) {
      final rect = shown[names[i]]!;
      for (var j = i + 1; j < names.length; j++) {
        if (_overlaps(rect, shown[names[j]]!)) {
          bad(MapBodyCheck.nothingCovered, '"${names[i]}" over "${names[j]}"');
        }
      }
      for (final (what, other) in [
        ('the status cards', cards),
        ('"Add"', add),
        ("the credit's text", credit),
        ('the message', message),
        if (bar) ("the map's center square", cross),
      ]) {
        if (other != null && _overlaps(rect, other)) {
          bad(MapBodyCheck.nothingCovered, '"${names[i]}" $rect over $what');
        }
      }
    }
    if (cards != null) {
      if (credit != null && _overlaps(cards, credit)) {
        bad(MapBodyCheck.nothingCovered, 'the status cards over the credit');
      }
      if (bar && _overlaps(cards, cross)) {
        bad(
          MapBodyCheck.nothingCovered,
          "the status cards $cards over the map's center square $cross",
        );
      }
    }
  }

  // 4. The "More" chip is whole, in the cards' column.
  if (checks.contains(MapBodyCheck.chipWhole) && chip != null) {
    if (chip.width < 48 - _slack || chip.height < 48 - _slack) {
      bad(MapBodyCheck.chipWhole, 'the chip under 48 dp: $chip');
    }
    if (cards == null || !_inside(chip, cards)) {
      bad(MapBodyCheck.chipWhole, 'the chip $chip not inside $cards');
    }
  }

  // 5 and 6. The bar and its buttons.
  final fixed = find.byKey(_fixedBarKey);
  final lifting = [
    for (final key in _liftingBarKeys)
      if (find.byKey(key).evaluate().isNotEmpty) find.byKey(key),
  ];
  final barFinder = fixed.evaluate().isNotEmpty
      ? fixed
      : lifting.isEmpty
      ? null
      : lifting.first;
  if (checks.contains(MapBodyCheck.barWhole) && bar != (barFinder != null)) {
    bad(MapBodyCheck.barWhole, bar ? 'no bar' : 'a bar shows');
  }
  if (barFinder != null) {
    final barRect = tester.getRect(barFinder);
    final buttons = barButtons(tester, barFinder);
    if (checks.contains(MapBodyCheck.barWhole)) {
      // It starts at the map's bottom edge: neither over the map nor below
      // a gap (QA round 18, 2026-12-07: this checked only "not over").
      if ((barRect.top - map.bottom).abs() > _slack) {
        bad(
          MapBodyCheck.barWhole,
          "the bar $barRect doesn't start at the map's bottom edge $map",
        );
      }
      final nav = _rectOrNull(tester, find.byType(NavigationBar));
      if (nav != null && barRect.bottom > nav.top + _slack) {
        bad(MapBodyCheck.barWhole, 'the bar $barRect over the navigation bar');
      }
      if (buttons.length != 2) {
        bad(MapBodyCheck.barWhole, '${buttons.length} buttons in its row');
      }
      for (final (label, rect) in buttons) {
        if (rect.height < crosshairButtonHeight - _slack) {
          bad(MapBodyCheck.barWhole, '"$label" under 56 dp: $rect');
        }
        if (!_inside(rect, barRect)) {
          bad(MapBodyCheck.barWhole, '"$label" $rect outside the bar $barRect');
        }
      }
    }
    if (checks.contains(MapBodyCheck.barAboveMessage) &&
        lifting.isNotEmpty &&
        message != null &&
        message.top - map.top >= barRect.height - _slack) {
      for (final (label, rect) in buttons) {
        if (rect.bottom > message.top + _slack) {
          bad(
            MapBodyCheck.barAboveMessage,
            '"$label" $rect under the message $message',
          );
        }
      }
    }
  }

  // 7. "Add" is whole above the message.
  if (checks.contains(MapBodyCheck.addAboveMessage) && add != null) {
    if (!_inside(add, map)) {
      bad(MapBodyCheck.addAboveMessage, '"Add" $add not whole on $map');
    }
    if (message != null && add.bottom > message.top + _slack) {
      bad(MapBodyCheck.addAboveMessage, '"Add" $add under the message');
    }
  }

  return [
    for (final problem in problems)
      moment.isEmpty ? problem : '$moment: $problem',
  ];
}

/// Fails unless the Map tab's body holds to D47 ([mapBodyProblems]).
void expectMapBodyWhole(
  WidgetTester tester, {
  required bool bar,
  String moment = '',
  Set<MapBodyCheck> checks = const {...MapBodyCheck.values},
}) {
  final problems = mapBodyProblems(
    tester,
    bar: bar,
    moment: moment,
    checks: checks,
  );
  expect(problems, isEmpty, reason: problems.join('\n'));
}

/// The two buttons in the last row of the tool bar [bar], "Cancel" and
/// its main one, with their labels: the bar's buttons outside its
/// scrolling text.
List<(String, Rect)> barButtons(WidgetTester tester, Finder bar) {
  final scrolling = find.descendant(of: bar, matching: find.byType(Scrollable));
  final inScroll = {
    for (final element
        in find
            .descendant(
              of: scrolling,
              matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
            )
            .evaluate())
      element,
  };
  return [
    for (final element
        in find
            .descendant(
              of: bar,
              matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
            )
            .evaluate())
      if (!inScroll.contains(element))
        (
          _label(element.widget as ButtonStyleButton),
          tester.getRect(find.byElementPredicate((e) => e == element)),
        ),
  ];
}

String _label(ButtonStyleButton button) => switch (button.child) {
  Text(:final data?) => data,
  final other => '$other',
};

/// The status cards' visible box: the scroll view of the column that holds
/// the offline banner (the grid runs offline), or null with none.
Rect? _statusCards(WidgetTester tester) {
  final banner = find.text(offlineBannerText);
  if (banner.evaluate().isEmpty) return null;
  return tester.getRect(
    find.ancestor(of: banner, matching: find.byType(Scrollable)).first,
  );
}

Rect? _rectOrNull(WidgetTester tester, Finder finder) =>
    finder.evaluate().isEmpty ? null : tester.getRect(finder.first);

/// The part of [finder]'s widget that is on screen: its rect, clipped by
/// the scroll views it sits in.
Rect _visibleRect(WidgetTester tester, Finder finder) {
  var rect = tester.getRect(finder);
  for (final scrollable
      in find
          .ancestor(of: finder, matching: find.byType(Scrollable))
          .evaluate()) {
    rect = rect.intersect(
      tester.getRect(find.byElementPredicate((e) => e == scrollable)),
    );
  }
  return rect;
}

bool _overlaps(Rect a, Rect b) =>
    a.width > _slack &&
    a.height > _slack &&
    b.width > _slack &&
    b.height > _slack &&
    a.left < b.right - _slack &&
    b.left < a.right - _slack &&
    a.top < b.bottom - _slack &&
    b.top < a.bottom - _slack;

bool _inside(Rect inner, Rect outer) =>
    inner.left >= outer.left - _slack &&
    inner.top >= outer.top - _slack &&
    inner.right <= outer.right + _slack &&
    inner.bottom <= outer.bottom + _slack;

bool _same(Rect a, Rect b) =>
    (a.left - b.left).abs() <= _slack &&
    (a.top - b.top).abs() <= _slack &&
    (a.right - b.right).abs() <= _slack &&
    (a.bottom - b.bottom).abs() <= _slack;
