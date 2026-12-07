// S05-18 AC1, AC6 (D44): the token an answer after a wait is checked
// against, for a map (its property, its view, a tool's run, and S04-30's
// "the map is what the user sees") and for a sheet (its route).
// QA S05-2 (round 4): the token with S05-2's year and date.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/widgets/asked.dart';

/// A view other than today's, as S05-3's year will be.
final class _Year extends MapShown {
  const _Year(this.year);

  final int year;

  @override
  bool operator ==(Object other) => other is _Year && other.year == year;

  @override
  int get hashCode => year;
}

/// A map showing [propertyId] and [view].
class _Map extends StatefulWidget {
  const _Map({
    super.key,
    required this.propertyId,
    this.view = MapShown.today,
    this.onScreen = true,
  });

  final String? propertyId;
  final MapShown view;
  final bool onScreen;

  @override
  State<_Map> createState() => _MapState();
}

class _MapState extends State<_Map> with MapAsking<_Map> {
  @override
  String? get shownPropertyId => widget.propertyId;

  @override
  MapShown get shownView => widget.view;

  @override
  bool get isOnScreen => mounted && widget.onScreen;

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// A sheet's content.
class _Sheet extends StatefulWidget {
  const _Sheet();

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with SheetAsking<_Sheet> {
  @override
  Widget build(BuildContext context) => const SizedBox(height: 200);
}

final _key = GlobalKey<_MapState>();

Future<_MapState> _pumpMap(
  WidgetTester tester, {
  String? propertyId = 'hilltop',
  MapShown view = MapShown.today,
  bool onScreen = true,
}) async {
  await tester.pumpWidget(
    _Map(key: _key, propertyId: propertyId, view: view, onScreen: onScreen),
  );
  return _key.currentState!;
}

void main() {
  group('S05-18 AC1: a map\'s token', () {
    testWidgets('S05-18 AC1: still current while the State is mounted, the '
        'same property is current and the same view shows', (tester) async {
      final map = await _pumpMap(tester);
      final asked = map.ask();
      expect(asked.propertyId, 'hilltop');
      expect(asked.still, isTrue);
      await _pumpMap(tester);
      expect(asked.still, isTrue, reason: 'rebuilt, the same property');
    });

    testWidgets(
      'S05-18 AC1: stale while another property is current; the token '
      'names a property, so it is current again with that one',
      (tester) async {
        final map = await _pumpMap(tester);
        final asked = map.ask();
        await _pumpMap(tester, propertyId: 'creek');
        expect(identical(_key.currentState, map), isTrue, reason: 'one State');
        expect(asked.still, isFalse);
        expect(map.ask().still, isTrue, reason: "a new token is Creek's");
        await _pumpMap(tester);
        expect(
          asked.still,
          isTrue,
          reason: 'the token names the property, not a change of it',
        );
      },
    );

    testWidgets('S05-18 AC1: stale once the State is unmounted', (
      tester,
    ) async {
      final map = await _pumpMap(tester);
      final asked = map.ask();
      await tester.pumpWidget(const SizedBox());
      expect(asked.still, isFalse);
    });

    testWidgets('S05-18 AC1: a tool\'s token is current only while that run '
        'of the tool goes on', (tester) async {
      final map = await _pumpMap(tester);
      final run = ToolRun();
      final asked = map.ask(run: run);
      expect(asked.run, same(run));
      expect(asked.still, isTrue);
      run.end();
      expect(run.going, isFalse);
      expect(asked.still, isFalse);
      // A new run of the same tool doesn't make the old token current.
      final next = ToolRun();
      expect(map.ask(run: next).still, isTrue);
      expect(asked.still, isFalse);
    });

    testWidgets('S05-18 AC1: without its run, the token keeps the property '
        'and the view it was taken for', (tester) async {
      final map = await _pumpMap(tester);
      final run = ToolRun();
      final asked = map.ask(run: run);
      run.end();
      final after = asked.withoutRun();
      expect(after.run, isNull);
      expect(after.propertyId, 'hilltop');
      expect(after.still, isTrue);
      await _pumpMap(tester, propertyId: 'creek');
      expect(after.still, isFalse);
    });

    testWidgets('S05-18 AC1: taken onScreen, current only while the map is '
        'what the user sees (S04-30)', (tester) async {
      final map = await _pumpMap(tester);
      final shown = map.ask(onScreen: true);
      final any = map.ask();
      await _pumpMap(tester, onScreen: false);
      expect(shown.still, isFalse);
      expect(any.still, isTrue);
      await _pumpMap(tester);
      expect(shown.still, isTrue);
    });

    testWidgets("S05-18 AC1: the overview's token names no property, and is "
        'current while it is mounted', (tester) async {
      final map = await _pumpMap(tester, propertyId: null);
      final asked = map.ask();
      expect(asked.propertyId, isNull);
      expect(asked.still, isTrue);
      await _pumpMap(tester, propertyId: 'hilltop');
      expect(asked.still, isFalse);
    });
  });

  group('S05-18 AC6: the view is part of the token', () {
    test('S05-18 AC6: today is the one view, equal to itself', () {
      expect(MapShown.today, MapShown.today);
      expect(MapShown.today, isA<TodaysMap>());
      expect(MapShown.today.hashCode, MapShown.today.hashCode);
    });

    testWidgets('S05-18 AC6: a map shows today unless it says otherwise, and '
        'its token names that view', (tester) async {
      await tester.pumpWidget(const _PlainMap());
      final state = tester.state<_PlainMapState>(find.byType(_PlainMap));
      expect(state.shownView, MapShown.today);
      expect(state.ask().view, MapShown.today);
    });

    testWidgets('S05-18 AC6: a token is stale once another view shows on the '
        'same property, and current again with the view it named', (
      tester,
    ) async {
      final map = await _pumpMap(tester);
      final asked = map.ask();
      await _pumpMap(tester, view: const _Year(2023));
      expect(asked.still, isFalse);
      final year = map.ask();
      expect(year.view, const _Year(2023));
      await _pumpMap(tester, view: const _Year(2023));
      expect(year.still, isTrue, reason: 'an equal view');
      await _pumpMap(tester, view: const _Year(2022));
      expect(year.still, isFalse);
      await _pumpMap(tester);
      expect(asked.still, isTrue);
    });
  });

  group('QA S05-2 (round 4): the token with a year and a date', () {
    testWidgets('QA S05-2 AC5 (S05-18 AC6): a token taken on the 2023 map '
        'stays current while an equal year shows, and goes stale on 2024 or '
        'on Jan 1, 2023 as a date', (tester) async {
      final map = await _pumpMap(tester, view: const MapShown.year(2023));
      final asked = map.ask();
      expect(asked.view, MapShown.year(2023));
      final year = 2023;
      await _pumpMap(tester, view: MapShown.year(year));
      expect(asked.still, isTrue);
      await _pumpMap(tester, view: MapShown.on(DateTime.utc(2023)));
      expect(asked.still, isFalse);
      await _pumpMap(tester, view: const MapShown.year(2024));
      expect(asked.still, isFalse);
      await _pumpMap(tester, view: const MapShown.year(2023));
      expect(asked.still, isTrue);
    });

    testWidgets('QA S05-2 AC5 (S05-18 AC6): a token taken on a date stays '
        'current for the same calendar date given at another time of day, '
        'and goes stale on the next day or on today\'s map', (tester) async {
      final map = await _pumpMap(
        tester,
        view: MapShown.on(DateTime.utc(2023, 2, 3, 8)),
      );
      final asked = map.ask();
      await _pumpMap(tester, view: MapShown.on(DateTime(2023, 2, 3, 22)));
      expect(asked.still, isTrue);
      await _pumpMap(tester, view: MapShown.on(DateTime.utc(2023, 2, 4)));
      expect(asked.still, isFalse);
      await _pumpMap(tester);
      expect(asked.still, isFalse);
    });
  });

  group("S05-18 AC1: a sheet's token", () {
    Future<NavigatorState> pumpSheet(WidgetTester tester) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(navigatorKey: navigator, home: const Scaffold()),
      );
      unawaited(
        showModalBottomSheet<void>(
          context: navigator.currentContext!,
          builder: (_) => const _Sheet(),
        ),
      );
      await tester.pumpAndSettle();
      return navigator.currentState!;
    }

    testWidgets('S05-18 AC1: current while its route is current; stale while '
        'a route is over it, and once it is popped, even while it is still '
        'mounted for its exit animation', (tester) async {
      final navigator = await pumpSheet(tester);
      final sheet = tester.state<_SheetState>(find.byType(_Sheet));
      final asked = sheet.ask();
      expect(asked.still, isTrue);

      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pumpAndSettle();
      expect(asked.still, isFalse, reason: 'a route over it');
      navigator.pop();
      await tester.pumpAndSettle();
      expect(asked.still, isTrue);

      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(sheet.mounted, isTrue, reason: 'closing');
      expect(asked.still, isFalse);
      await tester.pumpAndSettle();
      expect(sheet.mounted, isFalse);
      expect(asked.still, isFalse);
    });

    testWidgets('S05-18 AC1: a token taken with no route is never current', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(textDirection: TextDirection.ltr, child: _Sheet()),
      );
      final sheet = tester.state<_SheetState>(find.byType(_Sheet));
      expect(sheet.ask().still, isFalse);
    });
  });
}

/// A map that says only its property.
class _PlainMap extends StatefulWidget {
  const _PlainMap();

  @override
  State<_PlainMap> createState() => _PlainMapState();
}

class _PlainMapState extends State<_PlainMap> with MapAsking<_PlainMap> {
  @override
  String get shownPropertyId => 'hilltop';

  @override
  Widget build(BuildContext context) => const SizedBox();
}
