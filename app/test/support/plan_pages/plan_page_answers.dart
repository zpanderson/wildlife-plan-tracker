// Sets of invented answers for the drawn pages of the PWD-885 (S14-6), by
// seed: short and long ones, and ones that say what the form itself says.
// Test support only.
import 'dart:math';

import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';

/// What fits most blanks on one line.
const _short = [
  ...['40', '12.5', '1,250', '3', '0.5', '6', '2026', '2027', '18 boxes'],
  ...['25 acres', '2.4 miles', 'Jan-Feb', 'March 2027', 'N/A', 'Spring'],
  ...['Llano', 'Test Tract', 'Pat Example', '(see map)', 'y', '7/4/2027'],
];

/// What wraps in the narrow ones.
const _phrases = [
  'October to December',
  'north pasture along the creek',
  'Eastern bluebird, wood duck',
  'White-tailed deer; Rio Grande turkey',
  'Native grass & forb mix (40% little bluestem)',
  'Two troughs near the south fence',
  'Every other year, weather permitting',
  'Hand-cutting with chainsaws',
  'Trap and remove when sign is seen',
  'Self-prepared by the Example family',
  'unquestionablyinventedlongword',
];

/// The form's own words.
const _formWords = [
  ...['Deer', 'Yes', 'No', 'Other:', 'Fencing', 'Block', '#', 'X', 'Dates:'],
  ...['Additional Information:', 'See Additional Information: none', 'Trees'],
  ...['Year: 2026 Bucks: 3 Does: 5', 'quail, doves, bats', 'Habitat control'],
  ...['Prescribed Burning', 'Acres to be burned: 40', 'Page 2', '1. Quail'],
];

String _sentences(Random random, int count) => [
  for (var i = 1; i <= count; i++)
    'Sentence $i of an invented answer says '
        '${_phrases[random.nextInt(_phrases.length)]} and '
        '${_formWords[random.nextInt(_formWords.length)]}.',
].join(' ');

/// Answers for a share [filled] of [form]'s fields, by their keys. The same
/// [seed] gives the same ones. [wrapping] is the share of blanks whose
/// answer may be longer than its line, and [long] adds goals and notes of
/// many lines, which push the form onto more pages.
Map<String, String> inventedAnswers(
  PlanForm form, {
  required int seed,
  double filled = 0.3,
  double wrapping = 0.4,
  bool long = false,
}) {
  final random = Random(seed);
  T pick<T>(List<T> of) => of[random.nextInt(of.length)];
  final answers = <String, String>{};
  for (final field in form.fields) {
    if (field.kind == PlanFormFieldKind.hidden ||
        random.nextDouble() >= filled) {
      continue;
    }
    answers[field.key] = field.kind == PlanFormFieldKind.box
        ? pick(const ['X', 'X', 'X', 'x', 'Y', 'v'])
        : random.nextDouble() >= wrapping
        ? pick(_short)
        : field.place!.width > 250 && random.nextInt(4) == 0
        ? _sentences(random, 1 + random.nextInt(3))
        : pick(random.nextInt(3) == 0 ? _formWords : _phrases);
  }
  if (long) {
    answers['part4.goals'] =
        '${_sentences(random, 6)}\n${_sentences(random, 5)}';
    answers['habitat.prescribed_burning.additional'] = _sentences(random, 7);
    answers['water.watering_facilities.additional'] = _sentences(random, 4);
  }
  return answers;
}
