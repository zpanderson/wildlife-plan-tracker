// S03-28 AC4 to AC6: "Save imagery for offline use" in Property details'
// "Saved imagery" section, with a fake downloader, a fake store and a fake
// network check. No network.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_saver.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFiltersSheet;
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart' show mapLayersButton, openMapTab;
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

AreaGeometry box(double south, double north, double west, double east) =>
    AreaGeometry.ring([
      p(south, west),
      p(south, east),
      p(north, east),
      p(north, west),
    ]);

/// S03-6 AC5's rectangle: 21 tiles from zoom 10 to 16.
final rectangle = box(30.00, 30.01, -98.00, -97.99);

/// About 0.5° square: the plan drops its deepest levels.
final large = box(30.0, 30.5, -98.5, -98.0);

/// A downloader whose progress and end the test gives.
class FakeDownloader implements ImageryDownloader {
  final plans = <ImageryPlan>[];
  void Function(ImageryProgress progress)? _onProgress;
  StopSignal? stop;
  Completer<ImagerySaveResult>? _pending;

  @override
  Future<ImagerySaveResult> save(
    ImageryPlan plan, {
    void Function(ImageryProgress progress)? onProgress,
    StopSignal? stop,
  }) {
    plans.add(plan);
    _onProgress = onProgress;
    this.stop = stop;
    return (_pending = Completer()).future;
  }

  void progress(int done, int total, {int failed = 0, int bytes = 0}) =>
      _onProgress!(
        ImageryProgress(
          done: done,
          total: total,
          failed: failed,
          bytesSaved: bytes,
        ),
      );

  /// Ends the save. [stopped] is the user's "Stop"; [reason] any other
  /// stop (S04-24: since 2026-12-04 the result carries a stop reason).
  void finish({int failed = 0, bool stopped = false, ImagerySaveStop? reason}) {
    final total = plans.last.tileCount;
    _pending!.complete(
      ImagerySaveResult(
        total: total,
        alreadyStored: 0,
        fetched: total - failed,
        failed: failed,
        bytesSaved: 0,
        stopReason: reason ?? (stopped ? ImagerySaveStop.user : null),
      ),
    );
  }
}

class SaveTestApp {
  final app = TestApp();
  final store = FakeSavedImagery(38200000);
  final downloader = FakeDownloader();

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          ...mapOverrides(tiles: FakeTileSource(), savedImagery: store),
          imageryDownloaderProvider.overrideWithValue(downloader),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<Property> property(String name, {AreaGeometry? boundary}) async {
    final property = await app.addProperty(name);
    await app.setLastProperty(property.id);
    if (boundary != null) {
      await app.properties.setBoundary(property.id, boundary);
    }
    return property;
  }
}

Finder get saveButton =>
    find.widgetWithText(FilledButton, 'Save imagery for offline use');
Finder get stopButton => find.widgetWithText(OutlinedButton, 'Stop');

