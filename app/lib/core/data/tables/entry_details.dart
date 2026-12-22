import 'package:drift/drift.dart';

import 'common.dart';
import 'log_entries.dart';
import 'properties.dart';

/// What a person said about one job: a log entry's answers to the questions
/// Log work asks for the annual report (S10-1, D84; log details design 6.1).
///
/// One row per entry and question, with the id
/// `entryDetailId(logEntryId, detailKey)` (D1), so two phones that answer
/// one question of one entry make the same row; there is no UNIQUE
/// constraint (D8). Everything but `value` is set once.
///
/// `value`: null is not answered (clearing an answer writes null; the app
/// never deletes a row on its own, D27). Otherwise it holds the answer in
/// its kind's one written form (`core/domain/details/detail_values.dart`). It has
/// no CHECK, and `detail_key` has no CHECK listing the keys (D17): a key,
/// kind or option this build doesn't know is kept, read as not answered
/// and never rewritten (D16). The names are permanent (D6).
///
/// A row's class is `EntryDetailRow`: `EntryDetail` is the Entry screen's.
@DataClassName('EntryDetailRow')
@TableIndex(name: 'entry_details_entry', columns: {#logEntryId})
@TableIndex(name: 'entry_details_property', columns: {#propertyId})
class EntryDetails extends Table with CommonColumns {
  /// The entry's property (D14).
  TextColumn get propertyId => text().references(Properties, #id)();

  TextColumn get logEntryId => text().references(LogEntries, #id)();

  /// The question's permanent key, `<set>.<question>`, such as
  /// `food_plot.crops`. Never blank: spaces, tabs and line breaks alone are
  /// refused.
  TextColumn get detailKey => text()();

  /// The answer; see the class comment.
  TextColumn get value => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(detail_key, char(9, 10, 13, 32))) > 0)',
  ];
}
