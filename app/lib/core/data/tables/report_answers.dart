import 'package:drift/drift.dart';

import 'common.dart';
import 'properties.dart';

/// What a person answered for one field of one year's annual report
/// (RPT-9, RPT-10; S06-1, D50; reports design 6.2).
///
/// One row per property, year and field key, with the id
/// `reportAnswerId(propertyId, year, fieldKey)` (D1), so two phones that
/// answer the same field make the same row; there is no UNIQUE constraint
/// (D8). `property_id`, `year` and `field_key` are set once; `value` and
/// `copied_from_year` change together, as one merge group.
///
/// `value`: null is no answer (the app's value applies), empty is blank on
/// purpose, a check box holds `yes` or `no`, anything else is the text. It
/// has no CHECK, and `field_key` has no CHECK listing the keys (D17): a key
/// or value this build doesn't know is kept, read as no answer and never
/// rewritten (D16). The names are permanent (D6).
@TableIndex(name: 'report_answers_property_year', columns: {#propertyId, #year})
class ReportAnswers extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The report's year.
  IntColumn get year => integer()();

  /// The field's permanent key, such as `pwd888.part3.member`. Never
  /// blank: spaces, tabs and line breaks alone are refused.
  TextColumn get fieldKey => text()();

  /// The answer; see the class comment.
  TextColumn get value => text().nullable()();

  /// The year "Start from last year" copied the answer from; null once a
  /// person edits or keeps it.
  IntColumn get copiedFromYear => integer().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(field_key, char(9, 10, 13, 32))) > 0)',
  ];
}
