// QA, S04-9 AC5 to AC8 and AC10: what the developer's widget tests leave
// open: another property's feature form opened by route, the moving point,
// a change while the form is open, the spoken "Current" and "Road, 1 of 3"
// in "Suggested", a symbol or property that isn't there, the guidelines on
// every screenful at 320 dp and 2.0x, and the map links that reuse the Map
// tab's `OpensForProperty` (the developer's flag).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show NotFoundScreen;
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_icons.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_icons_screen.dart';

import '../../core/data/data_test_helpers.dart' show TestData;
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'feature_sheet_test.dart' show openFeature, sheet, tapSheetButton;
import 'map_icons_screen_test.dart'
    show
        barrel,
        defaultOf,
        iconRow,
        itemPictures,
        openMapIcons,
        openPicker,
        pictureTile,
        pumpApp,
        scenePicture,
        scrollTo,
        silo,
        storedPictures,
        symbolsOf,
        twoRanches,
        typeField;

/// Checks the three guidelines on every screenful of the screen's list,
/// top to bottom, with no tile cut by the top of the list (a cut tile's
/// text would be measured against the app bar). The list moves with
/// `jumpTo`, not a drag, so a small move isn't lost to the touch slop.
/// Returns the screenfuls checked.
Future<int> everyScreenful(WidgetTester tester) async {
  final scrollable = find
      .descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      )
      .first;
  ScrollPosition position() =>
      tester.state<ScrollableState>(scrollable).position;
  var pages = 0;
  while (true) {
    // At the end, the last screenful is checked once, even if a tile cut
    // by the top moves it back.
    final last = position().pixels >= position().maxScrollExtent;
    final viewTop = tester.getRect(scrollable).top;
    for (final element in find.byType(ListTile).evaluate()) {
      final box = element.renderObject! as RenderBox;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top < viewTop - 0.5 && top + box.size.height > viewTop + 0.5) {
        position().jumpTo(position().pixels - (viewTop - top));
        await tester.pumpAndSettle();
        break;
      }
    }
    for (final element in find.byType(ListTile).evaluate()) {
      final box = element.renderObject! as RenderBox;
      final top = box.localToGlobal(Offset.zero).dy;
      expect(
        top >= viewTop - 0.5 || top + box.size.height <= viewTop + 0.5,
        isTrue,
        reason: 'a tile is cut by the top on page $pages',
      );
    }
    expect(tester.takeException(), isNull, reason: 'page $pages');
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    pages++;
    final at = position().pixels;
    if (last || at >= position().maxScrollExtent) break;
    position().jumpTo(
      (at + 400).clamp(position().minScrollExtent, position().maxScrollExtent),
    );
    await tester.pumpAndSettle();
    expect(pages, lessThan(100), reason: 'the list ends');
  }
  return pages;
}

