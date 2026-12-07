// S05-15: the map's status cards show they scroll. While the cards'
// column is cut, a "More" chip sits on its bottom edge (AC1); a tap scrolls
// on by what shows less 48 dp, or to the end, and a screen reader reads
// "More messages" (AC2); it is drawn once, by MapOverlays, for both maps,
// and leaves the cards' taps, the clear center and the measured bottom
// edge as they were (AC3). MapOverlays pumped on its own, and the property
// map and the overview with the fake surface.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/map_overlays.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';

import '../../support/feature_helpers.dart';
import '../../support/year_map_helpers.dart';

Finder get more => find.byKey(const ValueKey('map-status-more'));
Finder get morePill => find.byKey(const ValueKey('map-status-more-pill'));

/// The status cards' scroll view.
Finder get statusScroll => find
    .ancestor(
      of: find.byKey(const ValueKey('card-0')),
      matching: find.byType(Scrollable),
    )
    .first;

/// A card [n] of [height] dp, with a button that records its taps.
Widget card(int n, double height, List<int> taps) => SizedBox(
  key: ValueKey('card-$n'),
  height: height,
  child: Card(
    child: Align(
      alignment: Alignment.topLeft,
      child: TextButton(
        key: ValueKey('card-$n-button'),
        onPressed: () => taps.add(n),
        child: Text('Card $n'),
      ),
    ),
  ),
);

