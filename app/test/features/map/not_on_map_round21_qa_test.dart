// QA round 21 (v0.4.0): S04-16, properties that aren't on the map. What the
// developer's not_on_map_test.dart and current_property_rebuild_test.dart
// leave open: the overview's `keepCenterClear` on the real surface at 1.0x,
// 1.3x and 2.0x (what it keeps clear, what scrolls, and a marker away from
// the center that the card covers, observation 79), the selector rebuilt
// the way a restore rebuilds it (the database provider), twice, with two
// selects waiting, and with the whole scope disposed (observation 80), a
// 100-character name's row at 2.0x taller than the sheet (observation 81,
// for Q190), and "Place on map" from the sheet over rows this version
// can't read.
import 'dart:async';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/app/property_labels.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/not_on_map_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import 'map_overview_test.dart' show enterOverview, overview;
import 'not_on_map_test.dart'
    show
        card,
        longest,
        notOnMapNames,
        notOnMapSheet,
        phone,
        placeIn,
        reasonOf,
        showButton,
        showNotOnMap,
        unreadableBoundaries,
        unreadablePoint,
        withUnplaced;
import 'overview_map_test.dart'
    show openMapIn, openOverview, setColumns, tapMarker, threeTogether;
import 'property_picker_test.dart' show lastPropertyId;

/// Pumps the app on the real map surface (flutter_map), opens the Map tab
/// and enters the overview, as S04-15 AC11's test does.
Future<void> openRealOverview(WidgetTester tester, FeatureTestApp f) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(tiles: f.tiles, location: f.location),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  await enterOverview(tester);
}

/// The status cards' column: the scroll view that holds the card.
Finder get statusCards =>
    find.ancestor(of: card, matching: find.byType(SingleChildScrollView)).first;

/// Whether a tap at [at] reaches the status cards rather than the map.
bool hitsStatusCards(WidgetTester tester, Offset at) => tester
    .hitTestOnBinding(at)
    .path
    .any((e) => e.target == tester.renderObject(statusCards));

/// The stored row of property [id], as SQLite gives it back.
Future<Map<String, Object?>> storedRow(FeatureTestApp f, String id) async =>
    (await f.db
            .customSelect(
              'SELECT * FROM properties WHERE id = ?',
              variables: [Variable.withString(id)],
            )
            .getSingle())
        .data;

/// Settings whose writes wait for [gate] and then fail with [failWith], if
/// given.
class GatedSettings extends LocalSettingsRepository {
  GatedSettings(super.db, {required super.clock, this.failWith});

  final gate = Completer<void>();
  final Object? failWith;

  @override
  Future<void> setValues(Map<String, String> values) async {
    await gate.future;
    if (failWith case final error?) throw error;
    return super.setValues(values);
  }
}

/// Lets the database's write and the stream's events through.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

/// A select that is followed: [ended] says whether it has returned.
final class Selecting {
  Selecting(Future<void> selecting) {
    unawaited(
      selecting.then(
        (_) => ended = true,
        onError: (Object e) {
          ended = true;
          error = e;
        },
      ),
    );
  }

  var ended = false;
  Object? error;
}

/// Home Ranch (current) and Bar B, the overview on, in a scope whose
/// database provider can be rebuilt as a restore rebuilds it: each rebuild
/// gives a new database (an empty in-memory one here, as the restore opens
/// the restored file), so the settings, `lastPropertyId` and the selector
/// are all rebuilt with it. With [closeOld], the old database is closed as
/// the app's provider closes it. `lastPropertyId` reads [reads], fed by
/// the test.
Future<
  ({
    TestApp app,
    ProviderContainer container,
    StreamController<String?> reads,
    Property a,
    Property b,
  })
