// Filled copies of TPWD's plan form as Word files, made in memory with
// invented answers (S14-4), and what a widget test needs to read them: it
// has no isolates, no asset over 50 KB and no files.
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:wildlife_plan_tracker/core/app/plan_reading_providers.dart';
import 'package:wildlife_plan_tracker/core/reading/word_fields_reader.dart';

import 'plan_answer_fixtures.dart';
import 'word_file_builder.dart';

String _xml(String text) =>
    text.replaceAll('&', '&amp;').replaceAll('<', '&lt;');

/// A `.docx` of the form with [filled] typed in, by the fields' keys. The
/// fields numbered in [deleted] are gone.
Uint8List filledPlanDocx(
  Map<String, String> filled, {
  Set<int> deleted = const {},
}) {
  for (final key in filled.keys) {
    if (planForm.fieldByKey(key) == null) throw ArgumentError(key, 'key');
  }
  final wording = planForm.shape.wording;
  final body = StringBuffer('<w:p>');
  for (final field in planForm.fields) {
    body.write(docxRun(' ${_xml(wording[field.number - 1])} '));
    if (deleted.contains(field.number)) continue;
    final text = filled[field.key];
    body.write(docxField(text == null ? '' : docxRun(_xml(text))));
  }
  body.write('${docxRun(' ${_xml(wording.last)}')}</w:p>');
  return buildDocx(body.toString());
}

/// A ranch's plan with invented answers: a county, acres, years, two
/// species, three activities, and four practices, one with an amount that
/// isn't a number and one that can be either of two.
const ranchPlan = {
  'part1.year': '2027-2031',
  'part1.account_number': 'R12345',
  'part1.owner_name': 'Pat Sample',
  'part1.mailing_address': '12 Example Road',
  'part1.city_state_zip': 'Llano, TX 78643',
  'part1.phone': '325-555-0100',
  'part1.tract_name': 'Sample Ranch',
  'part1.majority_county': 'Llano',
  'part2.legal_description': 'Abstract 1, Survey 2',
  'part2.total_acreage': '500',
  'part2.ecoregion': 'Edwards Plateau',
  'part3.deer': 'X',
  'part3.turkey': 'X',
  'part5.habitat_control': 'X',
  'part5.supplemental_food': 'X',
  'part5.census': 'X',
  'habitat.prescribed_burning.checked': 'X',
  'habitat.prescribed_burning.acres': '40',
  'habitat.prescribed_burning.burn_date': 'January, after a rain',
  'habitat.prescribed_burning.additional': 'North pasture, every third year',
  'habitat.brush_management.checked': 'X',
  'habitat.brush_management.acres': 'about 60',
  'food.food_plots.checked': 'X',
  'census.spotlight.checked': 'X',
};

/// Reads every attached Word file as [bytes]. `TestApp` gives the form.
List<Override> readsWordAs(Uint8List bytes) => [
  wordFieldsReaderProvider.overrideWithValue(
    (path) async => readWordBytes(bytes),
  ),
];