/// MapOverlays alone on a [size] screen, with [cards] of these heights,
/// [action] along the bottom, and a snack bar [snackBarHeight] tall.
Future<(List<int>, MapStatusCardsMeasure)> pumpOverlays(
  WidgetTester tester, {
  required List<double> cards,
  Size size = const Size(360, 640),
  bool keepCenterClear = false,
  Brightness brightness = Brightness.light,
  Widget? action,
  double snackBarHeight = 0,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final taps = <int>[];
  final measure = MapStatusCardsMeasure();
  final snackBar = ValueNotifier<double>(snackBarHeight);
  addTearDown(snackBar.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(
        body: SizedBox.expand(
          child: MapOverlays(
            attribution: 'USGS',
            snackBarHeight: snackBar,
            bodyHeight: size.height,
            keepCenterClear: keepCenterClear,
            statusCardsMeasure: measure,
            statusCards: [
              for (final (n, height) in cards.indexed) card(n, height, taps),
            ],
            bottomCard: null,
            buttons: const SizedBox(width: 48, height: 48),
            action: action,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (taps, measure);
}

ScrollPosition position(WidgetTester tester) =>
    tester.state<ScrollableState>(statusScroll).position;

void main() {
  group('S05-15 AC1: the "More" chip while the cards are cut', () {
    testWidgets('S05-15 AC1: cards taller than their space show the chip, '
        'centered on the column\'s bottom edge, in inverseSurface and '
        'onInverseSurface, its target at least 48 dp each way', (tester) async {
      await pumpOverlays(tester, cards: [300, 300, 300]);
      expect(more, findsOneWidget);
      expect(find.text('More'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
      final target = tester.getRect(more);
      expect(target.height, greaterThanOrEqualTo(48));
      expect(target.width, greaterThanOrEqualTo(48));
      final pill = tester.getRect(morePill);
      expect(pill.height, 32);
      final column = tester.getRect(statusScroll);
      expect(target.bottom, column.bottom);
      expect(target.center.dx, closeTo(column.center.dx, 0.5));
      final colors = Theme.of(tester.element(more)).colorScheme;
      final decoration =
          tester.widget<Container>(morePill).decoration! as ShapeDecoration;
      expect(decoration.color, colors.inverseSurface);
      expect(
        tester.widget<Text>(find.text('More')).style?.color,
        colors.onInverseSurface,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_downward)).color,
        colors.onInverseSurface,
      );
    });

    testWidgets('S05-15 AC1: the dark theme\'s chip takes its colors too', (
      tester,
    ) async {
      await pumpOverlays(
        tester,
        cards: [300, 300, 300],
        brightness: Brightness.dark,
      );
      final colors = Theme.of(tester.element(more)).colorScheme;
      expect(colors.brightness, Brightness.dark);
      final decoration =
          tester.widget<Container>(morePill).decoration! as ShapeDecoration;
      expect(decoration.color, colors.inverseSurface);
    });

    testWidgets('S05-15 AC1: no chip when everything fits', (tester) async {
      await pumpOverlays(tester, cards: [100, 100]);
      expect(more, findsNothing);
    });

    testWidgets('S05-15 AC1: no chip at the column\'s end, and it comes back '
        'when the cards are scrolled up', (tester) async {
      await pumpOverlays(tester, cards: [300, 300, 300]);
      position(tester).jumpTo(position(tester).maxScrollExtent);
      await tester.pumpAndSettle();
      expect(more, findsNothing);
      position(tester).jumpTo(0);
      await tester.pumpAndSettle();
      expect(more, findsOneWidget);
    });

    testWidgets('S05-15 AC1: with the center kept clear (the overview, or a '
        'tool\'s bar), the cards end above the crosshair and the chip shows '
        'at their cut', (tester) async {
      await pumpOverlays(tester, cards: [150, 150], keepCenterClear: true);
      expect(more, findsOneWidget);
      final column = tester.getRect(statusScroll);
      expect(column.bottom, lessThanOrEqualTo(640 / 2 - MapCrosshair.size / 2));
      expect(tester.getRect(more).bottom, column.bottom);
    });

    testWidgets('S05-15 AC1: on a 360 x 640 dp phone, offline, with the '
        'count showing and the center kept clear for "Point at the center '
        'of the map", the property map\'s cards are cut and show the chip', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final ranch = await YearRanch.make();
      ranch.map.app.network.online = false;
      await ranch.saveFilter(
        MapFilter(hiddenActivities: [Activity.supplementalFood]),
      );
      await ranch.open(tester);
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(filterBar, findsOneWidget);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      expect(find.byType(MapCrosshair), findsOneWidget);
      expect(more, findsOneWidget);
      // Scrolled to the end, the banner's end is reached and the chip goes.
      final scroll = find
          .ancestor(of: filterBar, matching: find.byType(Scrollable))
          .first;
      final at = tester.state<ScrollableState>(scroll).position;
      at.jumpTo(at.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(more, findsNothing);
      expect(
        tester.getRect(find.byType(OfflineBanner)).bottom,
        lessThanOrEqualTo(tester.getRect(scroll).bottom + 0.5),
      );
    });
  });

  // S05-11 (2026-12-07): "Add" on a past year shows the action there too,
  // where QA's S05-10 AC11 test (`map_fixes_test.dart`: 360 x 640 dp, 2.0x
  // text, a 60-character name in "It moved later"'s message) found the
  // overlays' column 4 dp too short for it under the tall snack bar. The
  // same holds on today's map under any snack bar that tall.
  group('S05-11: the action under a tall snack bar', () {
    final action = FloatingActionButton.extended(
      key: const ValueKey('overlay-action'),
      onPressed: () {},
      icon: const Icon(Icons.add_location_alt),
      label: const Text('Add'),
    );
    Finder actionShown() => find.byKey(const ValueKey('overlay-action'));

    testWidgets('S05-11: a snack bar that leaves less room than the action '
        'needs overflows nothing, and the action steps aside', (tester) async {
      // 640 dp, less 8 dp at the top and the snack bar and 8 dp at the
      // bottom: 60 dp for the action's 56 and its 8 dp margin.
      await pumpOverlays(
        tester,
        cards: [80],
        action: action,
        snackBarHeight: 640 - 8 - 8 - 60,
      );
      expect(tester.takeException(), isNull);
      expect(actionShown(), findsNothing);
    });

    testWidgets('S05-11: with room for it, the action shows at the bottom '
        'end, 8 dp above the snack bar, as before', (tester) async {
      await pumpOverlays(tester, cards: [80], action: action);
      expect(actionShown(), findsOneWidget);

      // Just enough room: 64 dp.
      const snackBar = 640 - 8 - 8 - 64.0;
      await pumpOverlays(
        tester,
        cards: [80],
        action: action,
        snackBarHeight: snackBar,
      );
      expect(tester.takeException(), isNull);
      expect(actionShown(), findsOneWidget);
      expect(
        tester.getRect(actionShown()).bottom,
        closeTo(640 - 8 - snackBar, 0.01),
      );
      expect(tester.getRect(actionShown()).height, 56);
    });
  });

  group('S05-15 AC2: a tap scrolls on; dragging still scrolls', () {
    testWidgets('S05-15 AC2: a tap scrolls on by what shows, less 48 dp, or '
        'to the end if that is nearer', (tester) async {
      await pumpOverlays(tester, cards: [300, 300, 300, 300]);
      final shows = position(tester).viewportDimension;
      final end = position(tester).maxScrollExtent;
      expect(position(tester).pixels, 0);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(position(tester).pixels, closeTo(shows - 48, 0.01));
      while (more.evaluate().isNotEmpty) {
        final before = position(tester).pixels;
        await tester.tap(more);
        await tester.pumpAndSettle();
        final after = position(tester).pixels;
        expect(
          after,
          closeTo(before + shows - 48 > end ? end : before + shows - 48, 0.01),
        );
      }
      expect(position(tester).pixels, closeTo(end, 0.01));
    });

    testWidgets('S05-15 AC2: the cards still scroll by dragging', (
      tester,
    ) async {
      await pumpOverlays(tester, cards: [300, 300, 300]);
      await tester.drag(
        find.byKey(const ValueKey('card-0')),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(position(tester).pixels, greaterThan(100));
    });

    testWidgets('S05-15 AC2: a screen reader reads "More messages", a '
        'button it can tap', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpOverlays(tester, cards: [300, 300, 300]);
      expect(
        tester.getSemantics(more),
        matchesSemantics(
          label: 'More messages',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(find.bySemanticsLabel('More'), findsNothing);
      semantics.dispose();
    });

    testWidgets('S05-15 AC2: the chip passes the tap-target and contrast '
        'guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpOverlays(tester, cards: [300, 300, 300]);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  });

  group('S05-15 AC3: drawn once, by MapOverlays, for both maps', () {
    testWidgets('S05-15 AC3: the cards\' taps and order are as they were', (
      tester,
    ) async {
      final (taps, _) = await pumpOverlays(tester, cards: [100, 100, 600]);
      await tester.tap(find.byKey(const ValueKey('card-0-button')));
      await tester.tap(find.byKey(const ValueKey('card-1-button')));
      await tester.pumpAndSettle();
      expect(taps, [0, 1]);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('card-0'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('card-1'))).dy),
      );
    });

    testWidgets('S05-15 AC3: the measured bottom edge is the column\'s, as '
        'before: the chip sits inside it', (tester) async {
      final (_, measure) = await pumpOverlays(
        tester,
        cards: [300, 300, 300],
        keepCenterClear: true,
      );
      final measured = measure.measure()!;
      final column = tester.getRect(statusScroll);
      final overlays = tester.getRect(find.byType(MapOverlays));
      expect(measured.cardsBottom, closeTo(column.bottom - overlays.top, 0.01));
      expect(tester.getRect(more).bottom, lessThanOrEqualTo(column.bottom));
    });

    testWidgets('S05-15 AC3: the overview\'s cards show the chip too, from '
        'the same MapOverlays', (tester) async {
      tester.view.physicalSize = const Size(360, 640) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final map = FeatureTestApp();
      map.app.network.online = false;
      final a = await map.property('Home Ranch');
      await map.app.properties.setBoundary(a.id, rectangle);
      await map.app.addProperty('Creek Place'); // Not on the map.
      await map.pump(tester);
      await openMapTab(tester);
      ProviderScope.containerOf(tester.element(find.byType(MapScreen)))
          .read(mapOverviewProvider.notifier)
          .show();
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(more, findsOneWidget);
      expect(
        find.ancestor(of: more, matching: find.byType(MapOverlays)),
        findsOneWidget,
      );
    });

    test('S05-15 AC3: the chip is built in map_overlays.dart alone; both '
        'maps give their cards to MapOverlays', () {
      final dir = Directory('lib');
      final builders = [
        for (final file in dir.listSync(recursive: true).whereType<File>())
          if (file.path.endsWith('.dart') &&
              file.readAsStringSync().contains('_MoreChip('))
            file.path.replaceAll(r'\', '/'),
      ];
      expect(builders, ['lib/features/map/map_overlays.dart']);
      for (final file in [
        'lib/features/map/map_screen.dart',
        'lib/features/map/overview_map.dart',
      ]) {
        final source = File(file).readAsStringSync();
        expect(source, contains('MapOverlays('), reason: file);
        expect(source, contains('statusCards:'), reason: file);
        expect(source, isNot(contains(MapOverlayTexts.moreMessages)));
      }
    });
  });

  // QA Sprint 5 round 6 (2026-12-06): the 8 dp end exactly, the property
  // map on two small phones at three text sizes, the colors measured in the
  // app's own themes, and where the chip meets "Clear" (observation 37).
  group('QA S05-15 (round 6)', () {
    testWidgets('QA S05-15 AC1 (round 6): the chip goes when 8 dp or less is '
        'left below, and shows when more is', (tester) async {
      await pumpOverlays(tester, cards: [300, 300, 300]);
      final end = position(tester).maxScrollExtent;
      for (final (left, shows) in [
        (0.0, false),
        (4.0, false),
        (8.0, false),
        (8.5, true),
        (9.0, true),
        (48.0, true),
      ]) {
        position(tester).jumpTo(end - left);
        await tester.pumpAndSettle();
        expect(more, shows ? findsOneWidget : findsNothing, reason: '$left');
      }
    });

    for (final phone in const [Size(320, 568), Size(360, 640)]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        final name =
            '${phone.width.toInt()} x ${phone.height.toInt()} dp at ${scale}x';
        testWidgets('QA S05-15 AC1 (round 6): $name, offline, with the 2023 '
            'map\'s card holding the count and "Clear": the chip shows '
            'exactly while more than 8 dp is cut, on the column\'s bottom '
            'edge, its target at least 48 dp', (tester) async {
          tester.view.physicalSize = phone * 3;
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final ranch = await YearRanch.make();
          ranch.map.app.network.online = false;
          await ranch.saveFilter(MapFilter(year: 2023));
          await ranch.open(tester);
          expect(tester.takeException(), isNull);
          expect(yearCardClear, findsOneWidget);
          final scroll = find
              .ancestor(of: yearCard, matching: find.byType(Scrollable))
              .first;
          final at = tester.state<ScrollableState>(scroll).position;
          for (final to in [0.0, at.maxScrollExtent / 2, at.maxScrollExtent]) {
            at.jumpTo(to);
            await tester.pumpAndSettle();
            final cut = at.extentAfter;
            expect(
              more,
              cut > 8 ? findsOneWidget : findsNothing,
              reason: '$to',
            );
            if (cut > 8) {
              final target = tester.getRect(more);
              final column = tester.getRect(scroll);
              expect(target.bottom, closeTo(column.bottom, 0.01));
              expect(target.height, greaterThanOrEqualTo(48));
              expect(target.width, greaterThanOrEqualTo(48));
            }
          }
        });
      }
    }

    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S05-15 AC1, AC2 (round 6): in the app\'s ${brightness.name} '
        'theme, "More" on its pill passes 4.5 to 1, the pill against a '
        'card and the offline banner 3 to 1, and the property map offline '
        'passes the tap-target and contrast guidelines',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640) * 3;
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final handle = tester.ensureSemantics();
          final ranch = await YearRanch.make();
          ranch.map.app.network.online = false;
          await ranch.saveFilter(MapFilter(year: 2023));
          await ranch.open(tester);
          expect(more, findsOneWidget);
          final colors = Theme.of(tester.element(more)).colorScheme;
          expect(colors.brightness, brightness);
          double ratio(Color a, Color b) {
            final la = a.computeLuminance();
            final lb = b.computeLuminance();
            return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
          }

          final pill = colors.inverseSurface;
          final card =
              Theme.of(tester.element(yearCard)).cardTheme.color ??
              colors.surfaceContainerLow;
          expect(ratio(colors.onInverseSurface, pill), greaterThan(4.5));
          expect(ratio(pill, card), greaterThan(3));
          expect(ratio(pill, colors.secondaryContainer), greaterThan(3));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
      );
    }

    // Changed on 2026-12-07 by S05-11: "Add" is on on a past year, so its
    // button now shows on the 2023 map too, and the cards' column ends
    // above it (at 302 dp, not 366). The 2023 card's "Clear" (308 to 356
    // dp) is then below the column's end, cut, and no longer whole under
    // the chip. The test moves to QA's other measured case, which the
    // button doesn't change: today's filter bar at 2.0x (observation 37's
    // second case; "Clear" 28 to 184.5 dp wide and 248 to 296 high, the
    // chip 52.8 to 211.2 and 254 to 302). Was: 1.3x on the 2023 map, the
    // year card's "Clear", `MapFilter(year: 2023)` kept and then
    // `MapFilter(year: 2023, onlyWithWork: false)`.
    testWidgets('QA S05-15 AC3 (round 6, as built, observation 37): on a '
        '320 x 568 dp phone at 2.0x, offline, on today\'s map, the chip '
        'covers the middle of the filter bar\'s "Clear": a tap there scrolls '
        'the cards, and "Clear" works once scrolled up', (tester) async {
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final ranch = await YearRanch.make();
      ranch.map.app.network.online = false;
      final hiding = MapFilter(hiddenActivities: [Activity.supplementalFood]);
      await ranch.saveFilter(hiding);
      await ranch.open(tester);
      final scroll = find
          .ancestor(of: filterBar, matching: find.byType(Scrollable))
          .first;
      final at = tester.state<ScrollableState>(scroll).position;
      final clearButton = find.descendant(
        of: filterBar,
        matching: find.ancestor(
          of: find.text('Clear'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      final clear = tester.getRect(clearButton);
      // "Clear" is whole in the column, and the chip lies over its middle.
      expect(tester.getRect(scroll).contains(clear.topLeft), isTrue);
      expect(tester.getRect(scroll).contains(clear.bottomRight), isTrue);
      expect(tester.getRect(more).contains(clear.center), isTrue);

      await tester.tap(clearButton, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(at.pixels, greaterThan(0));
      expect(await ranch.storedFilter(), hiding);

      await tester.tap(clearButton);
      await tester.pumpAndSettle();
      expect(await ranch.storedFilter(), MapFilter.none());
    });
  });

  // QA S05-11 (round 14; observation 60): the action's room check in
  // `MapOverlays._layout`, as a message comes and goes on one screen.
  group('QA S05-11 (round 14): the action as a snack bar comes and goes', () {
    const actionKey = ValueKey('qa-action');
    const buttonsKey = ValueKey('qa-buttons');
    const bottomKey = ValueKey('qa-bottom-card');

    /// MapOverlays on a 360 x 640 dp screen with one status card, a bottom
    /// card, the map's buttons and "Add", under a snack bar [snackBar] tall.
    Future<void> pump(
      WidgetTester tester,
      ValueNotifier<double> snackBar,
    ) async {
      tester.view.physicalSize = const Size(360, 640) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox.expand(
              child: MapOverlays(
                attribution: 'USGS',
                snackBarHeight: snackBar,
                bodyHeight: 640,
                statusCards: [card(0, 80, [])],
                bottomCard: const SizedBox(
                  key: bottomKey,
                  height: 120,
                  child: Card(),
                ),
                buttons: const SizedBox(
                  key: buttonsKey,
                  width: 48,
                  height: 112,
                ),
                action: FloatingActionButton.extended(
                  key: actionKey,
                  onPressed: () {},
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Add'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Rect rectOf(WidgetTester tester, Key key) =>
        tester.getRect(find.byKey(key));

    testWidgets('QA S05-11 (round 14, observation 60): with room, the '
        'layout is as before the room check (the action at the bottom end, '
        'the buttons and the bottom card ending 8 dp above it, all lifted '
        'by the snack bar alike); with too little room the action steps '
        'aside, nothing overflows, and the buttons and the bottom card take '
        'its row; once the message goes, the action is '
        'back and every overlay is where it was', (tester) async {
      final snackBar = ValueNotifier<double>(0);
      addTearDown(snackBar.dispose);
      await pump(tester, snackBar);
      final action0 = rectOf(tester, actionKey);
      final buttons0 = rectOf(tester, buttonsKey);
      final bottom0 = rectOf(tester, bottomKey);
      final card0 = tester.getRect(find.byKey(const ValueKey('card-0')));
      expect(action0.height, 56);
      expect(buttons0.bottom, closeTo(action0.top - 8, 0.01));
      expect(bottom0.bottom, closeTo(action0.top - 8, 0.01));

      // A message 120 dp tall: everything at the bottom is lifted by the
      // same amount, the action included; the status card stays put.
      snackBar.value = 120;
      await tester.pumpAndSettle();
      final lift = action0.bottom - rectOf(tester, actionKey).bottom;
      expect(lift, greaterThan(0));
      expect(rectOf(tester, actionKey), action0.shift(Offset(0, -lift)));
      expect(rectOf(tester, buttonsKey), buttons0.shift(Offset(0, -lift)));
      expect(rectOf(tester, bottomKey), bottom0.shift(Offset(0, -lift)));
      expect(tester.getRect(find.byKey(const ValueKey('card-0'))), card0);
      expect(tester.takeException(), isNull);

      // A message that leaves less than the action's 56 dp and its 8 dp
      // margin: the action steps aside, and nothing overflows.
      snackBar.value = 640 - 8 - 8 - 60;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(actionKey), findsNothing);
      // The buttons and the bottom card take the action's row: they end
      // 8 dp above the message, as with no action (observation 63).
      expect(
        rectOf(tester, buttonsKey).bottom,
        closeTo(640 - snackBar.value - 8, 0.01),
      );
      expect(
        rectOf(tester, bottomKey).bottom,
        closeTo(640 - snackBar.value - 8, 0.01),
      );

      // The message goes: the action is back, and nothing has moved.
      snackBar.value = 0;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(rectOf(tester, actionKey), action0);
      expect(rectOf(tester, buttonsKey), buttons0);
      expect(rectOf(tester, bottomKey), bottom0);
      expect(tester.getRect(find.byKey(const ValueKey('card-0'))), card0);
    });
  });
}