>
restoreWorld({bool closeOld = false}) async {
  final app = TestApp();
  final a = await app.addProperty('Home Ranch');
  final b = await app.addProperty('Bar B');
  await app.setLastProperty(a.id);
  final reads = StreamController<String?>.broadcast();
  final container = ProviderContainer(
    // Only what the selector reads: the database, the clock, and
    // `lastPropertyId`.
    overrides: [
      reopenableDatabase(app, closeOld: closeOld),
      clockProvider.overrideWithValue(app.clock),
      lastPropertyIdProvider.overrideWith((ref) {
        ref.watch(localSettingsRepositoryProvider);
        return reads.stream;
      }),
    ],
  );
  addTearDown(reads.close);
  container.listen(lastPropertyIdProvider, (_, _) {});
  await settle();
  reads.add(a.id);
  await settle();
  expect(container.read(lastPropertyIdProvider).value, a.id);
  container.read(mapOverviewProvider.notifier).show();
  return (app: app, container: container, reads: reads, a: a, b: b);
}

/// The database provider, as a restore rebuilds it: [app]'s database
/// first, then a new one at each rebuild, the old one closed if
/// [closeOld].
Override reopenableDatabase(TestApp app, {bool closeOld = false}) {
  var builds = 0;
  return databaseProvider.overrideWith((ref) {
    final db = builds++ == 0 ? app.db : TestApp().db;
    if (closeOld) ref.onDispose(db.close);
    return db;
  });
}

Selecting selectIn(ProviderContainer container, String id) =>
    Selecting(container.read(currentPropertySelectorProvider).select(id));

