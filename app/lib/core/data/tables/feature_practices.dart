import 'package:drift/drift.dart';

import 'common.dart';
import 'map_features.dart';
import 'properties.dart';

/// What a place is used for (S15-4; D102): one row per place on the map and
/// practice of the plan, its id the UUID v5 of the two (`featurePracticeId`,
/// D19), so ticking, unticking and ticking again is one row. A place may
/// serve several practices, under several activities.
///
/// It is map data: no plan version or draft owns it, and it has no dates.
/// `practice_key` is the practice's stable key (PLN-8), so one row serves
/// every version that has the practice. A row whose practice no live plan
/// row has is deleted in the transaction that ended the practice (D103;
/// `FeaturePracticeRepository.removeWithoutPractice`). No UNIQUE constraint
/// (D8); that the place is the property's is the repository's rule.
@TableIndex(name: 'feature_practices_property', columns: {#propertyId})
@TableIndex(name: 'feature_practices_feature', columns: {#mapFeatureId})
class FeaturePractices extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get mapFeatureId => text().references(MapFeatures, #id)();

  /// The planned practice's stable key.
  TextColumn get practiceKey => text()();

  @override
  List<String> get customConstraints => [
    // Not blank, a tab and a line break included, as Dart's trim reads it.
    'CHECK (length(trim(practice_key, char(9, 10, 13, 32))) > 0)',
  ];
}
