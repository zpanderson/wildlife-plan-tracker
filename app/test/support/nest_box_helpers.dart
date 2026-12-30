// S17-5, S17-6: a ranch with nest boxes, a plan with "Nest box checks", and
// rounds saved through the app's own repositories; finders for the round's
// form, its Entry screen and the box screen.
import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_fact_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/nest_box_check_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'census_form_helpers.dart';
import 'feature_helpers.dart';
import 'test_app.dart';

const bluebird = 'eastern_bluebird';
const houseSparrow = 'house_sparrow';

/// "Home Ranch" with a plan of "Nest box checks" and "Camera survey", or of
/// [practices], from 2026, on Nov 28, 2026.
class BoxRanch {
  BoxRanch._(this.map, this.property, this.practices);

  final FeatureTestApp map;
  final Property property;
  final List<PlannedPractice> practices;

  static Future<BoxRanch> make({List<PracticeFields>? practices}) async {
    final map = FeatureTestApp();
    final property = await map.property('Home Ranch');
    final (_, added) = await map.app.addPlan(
      property.id,
      startYear: 2026,
      practices:
          practices ??
          [
            censusPractice('Nest box checks', catalogKey: 'nest_box_checks'),
            censusPractice('Camera survey'),
          ],
    );
    return BoxRanch._(map, property, added);
  }

  AppDatabase get db => map.db;
  PlannedPractice get nestBoxChecks => practices[0];

  late final checks = NestBoxCheckRepository(
    db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );
  late final facts = FeatureFactRepository(
    db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );
  late final EntryService entries = censusServiceOf(map.app).entryService;

  /// A nest box on the map from the beginning, for [target] when given.
  Future<String> box(
    String name, {
    String? target,
    MapFeatureType type = MapFeatureType.nestBox,
  }) async {
    final id = await addNestBox(map.app, property.id, name, type: type);
    if (target != null) {
      await facts.set(id, FeatureFactKeys.targetSpecies, target);
    }
    return id;
  }

  /// A round on [date] under "Nest box checks" ([planned] false: unplanned
  /// work), naming [boxes] and finding [found]. Returns its entry's id.
  Future<String> round(
    DateTime date, {
    Set<String> boxes = const {},
    Map<String, BoxFinding> found = const {},
    bool planned = true,
  }) async {
    map.app.now = map.app.now.add(const Duration(seconds: 1));
    final entry = await entries.add(
      EntryFields(
        propertyId: property.id,
        practiceKey: planned ? nestBoxChecks.practiceKey : null,
        activity: Activity.census,
        startDate: date,
        amount: 1,
        unit: PracticeUnit.each,
        description: planned ? null : 'Nest box checks',
      ),
      featureIds: boxes,
    );
    for (final MapEntry(key: box, value: finding) in found.entries) {
      map.app.now = map.app.now.add(const Duration(seconds: 1));
      await checks.save(entry.id, box, finding);
    }
    return entry.id;
  }

  /// What entry [entryId] found, by box, as stored and live.
  Future<Map<String, BoxFinding>> found(String entryId) async => {
    for (final check in await checks.getForProperty(property.id))
      if (check.entryId == entryId) check.featureId: check.finding,
  };

  /// How many `changes` rows box [featureId]'s check has.
  Future<int> writes(String entryId, String featureId) async {
    final link =
        await (db.select(db.entryFeatures)..where(
              (l) =>
                  l.logEntryId.equals(entryId) &
                  l.mapFeatureId.equals(featureId),
            ))
            .getSingle();
    final check = await (db.select(
      db.nestBoxChecks,
    )..where((c) => c.entryFeatureId.equals(link.id))).getSingle();
    final rows = await (db.select(
      db.changes,
    )..where((c) => c.changedRowId.equals(check.id))).get();
    return rows.length;
  }
}

/// A nest box (or a [type]) on [propertyId]'s map; its feature's id.
Future<String> addNestBox(
  TestApp app,
  String propertyId,
  String name, {
  MapFeatureType type = MapFeatureType.nestBox,
}) async {
  final added =
      await MapFeatureRepository(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      ).add(
        propertyId,
        MapFeatureFields(
          type: type,
          name: name,
          geometry: toGeoJson(PointGeometry(gp(30.75102, -98.67541))),
        ),
      );
  return added.id;
}

BoxFinding emptyBox() => BoxFinding(status: BoxStatuses.empty);

BoxFinding nestOf(String species, {int? eggs}) => BoxFinding(
  status: eggs == null ? BoxStatuses.nest : BoxStatuses.eggs,
  speciesKey: species,
  eggs: eggs,
);

Finder key(String value) => find.byKey(ValueKey(value));

Finder get checkBoxes => key('nest-box-check-boxes');
Finder get roundLine => key('nest-box-round-line');
Finder status(String word) => key('box-status-$word');
Finder speciesChip(String word) => key('box-species-$word');
Finder get saveBox => key('box-save');
Finder get skipBox => key('box-skip');

/// The text of the [Text] with key [value]; null when it doesn't show.
String? textAt(WidgetTester tester, String value) {
  final found = key(value);
  return found.evaluate().isEmpty ? null : tester.widget<Text>(found).data;
}

/// The box shown: "Box 2, 2 of 3".
String boxShown(WidgetTester tester) =>
    '${textAt(tester, 'box-name')}, ${textAt(tester, 'box-position')}';

/// Whether the chip with key [value] is chosen.
bool chosen(WidgetTester tester, Finder chip) => tester
    .widget<RawChip>(find.descendant(of: chip, matching: find.byType(RawChip)))
    .selected;