void main() {
  group('QA S04-16 (reading 8): the overview keeps its center clear', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('QA S04-16 (reading 8): at ${scale}x on 360 x 640 dp, '
          'offline, on the real surface: the status cards end 8 dp above '
          'the 48 dp square at the center, the group marker there takes its '
          'tap, the banner scrolls whole into view, "Show" can be reached, '
          'and nothing overflows', (tester) async {
        await phone(tester, scale);
        final (f, _, _, _) = await threeTogether();
        await f.app.addProperty('Creek Unplaced');
        f.app.network.online = false;
        await openRealOverview(tester, f);
        expect(tester.takeException(), isNull);
        expect(find.text("1 property isn't on the map"), findsOneWidget);

        final map = tester.getRect(find.byKey(const ValueKey('map-overlays')));
        final status = tester.getRect(statusCards);
        // 504 dp of map (56 to 560): the cards stop at 276, 8 dp above the
        // center square's top (308 - 24 = 284).
        expect(map, const Rect.fromLTRB(0, 56, 360, 560));
        expect(status.bottom, closeTo(map.center.dy - 24 - 8, 0.01));
        expect(status.top, map.top + 8);

        // The group of three sits at the center, clear of the cards, and
        // takes its tap.
        final group = tester.getRect(find.text('3 properties'));
        expect(group.overlaps(status), isFalse);
        expect(hitsStatusCards(tester, map.center), isFalse);
        expect(hitsStatusCards(tester, group.center), isFalse);

        // The banner: its end is a scroll away, at every size (the card is
        // 104 dp at 1.0x, as "Show" is already on a line of its own on
        // 360 dp, and the banner 132 dp; 236 dp against 212).
        final banner = find.byType(OfflineBanner);
        expect(tester.getRect(banner).bottom, greaterThan(status.bottom));
        // The card above the banner, not overlapping it (AC2, here at 2.0x
        // too).
        expect(tester.getRect(card).overlaps(tester.getRect(banner)), isFalse);
        expect(
          tester.getRect(card).bottom,
          lessThanOrEqualTo(tester.getRect(banner).top),
        );
        final position = tester
            .state<ScrollableState>(
              find.descendant(
                of: statusCards,
                matching: find.byType(Scrollable),
              ),
            )
            .position;
        expect(position.maxScrollExtent, greaterThan(0));
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        final scrolled = tester.getRect(banner);
        expect(scrolled.bottom, lessThanOrEqualTo(status.bottom + 0.01));
        // Every line of its text reaches the screen.
        final text = tester.getRect(find.text(overviewOfflineBannerText));
        expect(text.bottom, lessThanOrEqualTo(status.bottom + 0.01));

        // "Show" back in view and tapped.
        position.jumpTo(0);
        await tester.pumpAndSettle();
        final show = tester.getRect(showButton);
        expect(show.top, greaterThanOrEqualTo(status.top - 0.01));
        expect(show.bottom, lessThanOrEqualTo(status.bottom + 0.01));
        expect(show.height, greaterThanOrEqualTo(48));
        await tester.tap(showButton);
        await tester.pumpAndSettle();
        expect(notOnMapSheet, findsOneWidget);
        expect(tester.takeException(), isNull);

        debugPrint(
          'QA round 21, ${scale}x offline: card ${tester.getSize(card)}, '
          'banner ${tester.getSize(banner)}, status cards $status',
        );
      });
    }

    for (final scale in [1.0, 1.3, 2.0]) {
      // Changed on 2026-12-05 (S04-46 AC5, v0.4.0 observation 79): as
      // built, the fit's 72 dp padding put Dalhart's disc under the card at
      // every size, and "Show all properties" fitted it there again. The
      // fit now takes the card's bottom edge as the map's top, so each
      // marker lies wholly below the card and takes its own tap.
      testWidgets('QA S04-16 (observation 79, changed for S04-46 AC5): at '
          '${scale}x on 360 x 640 dp, online, on the real surface, the placed '
          'property at the fit\'s top left (Dalhart, with Amarillo) is wholly '
          'below the card when the overview opens and after "Show all '
          'properties": a tap on each disc opens its sheet, not "Not on the '
          'map"', (tester) async {
        await phone(tester, scale);
        final f = FeatureTestApp();
        final home = await f.app.addProperty('Home Ranch');
        await f.app.setLastProperty(home.id);
        final amarillo = await f.app.addProperty('Amarillo');
        await f.app.properties.setMapPoint(
          amarillo.id,
          GeoPoint(35.2, -101.83),
        );
        final dalhart = await f.app.addProperty('Dalhart');
        await f.app.properties.setMapPoint(
          dalhart.id,
          GeoPoint(36.06, -102.52),
        );
        await openRealOverview(tester, f);
        expect(find.text(overviewOfflineBannerText), findsNothing);
        expect(find.text("1 property isn't on the map"), findsOneWidget);

        Rect box(String id) =>
            tester.getRect(find.byKey(ValueKey('property-$id')));
        Offset disc(String id) => Offset(box(id).center.dx, box(id).top + 16);

        Future<void> expectClearOfCard() async {
          final cardBottom = tester.getRect(card).bottom;
          for (final id in [dalhart.id, amarillo.id]) {
            // The marker's drawn box, wholly below the card.
            expect(box(id).top, greaterThanOrEqualTo(cardBottom), reason: id);
            expect(hitsStatusCards(tester, disc(id)), isFalse, reason: id);
            await tester.tapAt(disc(id));
            await tester.pump(const Duration(milliseconds: 300));
            await tester.pumpAndSettle();
            expect(find.byType(OverviewMarkerSheet), findsOneWidget);
            expect(notOnMapSheet, findsNothing);
            Navigator.of(tester.element(find.byType(OverviewMarkerSheet)))
                .pop();
            await tester.pumpAndSettle();
          }
        }

        await expectClearOfCard();
        await tester.tap(find.byTooltip(OverviewTexts.showAll));
        await tester.pumpAndSettle();
        await expectClearOfCard();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('QA S04-16 AC9: the selector rebuilt as a restore rebuilds it', () {
    test('QA S04-16 AC9: the database provider rebuilt while the write waits '
        '(a restore reopening the database): select returns with no '
        'exception, the overview ends, the id is written, and the new '
        'selector works', () async {
      final gated = <GatedSettings>[];
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      final b = await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final container = ProviderContainer(
        overrides: [
          reopenableDatabase(app),
          clockProvider.overrideWithValue(app.clock),
          localSettingsRepositoryProvider.overrideWith((ref) {
            final settings = GatedSettings(
              ref.watch(databaseProvider),
              clock: app.clock,
            );
            gated.add(settings);
            return settings;
          }),
        ],
      );
      addTearDown(container.dispose);
      container.listen(lastPropertyIdProvider, (_, _) {});
      await settle();
      container.read(mapOverviewProvider.notifier).show();

      final s = selectIn(container, b.id);
      container.invalidate(databaseProvider);
      final rebuilt = container.read(currentPropertySelectorProvider);
      expect(gated, hasLength(greaterThanOrEqualTo(2)));
      await settle();
      expect(s.ended, isFalse);
      expect(container.read(mapOverviewProvider), isTrue);

      gated.first.gate.complete();
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
      expect(container.read(mapOverviewProvider), isFalse);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), b.id);

      container.read(mapOverviewProvider.notifier).show();
      for (final settings in gated.skip(1)) {
        if (!settings.gate.isCompleted) settings.gate.complete();
      }
      await rebuilt.select(a.id);
      expect(container.read(mapOverviewProvider), isFalse);
      // Written to the new database.
      expect(
        await container
            .read(localSettingsRepositoryProvider)
            .getValue(SettingKeys.lastPropertyId),
        a.id,
      );
    });

    test('QA S04-16 AC9: the database provider rebuilt while the read-back '
        'waits: select ends the overview and returns, with no exception, '
        'before the chosen id is read', () async {
      final w = await restoreWorld();
      addTearDown(w.container.dispose);
      final s = selectIn(w.container, w.b.id);
      await settle();
      expect(await w.app.settings.getValue(SettingKeys.lastPropertyId), w.b.id);
      expect(s.ended, isFalse, reason: 'it waits for the read-back');

      w.container.invalidate(databaseProvider);
      w.container.read(currentPropertySelectorProvider);
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('QA S04-16 AC9: two selects of Bar B wait for their read-backs (a '
        'double tap); rebuilt: both end, with no exception; rebuilt again with '
        'nothing waiting: nothing happens; and a select on the newest '
        'selector still waits for its own read-back', () async {
      final w = await restoreWorld();
      addTearDown(w.container.dispose);
      final first = selectIn(w.container, w.b.id);
      final second = selectIn(w.container, w.b.id);
      await settle();
      expect(first.ended, isFalse);
      expect(second.ended, isFalse);

      w.container.invalidate(databaseProvider);
      w.container.read(currentPropertySelectorProvider);
      await settle();
      expect(first.ended, isTrue);
      expect(second.ended, isTrue);
      expect(first.error, isNull);
      expect(second.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);

      // Rebuilt again, with nothing waiting: nothing happens.
      w.container.invalidate(currentPropertySelectorProvider);
      w.container.read(currentPropertySelectorProvider);
      await settle();

      // The newest selector waits for its read-back, as before.
      w.container.read(mapOverviewProvider.notifier).show();
      final third = selectIn(w.container, w.b.id);
      await settle();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(third.ended, isFalse);
      expect(w.container.read(mapOverviewProvider), isTrue);
      w.reads.add(w.b.id);
      await settle();
      expect(third.ended, isTrue);
      expect(third.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('QA S04-16 AC9: as the app rebuilds it, with the old database '
        'closed while the write waits: the write fails on the closed '
        'database, so select throws, before any read-back, and the overview '
        'stays on (AC9\'s failed write)', () async {
      final gated = <GatedSettings>[];
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      final b = await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final container = ProviderContainer(
        overrides: [
          reopenableDatabase(app, closeOld: true),
          clockProvider.overrideWithValue(app.clock),
          localSettingsRepositoryProvider.overrideWith((ref) {
            final settings = GatedSettings(
              ref.watch(databaseProvider),
              clock: app.clock,
            );
            gated.add(settings);
            return settings;
          }),
        ],
      );
      addTearDown(container.dispose);
      container.listen(lastPropertyIdProvider, (_, _) {});
      await settle();
      container.read(mapOverviewProvider.notifier).show();
      final s = selectIn(container, b.id);
      container.invalidate(databaseProvider);
      container.read(currentPropertySelectorProvider);
      gated.first.gate.complete();
      await settle();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(s.ended, isTrue);
      expect(s.error, isStateError);
      expect(container.read(mapOverviewProvider), isTrue);
    });

    test('QA S04-16 AC9: rebuilt while the write waits, and then the write '
        'fails: select throws the write\'s error, asks for no read-back, and '
        'leaves the overview on', () async {
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      final b = await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final failing = GatedSettings(
        app.db,
        clock: app.clock,
        failWith: StateError('disk full'),
      );
      var built = 0;
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          localSettingsRepositoryProvider.overrideWith(
            (ref) => built++ == 0
                ? failing
                : LocalSettingsRepository(app.db, clock: app.clock),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(mapOverviewProvider.notifier).show();
      final selecting = container
          .read(currentPropertySelectorProvider)
          .select(b.id);
      container.invalidate(localSettingsRepositoryProvider);
      container.read(currentPropertySelectorProvider);
      failing.gate.complete();
      await expectLater(selecting, throwsStateError);
      expect(container.read(mapOverviewProvider), isTrue);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), a.id);
    });

    // Changed on 2026-12-05 by S04-35 AC14 (observation 80): select now
    // returns with no exception, since the app's ender calls nothing on the
    // disposed overview notifier. Was "(observation 80, as built): …, and
    // throws, since the overview's notifier is disposed too", expecting
    // Riverpod's UnmountedRefException.
    test('QA S04-16 AC9 (observation 80, S04-35 AC14): when the whole scope '
        'is disposed while select waits for the read-back (the app closing, '
        'or a test ending), select ends instead of waiting, with no '
        'exception', () async {
      final w = await restoreWorld();
      final s = selectIn(w.container, w.b.id);
      await settle();
      expect(s.ended, isFalse);
      w.container.dispose();
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
    });
  });

  group('QA S04-16 AC7 (observation 81): a 100-character name at 2.0x', () {
    /// The rect of [finder]'s paragraph when [list] is scrolled to
    /// [pixels].
    Future<Rect> at(
      WidgetTester tester,
      ScrollPosition position,
      double pixels,
      Finder finder,
    ) async {
      position.jumpTo(pixels);
      await tester.pumpAndSettle();
      return tester.getRect(finder);
    }

    /// Expects every line of [text] to reach [list]'s viewport: its top
    /// and its bottom can each be scrolled to the viewport's edge.
    Future<void> expectEveryLineReaches(
      WidgetTester tester,
      Finder list,
      Finder text, {
      required String why,
    }) async {
      final position = tester.state<ScrollableState>(list).position;
      final view = tester.getRect(list);
      // The viewport is on the screen.
      expect(view.top, greaterThanOrEqualTo(0), reason: why);
      expect(view.bottom, lessThanOrEqualTo(640), reason: why);
      final now = position.pixels;
      final rect = tester.getRect(text);
      final toTop = now + rect.top - view.top;
      final toBottom = now + rect.bottom - view.bottom;
      for (final target in [toTop, toBottom]) {
        final pixels = target.clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        final shown = await at(tester, position, pixels, text);
        if (target == toTop) {
          expect(shown.top, greaterThanOrEqualTo(view.top - 0.01), reason: why);
        } else {
          expect(
            shown.bottom,
            lessThanOrEqualTo(view.bottom + 0.01),
            reason: why,
          );
        }
      }
    }

    testWidgets('QA S04-16 AC7 (observation 81): "Not on the map" at 2.0x on '
        '360 x 640 dp: the 100-character name\'s row is taller than the '
        'list; every line of the name, the reason and "Place on map" each '
        'reach the screen by scrolling, the title stays, and nothing '
        'overflows', (tester) async {
      await phone(tester, 2.0);
      final (f, p) = await withUnplaced();
      await setColumns(
        f,
        p.dry.id,
        const PropertiesCompanion(name: Value(longest)),
      );
      await openOverview(tester, f);
      await showNotOnMap(tester);
      expect(tester.takeException(), isNull);
      final list = find.descendant(
        of: find.byKey(const ValueKey('not-on-map-rows')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(find.text(longest), 50, scrollable: list);
      await tester.pumpAndSettle();
      final row = find.byKey(ValueKey('not-on-map-row-${p.dry.id}'));
      final rowHeight = tester.getSize(row).height;
      final nameHeight = tester.getSize(find.text(longest)).height;
      final viewHeight = tester.getSize(list).height;
      final lines = tester
          .renderObject<RenderParagraph>(find.text(longest))
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: longest.length),
          )
          .map((b) => b.top)
          .toSet()
          .length;
      debugPrint(
        'QA round 21, "Not on the map" at 2.0x: row $rowHeight, name '
        '$nameHeight in $lines lines, list $viewHeight, button '
        '${tester.getSize(placeIn(longest))}',
      );
      expect(rowHeight, greaterThan(viewHeight));
      expect(
        tester
            .renderObject<RenderParagraph>(find.text(longest))
            .didExceedMaxLines,
        isFalse,
      );
      await expectEveryLineReaches(
        tester,
        list,
        find.text(longest),
        why: 'name',
      );
      await expectEveryLineReaches(
        tester,
        list,
        find.descendant(of: row, matching: find.text(notPlacedLabel)),
        why: 'reason',
      );
      await expectEveryLineReaches(
        tester,
        list,
        placeIn(longest),
        why: 'button',
      );
      // The title stays above the list.
      expect(
        tester.getRect(find.text(OverviewTexts.notOnMapTitle)).bottom,
        lessThanOrEqualTo(tester.getRect(list).top + 0.01),
      );
      // The other rows too.
      for (final name in ['Creek Place', 'Old Mill']) {
        tester.state<ScrollableState>(list).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(name), 50, scrollable: list);
        await tester.pumpAndSettle();
        await expectEveryLineReaches(tester, list, find.text(name), why: name);
        await expectEveryLineReaches(tester, list, placeIn(name), why: name);
      }
      await tester.scrollUntilVisible(placeIn(longest), 50, scrollable: list);
      await tester.pumpAndSettle();
      await tester.tap(placeIn(longest));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-16 AC7 (observation 81): a marker\'s sheet at 2.0x on '
        '360 x 640 dp: the 100-character name\'s row is taller than the '
        'list; every line of its name, its county and acres, its source and '
        '"Open map" each reach the screen by scrolling, and nothing '
        'overflows', (tester) async {
      await phone(tester, 2.0);
      final (f, a, _, _) = await threeTogether();
      await setColumns(
        f,
        a.id,
        const PropertiesCompanion(name: Value(longest)),
      );
      await openOverview(tester, f);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      expect(tester.takeException(), isNull);
      final list = find.descendant(
        of: find.byKey(const ValueKey('overview-sheet-rows')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(find.text(longest), 50, scrollable: list);
      await tester.pumpAndSettle();
      final row = find.byKey(ValueKey('overview-row-${a.id}'));
      debugPrint(
        'QA round 21, marker sheet at 2.0x: row ${tester.getSize(row)}, name '
        '${tester.getSize(find.text(longest))}, list ${tester.getSize(list)}',
      );
      expect(
        tester.getSize(row).height,
        greaterThan(tester.getSize(list).height),
      );
      final texts = find.descendant(of: row, matching: find.byType(Text));
      final count = texts.evaluate().length;
      for (var i = 0; i < count; i++) {
        await expectEveryLineReaches(tester, list, texts.at(i), why: 'text $i');
      }
      await expectEveryLineReaches(
        tester,
        list,
        openMapIn(longest),
        why: 'button',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-16 AC4, AC5: "Place on map" from the sheet', () {
    testWidgets('QA S04-16 AC4: the sheet stays under "Place on map" while it '
        'shows, and is back with the same rows after it', (tester) async {
      final (f, _) = await withUnplaced();
      await openOverview(tester, f);
      await showNotOnMap(tester);
      await tester.tap(placeIn('Creek Place'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      expect(
        find.byType(NotOnMapSheet, skipOffstage: false),
        findsOneWidget,
        reason: 'the sheet is still open under the screen',
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(notOnMapNames(tester), ['Creek Place', 'Dry Creek', 'Old Mill']);
    });

    testWidgets('QA S04-16 AC5: a property with a boundary and an address '
        'point this version can\'t read reads "Shape can\'t be shown in this '
        'version"; placed through "Place on map", only map_point and the '
        'stamps change, and both unreadable texts stay as stored', (
      tester,
    ) async {
      final (f, p) = await withUnplaced();
      await setColumns(
        f,
        p.dry.id,
        PropertiesCompanion(
          boundary: Value(unreadableBoundaries.first),
          addressPoint: const Value(unreadablePoint),
        ),
      );
      final before = await storedRow(f, p.dry.id);
      await openOverview(tester, f);
      await showNotOnMap(tester);
      expect(reasonOf(tester, 'Dry Creek'), unreadableShapeLabel);
      await tester.tap(placeIn('Dry Creek'));
      await tester.pumpAndSettle();
      final saved = GeoPoint(30.4, -98.1);
      f.surface.camera!.apply(CenterOn(saved, 15));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final after = await storedRow(f, p.dry.id);
      expect(after['boundary'], unreadableBoundaries.first);
      expect(after['address_point'], unreadablePoint);
      expect(after['map_point'], toGeoJson(PointGeometry(saved)));
      final changed = {
        for (final key in before.keys)
          if (before[key] != after[key]) key,
      };
      expect(
        changed.difference({'map_point', 'updated_at', 'updated_by'}),
        isEmpty,
      );
      expect(notOnMapNames(tester), ['Creek Place', 'Old Mill']);
    });

    testWidgets('QA S04-16 AC5: placing a property whose stored point this '
        'version can\'t read replaces only that point; its boundary is '
        'untouched', (tester) async {
      final (f, p) = await withUnplaced();
      final before = await storedRow(f, p.mill.id);
      expect(before['map_point'], unreadablePoint);
      await openOverview(tester, f);
      await showNotOnMap(tester);
      await tester.tap(placeIn('Old Mill'));
      await tester.pumpAndSettle();
      final saved = GeoPoint(31.1, -97.3);
      f.surface.camera!.apply(CenterOn(saved, 15));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final after = await storedRow(f, p.mill.id);
      expect(after['map_point'], toGeoJson(PointGeometry(saved)));
      final changed = {
        for (final key in before.keys)
          if (before[key] != after[key]) key,
      };
      expect(
        changed.difference({'map_point', 'updated_at', 'updated_by'}),
        isEmpty,
      );
      expect(notOnMapNames(tester), ['Creek Place', 'Dry Creek']);
    });

    testWidgets('QA S04-16 AC2: a deleted property with no point isn\'t '
        'counted or listed, and the card goes when the last one left is '
        'deleted', (tester) async {
      final (f, p) = await withUnplaced();
      await setColumns(
        f,
        p.creek.id,
        PropertiesCompanion(deletedAt: Value(DateTime.utc(2026, 12, 5))),
      );
      await openOverview(tester, f);
      expect(find.text("2 properties aren't on the map"), findsOneWidget);
      await showNotOnMap(tester);
      expect(notOnMapNames(tester), ['Dry Creek', 'Old Mill']);
      for (final id in [p.dry.id, p.mill.id]) {
        await setColumns(
          f,
          id,
          PropertiesCompanion(deletedAt: Value(DateTime.utc(2026, 12, 5))),
        );
      }
      await tester.pumpAndSettle();
      expect(notOnMapSheet, findsNothing);
      expect(card, findsNothing);
      expect(overview, findsOneWidget);
      expect(await lastPropertyId(f.app), p.a.id);
      expect(tester.takeException(), isNull);
    });
  });
}
