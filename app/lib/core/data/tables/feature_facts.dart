import 'package:drift/drift.dart';

import 'common.dart';
import 'map_features.dart';
import 'properties.dart';

/// A place's own facts (S17-1, D109), one row per place and fact, shaped as
/// `entry_details` is (D84). The first is `nest_box.target_species`, what a
/// box is for (`FeatureFactKeys`).
///
/// The id is `featureFactId(mapFeatureId, factKey)` (D1), so two phones that
/// set one fact of one place make the same row; there is no UNIQUE
/// constraint (D8). Everything but `value` is set once.
///
/// `value`: null is not set (clearing a fact writes null; the app never
/// deletes a row on its own, D27). It has no CHECK, and `fact_key` has none
/// listing the keys (D17): a key this build doesn't know is kept and never
/// rewritten (D16). The names are permanent (D6).
@DataClassName('FeatureFactRow')
@TableIndex(name: 'feature_facts_feature', columns: {#mapFeatureId})
@TableIndex(name: 'feature_facts_property', columns: {#propertyId})
class FeatureFacts extends Table with CommonColumns {
  /// The feature's property (D14).
  TextColumn get propertyId => text().references(Properties, #id)();

  TextColumn get mapFeatureId => text().references(MapFeatures, #id)();

  /// The fact's permanent key, `<set>.<fact>`. Never blank.
  TextColumn get factKey => text()();

  TextColumn get value => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(fact_key, char(9, 10, 13, 32))) > 0)',
  ];
}
