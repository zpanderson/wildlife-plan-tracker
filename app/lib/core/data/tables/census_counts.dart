import 'package:drift/drift.dart';

import 'census_surveys.dart';
import 'common.dart';
import 'properties.dart';

/// One line of a survey's counts (CEN-1, CEN-3; S07-1, D58; census design
/// 6.2): a species, a class and a whole number. The count of a species and
/// class in a survey is the sum of its live lines, so a tally adds a line
/// a tap and two phones' lines add up.
///
/// The id is always a UUID v4, never derived. Only `count` and
/// `deleted_at` ever change; the rest is set once. `species_key` is a
/// catalog key or a custom one (D59) and `class_key` one of the five class
/// keys in v0.7.0 (CensusClassKeys); neither has a list CHECK (D17). No
/// UNIQUE constraint (D8). The names are permanent (D6).
@TableIndex(name: 'census_counts_survey', columns: {#surveyId})
class CensusCounts extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get surveyId => text().references(CensusSurveys, #id)();
  TextColumn get speciesKey => text()();
  TextColumn get classKey => text()();
  IntColumn get count => integer()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(species_key, char(9, 10, 13, 32))) > 0)',
    'CHECK (length(trim(class_key, char(9, 10, 13, 32))) > 0)',
    'CHECK (typeof(count) = \'integer\' AND count BETWEEN 0 AND 1000000000)',
  ];
}
