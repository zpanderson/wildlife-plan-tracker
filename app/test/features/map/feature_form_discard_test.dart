// S04-22 AC2, AC5 and AC7 on the feature form (D31): "Discard changes?"
// through S04-19's guard, new or editing a feature, with a snapshot of its
// name, type, activity, what it is used for and notes. The form is opened by its
// routes, over Home.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_practice_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/schedule_helpers.dart' show pushTo;
import '../../support/test_app.dart';
import '../../support/used_for_helpers.dart';
import 'add_point_test.dart'
    show
        PointTestApp,
        activityField,
        choose,
        nameField,
        notesField,
        p,
        selectedText,
        typeField;

Finder get form => find.byType(FeatureFormScreen);

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

/// "Rocking R" (current) with a plan of Brush management (Habitat control)
/// and Feeders and Hand feeding (Supplemental food), and "Feeder 4" on it:
/// a feeder for Supplemental food, its practice Feeders, with notes.
Future<(PointTestApp, Property, StoredMapFeature)> feederOnPlan() async {
  final map = PointTestApp();
  final property = await map.property('Rocking R');
  final (_, practices) = await map.app.addPlan(
    property.id,
    practices: [
      practiceFields('Brush management', Activity.habitatControl),
      practiceFields('Feeders', Activity.supplementalFood),
      practiceFields('Hand feeding', Activity.supplementalFood),
    ],
  );
  final stored = await map.features.add(
    property.id,
    MapFeatureFields(
      type: MapFeatureType.feeder,
      name: 'Feeder 4',
      activity: Activity.supplementalFood,
      notes: 'North pasture',
      geometry: toGeoJson(PointGeometry(p(30.76, -98.69))),
    ),
  );
  await FeaturePracticeRepository(
    map.app.db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  ).setPractices(property.id, stored.id, {practices[1].practiceKey});
  return (map, property, stored);
}

/// Opens the form for a new point on [property], over Home.
Future<void> openNew(
  WidgetTester tester,
  PointTestApp map,
  Property property,
) async {
  await map.pump(tester);
  await pushTo(
    tester,
    AppRoutes.newMapFeature(
      property.id,
      geometry: toGeoJson(PointGeometry(p(30.75, -98.68))),
    ),
  );
  expect(appBarText('New point'), findsOneWidget);
}

/// Opens the form of the stored [feature], over Home.
Future<void> openEdit(
  WidgetTester tester,
  PointTestApp map,
  StoredMapFeature feature,
) async {
  await map.pump(tester);
  await pushTo(tester, AppRoutes.editMapFeature(feature.id));
  expect(appBarText('Edit feature'), findsOneWidget);
}

Future<void> typeIn(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pump();
}

String textOf(WidgetTester tester, Finder field) => tester
    .widget<TextField>(
      find.descendant(of: field, matching: find.byType(TextField)),
    )
    .controller!
    .text;

/// Opens [field]'s menu and picks [item], scrolling the menu to it first
/// (the menu opens at the chosen item, and an item above it can be out of
/// view).
Future<void> chooseScrolled(
  WidgetTester tester,
  Finder field,
  String item,
) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(item).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Future<void> tapSave(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, FeatureFormTexts.save));
  await tester.pumpAndSettle();
}

