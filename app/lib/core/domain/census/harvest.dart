/// A harvest record's rules and words (S07-11; CEN-6, D59, O80; design
/// 6.1, "A harvest record", and 6.2; the backlog's "Texts and labels" and
/// "Fields and their rules"): which fields the form shows, from the
/// species' group facts and the sex (never a species' name); the measures
/// as the form reads and writes them; and the Entry screen's lines.
library;

import 'dart:convert';

import 'package:intl/intl.dart';

import '../number_input.dart' show readDecimal;
import 'census_records.dart';
import 'census_validation.dart';
import 'species.dart';

/// The property's last harvest record (S07-11 AC2, AC3): what a new
/// harvest proposes, its species and its hunter. Read from the records,
/// never stored.
typedef LastHarvest = ({String speciesKey, String? hunter});

/// The harvest form's and the Entry screen's words.
abstract final class HarvestTexts {
  static const species = 'Species';
  static const takePhoto = 'Take photo';
  static const ageYears = 'Age (years)';
  static const ageClass = 'Age class';
  static const weightLb = 'Weight (lb)';
  static const weightKind = 'Weight type';
  static const lactating = 'Lactating';
  static const quantity = 'Number harvested';
  static const yes = 'Yes';
  static const no = 'No';

  /// The sex chips' labels when the species' labels name no adult male or
  /// female.
  static const male = 'Male';
  static const female = 'Female';
}

/// "Age class"'s choices, by stored word.
String ageClassLabel(String word) => switch (word) {
  AgeClasses.juvenile => 'Juvenile',
  AgeClasses.adult => 'Adult',
  _ => word,
};

/// "Weight type"'s choices, by stored word.
String weightKindLabel(String word) => switch (word) {
  WeightKinds.fieldDressed => 'Field dressed',
  WeightKinds.live => 'Live',
  _ => word,
};

/// One measure of `harvest_records.measurements` as the form shows it: its
/// key, its field's label, the Entry screen's words (the CSV header's,
/// design 6.8), its decimals and its rule ("Fields and their rules").
final class HarvestMeasure {
  const HarvestMeasure({
    required this.key,
    required this.label,
    required this.lineLabel,
    required this.decimals,
    required this.error,
  });

  final String key;

  /// "Inside spread (in)".
  final String label;

  /// "Inside spread", on the Entry screen ("Inside spread: 16.25 in").
  final String lineLabel;

  /// 0 for a point count, a whole number; 3 for inches (eighths).
  final int decimals;

  /// The field's error for typed text, or null.
  final String? Function(String text) error;

  /// Whether the measure is a count of points (a whole number).
  bool get isWhole => decimals == 0;

  /// [text] as the measure's value: a whole number for a point count, a
  /// decimal for inches; null when empty or not a number.
  num? read(String text) => isWhole
      ? readWholeNumber(text)
      : switch (readDecimal(text)?.value) {
          final value? when value.isFinite => value,
          _ => null,
        };
}

/// The antler measures, in the form's order (S07-11 AC3; design 6.2's
/// keys): the points, the spread, the beams, the bases and the gross score.
const harvestMeasures = [
  HarvestMeasure(
    key: HarvestMeasureKeys.pointsLeft,
    label: 'Antler points, left',
    lineLabel: 'Antler points (left)',
    decimals: 0,
    error: antlerPointsError,
  ),
  HarvestMeasure(
    key: HarvestMeasureKeys.pointsRight,
    label: 'Antler points, right',
    lineLabel: 'Antler points (right)',
    decimals: 0,
    error: antlerPointsError,
  ),
  HarvestMeasure(
    key: HarvestMeasureKeys.insideSpreadIn,
    label: 'Inside spread (in)',
    lineLabel: 'Inside spread',
    decimals: 3,
    error: antlerInchesError,
  ),
  HarvestMeasure(
    key: HarvestMeasureKeys.mainBeamLeftIn,
    label: 'Main beam, left (in)',
    lineLabel: 'Main beam left',
    decimals: 3,
    error: antlerInchesError,
  ),
  HarvestMeasure(
    key: HarvestMeasureKeys.mainBeamRightIn,
    label: 'Main beam, right (in)',
    lineLabel: 'Main beam right',
    decimals: 3,
    error: antlerInchesError,
  ),
  HarvestMeasure(
    key: HarvestMeasureKeys.baseLeftIn,
    label: 'Base circumference, left (in)',
    lineLabel: 'Base circumference left',
    decimals: 3,
    error: antlerInchesError,
  ),
  HarvestMeasure(
    key: HarvestMeasureKeys.baseRightIn,
    label: 'Base circumference, right (in)',
    lineLabel: 'Base circumference right',
    decimals: 3,
    error: antlerInchesError,
  ),
  HarvestMeasure(
    key: HarvestMeasureKeys.grossScoreIn,
    label: 'Gross score (in)',
    lineLabel: 'Gross score',
    decimals: 3,
    error: grossScoreError,
  ),
];

// ---------------------------------------------------------------------------
// Which fields show (AC3, AC4)

/// The sex chips' labels for [species] (S07-11 AC2): its label set's adult
/// male and female ("Buck" and "Doe", "Gobbler" and "Hen", "Boar" and
/// "Sow"), else "Male" and "Female".
({String male, String female}) harvestSexChips(SpeciesInfo? species) => (
  male:
      species?.labels?.labelFor(CensusClassKeys.adultMale)?.label ??
      HarvestTexts.male,
  female:
      species?.labels?.labelFor(CensusClassKeys.adultFemale)?.label ??
      HarvestTexts.female,
);

