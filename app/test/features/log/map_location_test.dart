// S03-10 AC8 to AC10: "Location on map" on the entry form and the Entry
// screen, and "Choose locations on the map".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/feature_badge.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/features/log/map_location_picker.dart';

import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';

Finder get locationField => find.byKey(const ValueKey('location-on-map'));

Finder fieldText(String text) =>
    find.descendant(of: locationField, matching: find.text(text));

Finder pickerRow(String id) => find.byKey(ValueKey('picker-feature-$id'));

/// Scrolls the form to "Location on map" and taps it.
Future<void> openPicker(WidgetTester tester) async {
  await tester.ensureVisible(locationField);
  await tester.pumpAndSettle();
  await tester.tap(locationField);
  await tester.pumpAndSettle();
}

Future<void> tapDone(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, LocationOnMapTexts.done));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, 'Save'));
  await tester.pumpAndSettle();
}

bool checked(WidgetTester tester, String id) =>
    tester.widget<CheckboxListTile>(pickerRow(id)).value!;

/// "Home Ranch", current, with a plan from 2025 of feeders (Supplemental
/// food) and brush (Habitat control).
Future<(FeatureTestApp, Property, List<PlannedPractice>)> ranch() async {
  final map = FeatureTestApp();
  final property = await map.property('Home Ranch');
  final (_, practices) = await map.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [
      practiceFields('Fill feeders', Activity.supplementalFood),
      practiceFields('Brush management', Activity.habitatControl),
    ],
  );
  return (map, property, practices);
}

