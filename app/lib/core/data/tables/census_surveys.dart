import 'package:drift/drift.dart';

import 'common.dart';
import 'log_entries.dart';
import 'properties.dart';

/// What a census survey has beyond its log entry (CEN-1, CEN-3, CEN-8;
/// S07-1, D57; census design 6.2): a spotlight count, an incidental
/// observation or another survey.
///
/// One row per entry at most, with the id `censusSurveyId(logEntryId)`
/// (D1), so two phones that add "the" survey to one entry make one row;
/// there is no UNIQUE constraint (D8). The date, the observers, the notes,
/// the route, the photos, the practice and the amount are the entry's, not
/// here. `property_id`, `log_entry_id` and `method` are set once.
///
/// `method`, `observed_from` and `wind_direction` are lists that will grow,
/// so no CHECK lists their words (D17): a word this build doesn't know is
/// kept, read with a fallback and never rewritten (D16). Each number column
/// states its type and its widest range in one CHECK (D63); a form's
/// narrower range is a validation (D11). The names are permanent (D6).
@TableIndex(name: 'census_surveys_entry', columns: {#logEntryId})
@TableIndex(name: 'census_surveys_property', columns: {#propertyId})
class CensusSurveys extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get logEntryId => text().references(LogEntries, #id)();

  /// `spotlight`, `incidental` or `custom` in v0.7.0 (CensusMethods).
  TextColumn get method => text()();

  /// A custom survey's name.
  TextColumn get methodName => text().nullable()();

  /// When the survey started and ended, in minutes after midnight (D2).
  /// An end before the start is a count that ended after midnight (O78).
  IntColumn get startMinute => integer().nullable()();
  IntColumn get endMinute => integer().nullable()();

  /// Where an observation was made from (ObservedFromWords).
  TextColumn get observedFrom => text().nullable()();

  IntColumn get temperatureF => integer().nullable()();
  IntColumn get windMph => integer().nullable()();

  /// A compass point, `calm` or `variable` (WindDirections).
  TextColumn get windDirection => text().nullable()();
  IntColumn get cloudCoverPct => integer().nullable()();
  TextColumn get weatherNotes => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(method, char(9, 10, 13, 32))) > 0)',
    'CHECK (start_minute IS NULL OR (typeof(start_minute) = \'integer\' '
        'AND start_minute BETWEEN 0 AND 1439))',
    'CHECK (end_minute IS NULL OR (typeof(end_minute) = \'integer\' '
        'AND end_minute BETWEEN 0 AND 1439))',
    'CHECK (temperature_f IS NULL OR (typeof(temperature_f) = \'integer\' '
        'AND temperature_f BETWEEN -200 AND 200))',
    'CHECK (wind_mph IS NULL OR (typeof(wind_mph) = \'integer\' '
        'AND wind_mph BETWEEN 0 AND 1000))',
    'CHECK (cloud_cover_pct IS NULL OR (typeof(cloud_cover_pct) = '
        '\'integer\' AND cloud_cover_pct BETWEEN 0 AND 100))',
  ];
}
