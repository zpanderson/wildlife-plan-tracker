import 'package:drift/drift.dart';

import 'common.dart';
import 'entry_features.dart';
import 'properties.dart';

/// What one entry found in one box (S17-1; D78, D79; nest box design 5.3):
/// the detail row of the entry's link to a nest box or a bat house.
///
/// One row per link at most, with the id `nestBoxCheckId(entryFeatureId)`
/// (D1); there is no UNIQUE constraint (D8). The entry (the round) and the
/// box are the link's, and the date, the people and the photos are the
/// entry's, so no column here repeats them. `property_id` and
/// `entry_feature_id` are set once.
///
/// `status` and `actions` are lists that grow, with no CHECK naming their
/// words (`BoxStatuses`, `BoxActions`; D17): a word this build doesn't know
/// is kept and never rewritten (D16). `actions` is one JSON list, sorted,
/// each word once, and one merge field. A null number is not counted, never
/// zero; each states its type and widest range in one CHECK (D63), and the
/// form's range is the repository's. The names are permanent (D6).
///
/// A row's class is `NestBoxCheckRow`: `BoxCheck` is what the rules read.
@DataClassName('NestBoxCheckRow')
@TableIndex(name: 'nest_box_checks_link', columns: {#entryFeatureId})
@TableIndex(name: 'nest_box_checks_property', columns: {#propertyId})
class NestBoxChecks extends Table with CommonColumns {
  /// The link's property (D14).
  TextColumn get propertyId => text().references(Properties, #id)();

  TextColumn get entryFeatureId => text().references(EntryFeatures, #id)();

  /// What is in the box, never blank.
  TextColumn get status => text()();

  /// A catalog or custom species key (D59); null for "Not sure" and an
  /// empty box.
  TextColumn get speciesKey => text().nullable()();

  IntColumn get adults => integer().nullable()();
  IntColumn get eggs => integer().nullable()();
  IntColumn get young => integer().nullable()();

  /// What was done at the box: a JSON list of words, `[]` with none.
  TextColumn get actions => text().withDefault(const Constant('[]'))();

  TextColumn get notes => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(status, char(9, 10, 13, 32))) > 0)',
    'CHECK (species_key IS NULL '
        'OR length(trim(species_key, char(9, 10, 13, 32))) > 0)',
    "CHECK (adults IS NULL OR (typeof(adults) = 'integer' "
        'AND adults BETWEEN 0 AND 1000000000))',
    "CHECK (eggs IS NULL OR (typeof(eggs) = 'integer' "
        'AND eggs BETWEEN 0 AND 1000000))',
    "CHECK (young IS NULL OR (typeof(young) = 'integer' "
        'AND young BETWEEN 0 AND 1000000))',
    "CHECK (json_valid(actions) AND json_type(actions) = 'array')",
  ];
}