void main() {
  group('S03-10 AC8: "Location on map" when logging', () {
    testWidgets('S03-10 AC8: the field reads "None"; the picker lists the '
        "entry's activity first, then \"Other features\", each sorted by name "
        'ignoring case, each a checkbox with its icon and colour; deleted '
        'features aren\'t listed', (tester) async {
      final (map, property, practices) = await ranch();
      final f2 = await map.feeder(property.id, 'feeder 2');
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final gate = await map.add(
        property.id,
        'Gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final plot = await map.add(
        property.id,
        'Big plot',
        rectangle,
        type: MapFeatureType.brushTreatment,
        activity: Activity.habitatControl,
      );
      final gone = await map.feeder(property.id, 'Feeder 0');
      await map.features.softDelete(gone.id);
      final other = await map.app.addProperty('Other Ranch');
      final theirs = await map.feeder(other.id, 'Their feeder');
      await map.pump(tester);

      await pushTo(tester, AppRoutes.logPractice(practices.first.practiceKey));
      await tester.ensureVisible(locationField);
      expect(fieldText(LocationOnMapTexts.field), findsOneWidget);
      expect(fieldText('None'), findsOneWidget);

      await openPicker(tester);
      expect(appBarText('Choose locations on the map'), findsOneWidget);
      final headers = [
        find.text('Supplemental food'),
        find.text('Other features'),
      ];
      for (final header in headers) {
        expect(header, findsOneWidget);
      }
      final order = [f1.id, f2.id, plot.id, gate.id];
      final tops = [
        for (final id in order) tester.getTopLeft(pickerRow(id)).dy,
      ];
      expect([...tops]..sort(), tops);
      expect(
        tester.getTopLeft(headers[0]).dy,
        lessThan(tester.getTopLeft(pickerRow(f1.id)).dy),
      );
      expect(
        tester.getTopLeft(headers[1]).dy,
        lessThan(tester.getTopLeft(pickerRow(plot.id)).dy),
      );
      expect(
        tester.getTopLeft(headers[1]).dy,
        greaterThan(tester.getTopLeft(pickerRow(f2.id)).dy),
      );
      expect(pickerRow(gone.id), findsNothing);
      expect(pickerRow(theirs.id), findsNothing);
      expect(find.text('Deleted'), findsNothing);
      for (final id in order) {
        expect(checked(tester, id), isFalse);
      }
      final gateBadge = tester.widget<FeatureBadge>(
        find.descendant(
          of: pickerRow(gate.id),
          matching: find.byType(FeatureBadge),
        ),
      );
      // S04-6 AC6: the badge draws the picture of the feature's symbol.
      expect(gateBadge.picture, defaultPictureOf(MapSymbol.gate));
      expect(gateBadge.activity, isNull);
      final plotBadge = tester.widget<FeatureBadge>(
        find.descendant(
          of: pickerRow(plot.id),
          matching: find.byType(FeatureBadge),
        ),
      );
      expect(plotBadge.picture, defaultPictureOf(MapSymbol.brushTreatment));
      expect(plotBadge.activity, Activity.habitatControl);
    });

    testWidgets('S03-10 AC8: "Done" returns the choice; Save writes the '
        'entry and its links', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f2 = await map.feeder(property.id, 'Feeder 2');
      final f3 = await map.feeder(property.id, 'Feeder 3');
      await map.pump(tester);

      await pushTo(tester, AppRoutes.logPractice(practices.first.practiceKey));
      await openPicker(tester);
      await tester.tap(pickerRow(f2.id));
      await tester.tap(pickerRow(f1.id));
      await tester.pump();
      expect(checked(tester, f1.id), isTrue);
      await tapDone(tester);
      expect(fieldText('Feeder 1 and Feeder 2'), findsOneWidget);

      await openPicker(tester);
      expect(checked(tester, f1.id), isTrue);
      expect(checked(tester, f2.id), isTrue);
      await tester.tap(pickerRow(f3.id));
      await tapDone(tester);
      expect(fieldText('Feeder 1, Feeder 2 and 1 more'), findsOneWidget);
      // Nothing is written before Save.
      expect(await map.db.select(map.db.entryFeatures).get(), isEmpty);

      await save(tester);
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(await map.linked(entry.id), {f1.id, f2.id, f3.id});
    });

    testWidgets('S03-10 AC8: "Clear all" unchecks everything; leaving '
        'without "Done" keeps the earlier choice', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f2 = await map.feeder(property.id, 'Feeder 2');
      await map.pump(tester);

      await pushTo(
        tester,
        AppRoutes.logPractice(practices.first.practiceKey, mapFeatureId: f1.id),
      );
      await tester.ensureVisible(locationField);
      expect(fieldText('Feeder 1'), findsOneWidget);

      await openPicker(tester);
      await tester.tap(pickerRow(f2.id));
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Clear all'));
      await tester.pump();
      expect(checked(tester, f1.id), isFalse);
      expect(checked(tester, f2.id), isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(fieldText('Feeder 1'), findsOneWidget);

      await openPicker(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Clear all'));
      await tapDone(tester);
      expect(fieldText('None'), findsOneWidget);
      await save(tester);
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(await map.linked(entry.id), isEmpty);
    });

    testWidgets("S03-10 AC8: unplanned work's picker follows the form's "
        'activity', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final plot = await map.add(
        property.id,
        'Big plot',
        rectangle,
        type: MapFeatureType.brushTreatment,
        activity: Activity.habitatControl,
      );
      await map.pump(tester);

      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.habitatControl));
      await openPicker(tester);
      expect(
        tester.getTopLeft(pickerRow(plot.id)).dy,
        lessThan(tester.getTopLeft(pickerRow(feeder.id)).dy),
      );
      expect(find.text('Habitat control'), findsOneWidget);
    });

    testWidgets('S03-10 AC8: a feature id that isn\'t one of the property\'s '
        'is never written (Q110)', (tester) async {
      final (map, property, practices) = await ranch();
      final other = await map.app.addProperty('Other Ranch');
      final theirs = await map.feeder(other.id, 'Their feeder');
      await map.pump(tester);

      await pushTo(
        tester,
        AppRoutes.logPractice(
          practices.first.practiceKey,
          mapFeatureId: theirs.id,
        ),
      );
      await tester.ensureVisible(locationField);
      expect(fieldText('None'), findsOneWidget);
      await save(tester);
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(await map.linked(entry.id), isEmpty);
      expect(entry.propertyId, property.id);
    });
  });

  group('S03-10 AC8: "Location on map" when editing (S02-14 AC3)', () {
    testWidgets('S03-10 AC8: a deleted linked feature is listed last under '
        '"Deleted" as "Feeder 4 (deleted)", checked; unchecking it removes '
        'the link on Save, which is recorded and keeps the entry\'s '
        'updated_at', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f4 = await map.feeder(property.id, 'Feeder 4');
      final gate = await map.add(
        property.id,
        'Gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [f1.id, f4.id]);
      await map.features.softDelete(f4.id);
      map.app.now = map.app.now.add(const Duration(hours: 1));
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await tester.ensureVisible(locationField);
      expect(fieldText('Feeder 1 and Feeder 4 (deleted)'), findsOneWidget);

      await openPicker(tester);
      expect(find.text('Deleted'), findsOneWidget);
      expect(find.text('Feeder 4 (deleted)'), findsOneWidget);
      expect(checked(tester, f4.id), isTrue);
      expect(checked(tester, f1.id), isTrue);
      expect(checked(tester, gate.id), isFalse);
      expect(
        tester.getTopLeft(pickerRow(f4.id)).dy,
        greaterThan(tester.getTopLeft(pickerRow(gate.id)).dy),
      );
      await tester.tap(pickerRow(f4.id));
      await tester.pump();
      // Unchecked, it stays listed until "Done".
      expect(pickerRow(f4.id), findsOneWidget);
      expect(checked(tester, f4.id), isFalse);
      await tapDone(tester);
      expect(fieldText('Feeder 1'), findsOneWidget);

      await save(tester);
      expect(find.text(EntryTexts.updated), findsOneWidget);
      expect(await map.linked(entry.id), {f1.id});
      final stored = (await map.db.select(map.db.logEntries).get()).single;
      expect(stored.updatedAt, entry.updatedAt);
      final changes = await ChangeRecorder(map.db).changesFor(
        'entry_features',
        EntryFeatureRepository.linkId(entry.id, f4.id),
      );
      expect(changes.last.field, 'deleted_at');
      expect(changes.last.newValue, isNotNull);
      expect(find.text('Location on map: Feeder 1'), findsOneWidget);
    });

    testWidgets('S03-10 AC8: an unchanged edit still says nothing (S02-14 '
        'AC5), and linking a feature alone is "Entry updated"', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.text(EntryTexts.updated), findsNothing);

      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await openPicker(tester);
      await tester.tap(pickerRow(f1.id));
      await tapDone(tester);
      await save(tester);
      expect(find.text(EntryTexts.updated), findsOneWidget);
      expect(await map.linked(entry.id), {f1.id});
      final stored = (await map.db.select(map.db.logEntries).get()).single;
      expect(stored.updatedAt, entry.updatedAt);
    });
  });

  group('S03-10 AC9: the Entry screen', () {
    testWidgets('S03-10 AC9: an entry with no features shows no "Location on '
        'map"', (tester) async {
      final (map, property, practices) = await ranch();
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.textContaining('Location on map'), findsNothing);
    });

    testWidgets('S03-10 AC9: two features read "Feeder 1 and Feeder 2"', (
      tester,
    ) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f2 = await map.feeder(property.id, 'Feeder 2');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [f2.id, f1.id]);
      await map.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(
        find.text('Location on map: Feeder 1 and Feeder 2'),
        findsOneWidget,
      );
    });
  });

  group('S03-10 AC10: accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('S03-10 AC10: the location picker with sample data passes '
          'the guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (map, property, practices) = await ranch();
        final features = [
          await map.feeder(property.id, 'Feeder 1'),
          await map.feeder(property.id, 'Feeder 2'),
          await map.add(
            property.id,
            'Gate',
            PointGeometry(gp(30.75, -98.67)),
            type: MapFeatureType.gate,
          ),
          await map.add(
            property.id,
            'Big plot',
            rectangle,
            type: MapFeatureType.brushTreatment,
            activity: Activity.habitatControl,
          ),
          await map.add(
            property.id,
            'Spotlight route',
            route,
            activity: Activity.census,
          ),
        ];
        final gone = await map.feeder(property.id, 'Feeder 4');
        final entry = await map.app.logWork(
          propertyId: property.id,
          practice: practices.first,
          date: DateTime.utc(2026, 7, 1),
        );
        await map.links.setFeatures(entry.id, [features.first.id, gone.id]);
        await map.features.softDelete(gone.id);
        await map.pump(tester);

        await pushTo(tester, AppRoutes.editEntry(entry.id));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await openPicker(tester);
        expect(find.text('Feeder 4 (deleted)'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}