void main() {
  group('QA S04-9 AC5: drawing', () {
    testWidgets("QA S04-9 AC5: the edit form's route for B's feeder, opened "
        "while A is current, draws B's icons, not A's; A's draws A's", (
      tester,
    ) async {
      final (f, a, b) = await twoRanches();
      await pumpApp(tester, f);
      expect(appBarText(a.property.name), findsOneWidget);
      for (final (feature, feeder) in [
        (b.feeder, defaultOf(MapSymbol.feeder)),
        (a.feeder, barrel),
        (b.trap, defaultOf(MapSymbol.feeder)),
      ]) {
        await pushTo(tester, AppRoutes.editMapFeature(feature));
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        expect(itemPictures(tester, typeField)[MapFeatureType.feeder], feeder);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets("QA S04-9 AC5: the form's Type list follows a change made "
        'while it is open', (tester) async {
      final (f, a, _) = await twoRanches();
      await pumpApp(tester, f);
      await pushTo(tester, AppRoutes.editMapFeature(a.feeder));
      expect(itemPictures(tester, typeField)[MapFeatureType.feeder], barrel);
      await symbolsOf(f).setPicture(a.property.id, MapSymbol.feeder, silo);
      await tester.pumpAndSettle();
      expect(itemPictures(tester, typeField)[MapFeatureType.feeder], silo);
      await symbolsOf(f).setPicture(a.property.id, MapSymbol.feeder, null);
      await tester.pumpAndSettle();
      expect(
        itemPictures(tester, typeField)[MapFeatureType.feeder],
        defaultOf(MapSymbol.feeder),
      );
    });

    testWidgets('QA S04-9 AC5: the point "Move" drags draws the property\'s '
        'own picture (movingScenePoint gets the map\'s choices)', (
      tester,
    ) async {
      final (f, a, _) = await twoRanches();
      await pumpApp(tester, f);
      await openMapTab(tester);
      await openFeature(tester, f, a.feeder);
      await tapSheetButton(tester, FeatureSheetTexts.move);
      final moving = f.surface.scene.points.singleWhere(
        (p) => p.featureId == a.feeder,
      );
      expect(moving.draggable, isTrue);
      expect(moving.picture.id, barrel);
    });
  });

  group('QA S04-9 AC6, AC7: routes', () {
    testWidgets("QA S04-9 AC7: a symbol this build doesn't have opens Not "
        'found', (tester) async {
      final (f, a, _) = await twoRanches();
      await pumpApp(tester, f);
      await pushTo(tester, '${AppRoutes.mapIcons(a.property.id)}/windmill');
      expect(find.byType(NotFoundScreen), findsOneWidget);
      expect(find.byType(MapIconPickerScreen), findsNothing);
    });

    testWidgets('QA S04-9 AC6, AC2: a deleted property\'s list says it no '
        'longer exists; its picker refuses the write and stays', (
      tester,
    ) async {
      final (f, _, b) = await twoRanches();
      final data = TestData(f.app.db);
      await data.writer.softDelete(
        f.app.db.properties,
        b.property.id,
        data.stamps.stamp,
      );
      await pumpApp(tester, f);
      await openMapIcons(tester, b.property.id);
      expect(find.text(MapIconsTexts.propertyMissing), findsOneWidget);
      expect(iconRow(MapSymbol.feeder), findsNothing);

      await pushTo(
        tester,
        AppRoutes.mapIconPicker(b.property.id, MapSymbol.feeder),
      );
      await tester.tap(pictureTile(silo));
      await tester.pumpAndSettle();
      expect(find.text(MapIconsTexts.saveFailed), findsOneWidget);
      expect(find.byType(MapIconPickerScreen), findsOneWidget);
      expect(await storedPictures(f, b.property.id), isEmpty);
    });
  });

  group('QA S04-9 AC7, AC10: spoken labels', () {
    testWidgets('QA S04-9 AC7, AC10: the current tile says "Current" and is '
        'selected; no other tile does; "Suggested" reads Q175\'s places '
        '("Road, 1 of 3", "Road, 3 of 3", "Road, 2 of 3")', (tester) async {
      final semantics = tester.ensureSemantics();
      final (f, a, _) = await twoRanches();
      await pumpApp(tester, f);
      await openMapIcons(tester, a.property.id);
      await openPicker(tester, MapSymbol.feeder);
      final current = tester.getSemantics(pictureTile(barrel));
      expect(current.label, contains(MapIconsTexts.current));
      expect(current, isSemantics(isSelected: true, isButton: true));
      final defaultTile = tester.getSemantics(
        pictureTile(defaultOf(MapSymbol.feeder)),
      );
      expect(defaultTile.label, isNot(contains(MapIconsTexts.current)));
      expect(defaultTile.label, contains(MapIconsTexts.defaultPicture));
      expect(defaultTile, isSemantics(isSelected: false));
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openPicker(tester, MapSymbol.road);
      final suggested = [
        for (final p in mapIconChoices(MapSymbol.road).suggested) p.id,
      ];
      expect(suggested, containsAllInOrder(['game-icons:road', 'mdi:road']));
      // The default, Road's own, is current and says so.
      expect(
        tester.getSemantics(pictureTile('game-icons:road')).label,
        contains(MapIconsTexts.current),
      );
      for (final (id, spoken) in [
        ('game-icons:road', 'Road, 1 of 3'),
        ('mdi:road-variant', 'Road, 3 of 3'),
        ('mdi:road', 'Road, 2 of 3'),
      ]) {
        await scrollTo(tester, pictureTile(id));
        expect(
          tester.getSemantics(pictureTile(id)).label,
          startsWith(spoken),
          reason: id,
        );
      }
      semantics.dispose();
    });
  });

  group('QA S04-9 AC10: every screenful at 320 dp with 2.0x text', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S04-9 AC10 (${brightness.name}): the list and the '
          "feeder's picker meet the three guidelines on every screenful", (
        tester,
      ) async {
        final fonts = materialFonts();
        if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
        await tester.runAsync(() => loadRoboto(fonts));
        tester.view.physicalSize = const Size(320, 640) * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        final (f, a, _) = await twoRanches();
        await pumpApp(tester, f);
        await openMapIcons(tester, a.property.id);
        expect(await everyScreenful(tester), greaterThan(3));
        tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(ListView).last,
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        await openPicker(tester, MapSymbol.feeder);
        expect(await everyScreenful(tester), greaterThan(10));
        semantics.dispose();
      });
    }
  });

  group("QA S04-9: the developer's OpensForProperty flag", () {
    testWidgets('QA S04-9: the real map links reuse the Map tab\'s '
        'OpensForProperty after a switch and still show the linked '
        'property, because each names the property that is current', (
      tester,
    ) async {
      final (f, a, b) = await twoRanches();
      final (_, practicesA) = await f.app.addPlan(
        a.property.id,
        practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
      );
      final (_, practicesB) = await f.app.addPlan(
        b.property.id,
        practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
      );
      final entryA = await f.app.logWork(
        propertyId: a.property.id,
        practice: practicesA.single,
        date: DateTime.utc(2026, 7, 1),
      );
      final entryB = await f.app.logWork(
        propertyId: b.property.id,
        practice: practicesB.single,
        date: DateTime.utc(2026, 7, 1),
      );
      await f.links.setFeatures(entryA.id, [a.feeder]);
      await f.links.setFeatures(entryB.id, [b.feeder]);
      await pumpApp(tester, f);

      Future<void> followEntryLink(String entryId) async {
        await pushTo(tester, AppRoutes.entry(entryId));
        await tester.tap(find.text('Location on map: Feeder 1'));
        await tester.pumpAndSettle();
      }

      // A's entry: the Map tab opens on A's link (its OpensForProperty).
      await followEntryLink(entryA.id);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(sheet, findsOneWidget);
      expect(scenePicture(f, a.feeder), barrel);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      // B made current by a notification's link, then B's entry's link.
      await goTo(tester, '/home?propertyId=${b.property.id}');
      expect(appBarText('Bar B'), findsOneWidget);
      await followEntryLink(entryB.id);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(sheet, findsOneWidget);
      expect(scenePicture(f, b.feeder), defaultOf(MapSymbol.feeder));
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      // Back to A the same way.
      await goTo(tester, '/home?propertyId=${a.property.id}');
      await followEntryLink(entryA.id);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(sheet, findsOneWidget);
      expect(scenePicture(f, a.feeder), barrel);
    });
  });
}
