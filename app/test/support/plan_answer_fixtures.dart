// Filled copies of the PWD-885 with invented answers, as a reader gives
// them (S14-3), and the lists `readPlan` checks names against.
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/catalog/plan_form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_proposals.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/word_fields.dart';

/// The bundled plan form.
final PlanForm planForm = parsePlanForm(
  File('assets/forms/pwd_885.json').readAsStringSync(),
);

final CountyDirectory _counties = parseCountyDirectory(
  File('assets/catalog/counties.json').readAsStringSync(),
);

/// The app's own county directory and TPWD's ecoregions.
final PlanLists planLists = PlanLists(
  county: (text) => switch (_counties.matchCounty(text)) {
    final county? => (fips: county.fips, name: county.name),
    null => null,
  },
  ecoregions: parseEcoregionData(
    File('assets/catalog/ecoregions.json').readAsStringSync(),
    knownFips: {for (final county in _counties.counties) county.fips},
  ),
);

/// A Word copy of the form with [filled] typed in, by the fields' keys, as
/// the Word reader gives it. The fields numbered in
/// [deleted] are gone, so the wording on both sides of each runs together;
/// [wording] is what is before a field instead of the form's own, by its
/// number (557 is after the last).
PlanAnswers wordAnswers(
  Map<String, String> filled, {
  Set<int> deleted = const {},
  Map<int, String> wording = const {},
}) {
  for (final key in filled.keys) {
    if (planForm.fieldByKey(key) == null) throw ArgumentError(key, 'key');
  }
  final typed = <String>[];
  final outside = <String>[];
  var before = '';
  void say(int n) {
    final text = wording[n] ?? planForm.shape.wording[n - 1];
    before = before.isEmpty ? text : '$before $text';
  }

  for (final field in planForm.fields) {
    say(field.number);
    if (deleted.contains(field.number)) continue;
    typed.add(filled[field.key] ?? '');
    outside.add(before);
    before = '';
  }
  say(planForm.fields.length + 1);
  outside.add(before);
  return PlanAnswers.word(WordFieldsRead(answers: typed, outside: outside));
}

/// A PDF's or a scan's answers: [filled] by the fields' keys and every
/// other field empty, without the fields in [unread].
PlanAnswers foundAnswers(
  PlanReadBy readBy,
  Map<String, String> filled, {
  Set<int> unread = const {},
  List<PlanLooseText> loose = const [],
}) => PlanAnswers(
  readBy: readBy,
  fields: [
    for (final field in planForm.fields)
      if (field.kind != PlanFormFieldKind.hidden &&
          !unread.contains(field.number))
        PlanAnswer(number: field.number, text: filled[field.key] ?? ''),
  ],
  loose: loose,
);

/// What [answers] give, read on December 23, 2026.
PlanReading readAnswers(PlanAnswers answers) => readPlan(
  planForm,
  answers,
  lists: planLists,
  today: DateTime.utc(2026, 12, 23),
);

/// [readAnswers] of a Word copy with [filled] typed in.
PlanReading readWord(Map<String, String> filled) =>
    readAnswers(wordAnswers(filled));