void main() {
  group('S04-22 AC2: opened and closed with nothing changed, no dialog', () {
    for (final (name, back) in backs) {
      testWidgets('S04-22 AC2: a new point, then $name', (tester) async {
        final (map, property, _) = await feederOnPlan();
        await openNew(tester, map, property);
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(form, findsNothing);
      });

      testWidgets('S04-22 AC2: editing a feature with every input filled in, '
          'then $name', (tester) async {
        final (map, _, feeder) = await feederOnPlan();
        await openEdit(tester, map, feeder);
        expect(textOf(tester, nameField), 'Feeder 4');
        expect(usedForText(tester), 'Feeders');
        expect(textOf(tester, notesField), 'North pasture');
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(form, findsNothing);
      });
    }
  });

  group('S04-22 AC2: every input is in the snapshot', () {
    final changes = <(String, Future<void> Function(WidgetTester))>[
      ('the name', (t) => typeIn(t, nameField, 'Feeder 5')),
      ('the type', (t) => choose(t, typeField, 'Water source')),
      ('the activity', (t) => choose(t, activityField(), 'Habitat control')),
      ('what it is used for', (t) => tapUsedFor(t, ['Hand feeding'])),
      ('the notes', (t) => typeIn(t, notesField, 'South pasture')),
    ];
    for (final (name, change) in changes) {
      testWidgets('S04-22 AC2: editing a feature, $name is a change; '
          '"Discard" leaves the database as it was', (tester) async {
        final (map, _, feeder) = await feederOnPlan();
        await openEdit(tester, map, feeder);
        final before = await databaseRows(map.app.db);
        await change(tester);
        expect(hasChanges(tester), isTrue);
        await systemBackSettled(tester);
        await discardChanges(tester);
        expect(form, findsNothing);
        expect(await databaseRows(map.app.db), before);
      });
    }

    testWidgets('S04-22 AC2: on a new point, choosing a type (which fills in '
        'the name and activity) is a change', (tester) async {
      final (map, property, _) = await feederOnPlan();
      await openNew(tester, map, property);
      await choose(tester, typeField, 'Feeder');
      expect(textOf(tester, nameField), isNotEmpty);
      expect(hasChanges(tester), isTrue);
      await appBarBackSettled(tester);
      await discardChanges(tester);
      expect(form, findsNothing);
      expect(await map.stored(), hasLength(1));
    });
  });

  group('S04-22 AC5: the feature form', () {
    testWidgets('S04-22 AC5: typing and deleting the same text, and choosing '
        'a value and the first one again, shows no dialog', (tester) async {
      final (map, _, feeder) = await feederOnPlan();
      await openEdit(tester, map, feeder);
      await typeIn(tester, nameField, 'Feeder 45');
      expect(hasChanges(tester), isTrue);
      await typeIn(tester, nameField, 'Feeder 4');
      await typeIn(tester, notesField, '');
      await typeIn(tester, notesField, 'North pasture');
      await tapUsedFor(tester, ['Hand feeding']);
      await tapUsedFor(tester, ['Hand feeding']);
      await choose(tester, typeField, 'Water source');
      await chooseScrolled(tester, typeField, 'Feeder');
      expect(selectedText(tester, typeField), 'Feeder');
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(form, findsNothing);
    });

    for (final (name, back) in backs) {
      testWidgets('S04-22 AC5: with a change, $name asks; "Keep editing" '
          'keeps every value; "Discard" closes the form and the database is '
          'unchanged', (tester) async {
        final (map, _, feeder) = await feederOnPlan();
        await openEdit(tester, map, feeder);
        final before = await databaseRows(map.app.db);
        await typeIn(tester, nameField, 'Feeder 5');
        await tapUsedFor(tester, ['Hand feeding']);
        await typeIn(tester, notesField, 'South pasture');

        await back(tester);
        expect(discardChangesDialog, findsOneWidget);
        await keepEditing(tester);
        expect(form, findsOneWidget);
        expect(textOf(tester, nameField), 'Feeder 5');
        expect(selectedText(tester, typeField), 'Feeder');
        expect(selectedText(tester, activityField()), 'Supplemental food');
        expect(usedForText(tester), 'Feeders, Hand feeding');
        expect(textOf(tester, notesField), 'South pasture');

        await back(tester);
        await discardChanges(tester);
        expect(form, findsNothing);
        expect(await databaseRows(map.app.db), before);
        expect(hasChanges(tester), isFalse);
      });
    }
  });

  group('S04-22 AC7: Save', () {
    testWidgets('S04-22 AC7: when Save fails, the form stays open with its '
        'values ("The feature couldn\'t be saved.") and still asks on Back', (
      tester,
    ) async {
      final (map, _, feeder) = await feederOnPlan();
      await openEdit(tester, map, feeder);
      final before = await databaseRows(map.app.db);
      await refuseWrites(map.app.db, 'map_features');
      await typeIn(tester, nameField, 'Feeder 5');
      await tapSave(tester);
      expect(find.text(FeatureFormTexts.saveFailed), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing, reason: 'Save never asks');
      expect(form, findsOneWidget);
      expect(textOf(tester, nameField), 'Feeder 5');
      expect(hasChanges(tester), isTrue);

      await systemBackSettled(tester);
      await discardChanges(tester);
      expect(form, findsNothing);
      expect(await databaseRows(map.app.db), before);
    });

    testWidgets('S04-22 AC7: Save never asks: a new point saves and closes '
        'with no dialog, and isn\'t registered', (tester) async {
      final (map, property, _) = await feederOnPlan();
      await openNew(tester, map, property);
      await choose(tester, typeField, 'Feeder');
      await typeIn(tester, nameField, 'Feeder 9');
      await tapSave(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(form, findsNothing);
      expect(hasChanges(tester), isFalse);
      expect([
        for (final f in await map.stored()) f.name,
      ], unorderedEquals(['Feeder 4', 'Feeder 9']));
    });
  });
}
