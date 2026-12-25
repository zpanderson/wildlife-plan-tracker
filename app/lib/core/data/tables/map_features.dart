// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import 'common.dart';
import 'properties.dart';

/// A place drawn on the map: a point, a line or an area (MAP-2, MAP-4;
/// S03-7, map design M2, M4, D15 to D17).
///
/// Its kind is its geometry's and never changes, so there is no `kind`
/// column (D15).
@TableIndex(name: 'map_features_property', columns: {#propertyId})
class MapFeatures extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The feature type's name (`MapFeatureType.name`), as plain text with no
  /// list CHECK: the list will grow, and a name this version doesn't know
  /// reads as its kind's "other" type and is never rewritten (D16, D17).
  TextColumn get type => text()();

  /// The shape as GeoJSON in D15's written form. Plain text with no type
  /// converter, so one unreadable shape can't break a list (D16).
  TextColumn get geometry => text()();

  TextColumn get name => text()();
  TextColumn get notes => text().nullable()();

  /// One of the 7 activities, or null for "No activity" (O10). The 7 are
  /// fixed, so this list keeps its CHECK (D17).
  TextColumn get activity => textEnum<Activity>().nullable().check(
    activity.isIn(const [
      'habitatControl',
      'erosionControl',
      'predatorControl',
      'supplementalWater',
      'supplementalFood',
      'supplementalShelter',
      'census',
    ]),
  )();

  /// Retired at version 9: what a place is used for is `feature_practices`
  /// (S15-4, D102), which the upgrade filled from this column. Its stored
  /// name and old values stay (D6), and nothing reads or writes it.
  TextColumn get retiredPracticeKey =>
      text().named('practice_key').nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(type)) > 0)',
    'CHECK (length(trim(name)) > 0)',
    'CHECK (json_valid(geometry))',
  ];
}