/// "Saved imagery" in the property map's "Layers" (2026-12-21, S09-1, R2:
/// it was on Property details).
Future<void> openDetailsSection(WidgetTester tester) async {
  await openMapTab(tester);
  await tester.tap(mapLayersButton);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Clear saved imagery'),
    200,
    scrollable: find
        .descendant(
          of: find.byType(MapFiltersSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> tapSave(WidgetTester tester) async {
  await tester.ensureVisible(saveButton);
  await tester.pumpAndSettle();
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

/// Saves through the dialog and lets the save start.
Future<void> startSaving(WidgetTester tester) async {
  await tapSave(tester);
  await tester.tap(find.widgetWithText(TextButton, 'Save'));
  await tester.pumpAndSettle();
}

void main() {
  group('S03-28 AC4: "Save imagery for offline use"', () {
    testWidgets('S03-28 AC4: with no boundary it is disabled, with the '
        'helper', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch');
      await t.pump(tester);
      await openDetailsSection(tester);
      expect(saveButton, findsOneWidget);
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);
      expect(
        find.text('Draw the property boundary on the map to save its imagery.'),
        findsOneWidget,
      );
    });

    testWidgets('S03-28 AC4: offline, tapping it says "You\'re offline. '
        'Connect to save imagery." and saves nothing', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      t.app.network.online = false;
      await t.pump(tester);
      await openDetailsSection(tester);
      expect(
        find.text('Draw the property boundary on the map to save its imagery.'),
        findsNothing,
      );
      // 2026-12-21 (S09-1, R2): the section is in the map's "Layers", and
      // the map checks the network for its own banner first.
      t.app.network.checked.clear();
      await tapSave(tester);
      expect(
        find.text("You're offline. Connect to save imagery."),
        findsOneWidget,
      );
      expect(find.text("Save this property's imagery?"), findsNothing);
      expect(t.downloader.plans, isEmpty);
      // The check asked the tile server only.
      expect(t.app.network.checked, [
        Uri.parse('https://basemap.nationalmap.gov/'),
      ]);
    });

    testWidgets("S03-28 AC4: otherwise a dialog gives the plan's tile count; "
        'Cancel saves nothing, Save starts it', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await tapSave(tester);
      expect(find.text("Save this property's imagery?"), findsOneWidget);
      expect(
        find.text(
          'About 21 map tiles. Saving uses your connection, so Wi-Fi is best.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "This property is large, so the most detailed imagery won't be "
          'saved.',
        ),
        findsNothing,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(t.downloader.plans, isEmpty);

      await startSaving(tester);
      expect(t.downloader.plans, hasLength(1));
      final plan = t.downloader.plans.single;
      expect(plan.tileCount, 21);
      expect(plan.layer.id, 'usgs_imagery_only');
      expect(plan.deepestZoom, 16);
    });

    testWidgets('S03-28 AC4: a large property says the most detailed '
        "imagery won't be saved", (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Big Ranch', boundary: large);
      await t.pump(tester);
      await openDetailsSection(tester);
      await tapSave(tester);
      final plan = imageryPlan(large, diskBaseLayers().defaultLayer);
      expect(plan.droppedLevels, isTrue);
      expect(plan.tileCount, greaterThan(999));
      final count = plan.tileCount.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (m) => '${m[1]},',
      );
      expect(
        find.text(
          'About $count map tiles. Saving uses your connection, so Wi-Fi is '
          'best.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "This property is large, so the most detailed imagery won't be "
          'saved.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S03-28 AC4: while it saves, "Saving imagery: 420 of 1,700" '
        'with "Stop", and the saved size updates; at the end "Imagery saved '
        'for offline use", and the size reads as before', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      expect(find.text('Saved imagery: 38.2 MB'), findsOneWidget);
      await startSaving(tester);

      t.downloader.progress(420, 1700, bytes: 1000000);
      await tester.pumpAndSettle();
      expect(find.text('Saving imagery: 420 of 1,700'), findsOneWidget);
      expect(stopButton, findsOneWidget);
      expect(saveButton, findsNothing);
      expect(find.text('Saved imagery: 39.2 MB'), findsOneWidget);
      // Clearing waits until the save is done.
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Clear saved imagery'),
            )
            .onPressed,
        isNull,
      );

      t.store.bytes = 39500000;
      t.downloader.progress(1700, 1700, bytes: 1300000);
      t.downloader.finish();
      await tester.pumpAndSettle();
      expect(find.text('Imagery saved for offline use'), findsOneWidget);
      expect(find.text('Saved imagery: 39.5 MB'), findsOneWidget);
      expect(stopButton, findsNothing);
      expect(saveButton, findsOneWidget);
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    });

    testWidgets('S03-28 AC4: tiles that failed: "Imagery saved, except 12 '
        'tiles that couldn\'t be loaded. Try again later."', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      t.downloader.finish(failed: 12);
      await tester.pumpAndSettle();
      expect(
        find.text(
          "Imagery saved, except 12 tiles that couldn't be loaded. Try again "
          'later.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S03-28 AC4: "Stop" asks the save to stop; it ends with no '
        'message', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      t.downloader.progress(5, 21);
      await tester.pumpAndSettle();
      await tester.tap(stopButton);
      await tester.pumpAndSettle();
      expect(t.downloader.stop!.stopped, isTrue);
      t.downloader.finish(stopped: true);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(saveButton, findsOneWidget);
    });

    testWidgets("S03-28 AC4: S03-8 AC8's banner now reads \"You're offline. "
        "Imagery you've viewed or saved still shows, …\"", (tester) async {
      final t = SaveTestApp();
      await t.property('Home Ranch');
      t.app.network.online = false;
      await t.pump(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Map'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          "You're offline. Imagery you've viewed or saved still shows, and "
          'other areas stay blank until you reconnect. Your map features and '
          'GPS still work.',
        ),
        findsOneWidget,
      );
      expect(offlineBannerText, startsWith("You're offline. Imagery you've"));
    });
  });

  group('S03-28 AC5: it outlives the screen', () {
    testWidgets('S03-28 AC5: leaving Property details, it carries on, and '
        'the section shows its progress again when reopened; its message '
        'shows then', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      t.downloader.progress(3, 21);
      await tester.pumpAndSettle();

      // Back to Home.
      // S09-1 (R2): "Saved imagery" is in "Layers"; this closes it.
      Navigator.of(tester.element(find.byType(MapFiltersSheet))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(MapFiltersSheet), findsNothing);
      t.downloader.progress(10, 21);
      await tester.pumpAndSettle();
      expect(t.downloader.stop!.stopped, isFalse);

      await openDetailsSection(tester);
      expect(find.text('Saving imagery: 10 of 21'), findsOneWidget);
      expect(stopButton, findsOneWidget);

      // S09-1 (R2): "Saved imagery" is in "Layers"; this closes it.
      Navigator.of(tester.element(find.byType(MapFiltersSheet))).pop();
      await tester.pumpAndSettle();
      t.downloader.finish();
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      expect(find.text('Imagery saved for offline use'), findsOneWidget);
      expect(saveButton, findsOneWidget);
    });

    testWidgets('S03-28 AC5: closing the app stops it before its next '
        'request', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      await t.property('Home Ranch', boundary: rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      final stop = t.downloader.stop!;
      expect(stop.stopped, isFalse);
      await tester.pumpWidget(const SizedBox());
      expect(stop.stopped, isTrue);
      t.downloader.finish(stopped: true);
      await tester.pump();
    });

    testWidgets("S03-28 AC5: another property's section offers no second "
        'save while one runs (one store, one save)', (tester) async {
      useScreenSize(tester);
      final t = SaveTestApp();
      final home = await t.property('Home Ranch', boundary: rectangle);
      final other = await t.app.addProperty('Bar Q');
      await t.app.properties.setBoundary(other.id, rectangle);
      await t.pump(tester);
      await openDetailsSection(tester);
      await startSaving(tester);
      // S09-1 (R2): "Saved imagery" is in "Layers"; this closes it.
      Navigator.of(tester.element(find.byType(MapFiltersSheet))).pop();
      await tester.pumpAndSettle();

      await t.app.setLastProperty(other.id);
      await tester.pumpAndSettle();
      await openDetailsSection(tester);
      expect(find.textContaining('Saving imagery:'), findsNothing);
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);
      expect(home.id, isNot(other.id));
    });
  });

  group('S03-28 AC6: guidelines', () {
    for (final brightness in Brightness.values) {
      for (final saving in [false, true]) {
        testWidgets('S03-28 AC6: the section ${saving ? 'while saving ' : ''}'
            'passes the tap-target and contrast guidelines '
            '(${brightness.name})', (tester) async {
          useScreenSize(tester);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final handle = tester.ensureSemantics();
          final t = SaveTestApp();
          await t.property('Home Ranch', boundary: rectangle);
          await t.pump(tester);
          await openDetailsSection(tester);
          if (saving) {
            await startSaving(tester);
            t.downloader.progress(420, 1700, bytes: 1000000);
            await tester.pumpAndSettle();
            expect(stopButton, findsOneWidget);
          }
          await revealHalfHiddenRow(tester);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        });
      }
    }

    for (final saving in [false, true]) {
      testWidgets('S03-28 AC4 AC6: on a 320 dp phone at 2.0x text, the '
          'section ${saving ? 'while saving ' : ''}fits: nothing overflows '
          'and its buttons are whole', (tester) async {
        useScreenSize(tester, width: 320, height: 568);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final t = SaveTestApp();
        await t.property('Home Ranch', boundary: saving ? rectangle : null);
        await t.pump(tester);
        await openDetailsSection(tester);
        if (saving) {
          await startSaving(tester);
          t.downloader.progress(420, 1700);
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        final buttons = saving
            ? [
                stopButton,
                find.widgetWithText(OutlinedButton, 'Clear saved imagery'),
              ]
            : [
                saveButton,
                find.widgetWithText(OutlinedButton, 'Clear saved imagery'),
              ];
        for (final button in buttons) {
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          final rect = tester.getRect(button);
          expect(rect.height, greaterThanOrEqualTo(48));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(320));
        }
        if (!saving) {
          expect(
            find.text(
              'Draw the property boundary on the map to save its imagery.',
            ),
            findsOneWidget,
          );
        }
      });
    }
  });
}