/// Whether the antler fields show (AC3): for a male of a group with antler
/// measures (the species file's `antlers`).
bool harvestShowsAntlers(SpeciesGroup? group, String? sex) =>
    (group?.antlers ?? false) && sex == HarvestSexes.male;

/// Whether "Lactating" shows (AC3, O80): for a female of a group with
/// lactation (the species file's `lactation`).
bool harvestShowsLactation(SpeciesGroup? group, String? sex) =>
    (group?.lactation ?? false) && sex == HarvestSexes.female;

/// The measures a Save writes (AC4, AC5; D41, D59), by key, from what the
/// form [opened] with and the fields as [typed] (key to text): with the
/// antler fields hidden ([shown] false), the measures as opened, so a
/// hidden value is kept and never written; shown, each field's value, its
/// opened value while its text is as it opened ([openedTexts]), and absent
/// when cleared (its key is then removed, never set to null, Q258). Only
/// this build's keys: a key it doesn't know is kept by the write path,
/// which changes the stored object one key at a time.
Map<String, num> harvestMeasuresNow({
  required Map<String, num> opened,
  required Map<String, String> openedTexts,
  required Map<String, String> typed,
  required bool shown,
}) {
  if (!shown) return {...opened};
  return {
    for (final measure in harvestMeasures)
      measure.key: ?_valueNow(measure, opened, openedTexts, typed),
  };
}

num? _valueNow(
  HarvestMeasure measure,
  Map<String, num> opened,
  Map<String, String> openedTexts,
  Map<String, String> typed,
) {
  final text = typed[measure.key] ?? '';
  if (text == (openedTexts[measure.key] ?? '')) return opened[measure.key];
  return measure.read(text);
}

/// This build's measures of [measurements] that are numbers, by key: what
/// the form opens with.
Map<String, num> knownHarvestMeasures(HarvestMeasurements measurements) => {
  for (final measure in harvestMeasures)
    measure.key: ?measurements[measure.key],
};

/// [value] as the form shows it to be typed again: up to [decimals]
/// decimals, trailing zeros dropped, no grouping ("16.25", "1250").
String harvestFieldText(num? value, int decimals) => value == null
    ? ''
    : NumberFormat(
        decimals == 0 ? '0' : '0.${'#' * decimals}',
        'en_US',
      ).format(value);

// ---------------------------------------------------------------------------
// The Entry screen (AC8)

final _oneDecimal = NumberFormat('#,##0.#', 'en_US');
final _threeDecimals = NumberFormat('#,##0.###', 'en_US');

/// [value] with up to [decimals] decimals, trailing zeros dropped: "16.25",
/// "142.625", "3.5", "1,250".
String harvestNumberText(num value, int decimals) => switch (decimals) {
  0 => NumberFormat('#,##0', 'en_US').format(value),
  1 => _oneDecimal.format(value),
  _ => _threeDecimals.format(value),
};

/// A harvest record's lines on the Entry screen (S07-11 AC8; "Texts and
/// labels"): "White-tailed deer · Buck"; "Age: 3.5 years · Adult";
/// "Weight: 142 lb, field dressed"; "Antler points: 4 left, 4 right";
/// "Inside spread: 16.25 in" and each measure on its own line;
/// "Lactating: Yes"; "Number harvested: 12" (only above 1); then each
/// stored measure this build doesn't know, or whose value isn't a number,
/// with its key and its value as stored, in JSON ("beard_length_in: 10.5",
/// `inside_spread_in: "wide"`). A word this
/// build doesn't know is shown as stored. A part not recorded is left out.
List<String> harvestRecordLines(HarvestInfo record, SpeciesInfo species) {
  final measures = record.measurements;
  final sex = switch (record.sex) {
    HarvestSexes.male => harvestSexChips(species).male,
    HarvestSexes.female => harvestSexChips(species).female,
    _ => null,
  };
  final age = [
    if (record.ageYears case final years?)
      '${harvestNumberText(years, 1)} ${years == 1 ? 'year' : 'years'}',
    if (record.ageClass case final word?) ageClassLabel(word),
  ];
  final weight = [
    if (record.weightLb case final pounds?)
      '${harvestNumberText(pounds, 1)} lb',
    if (record.weightKind case final word?)
      WeightKinds.all.contains(word)
          ? weightKindLabel(word).toLowerCase()
          : word,
  ];
  final left = measures[HarvestMeasureKeys.pointsLeft];
  final right = measures[HarvestMeasureKeys.pointsRight];
  final points = [
    if (left != null) '${harvestNumberText(left, 3)} left',
    if (right != null) '${harvestNumberText(right, 3)} right',
  ];
  return [
    [species.name, ?sex].join(' · '),
    if (age.isNotEmpty) 'Age: ${age.join(' · ')}',
    if (weight.isNotEmpty) 'Weight: ${weight.join(', ')}',
    if (points.isNotEmpty) 'Antler points: ${points.join(', ')}',
    for (final measure in harvestMeasures.skip(2))
      if (measures[measure.key] case final value?)
        '${measure.lineLabel}: ${harvestNumberText(value, measure.decimals)} in',
    if (record.lactating case final lactating?)
      '${HarvestTexts.lactating}: '
          '${lactating ? HarvestTexts.yes : HarvestTexts.no}',
    if (record.quantity > 1) '${HarvestTexts.quantity}: ${record.quantity}',
    for (final MapEntry(:key, :value) in measures.stored.entries)
      if (!HarvestMeasureKeys.all.contains(key) || measures[key] == null)
        '$key: ${jsonEncode(value)}',
  ];
}
