/// The census rows as plain values (S07-1; D57 to D59, D61, D16, D17;
/// census design 6.2), and the words they store.
///
/// The repositories hand these out (D10: no Drift type leaves
/// `core/data/`). Every row is read tolerantly: a stored word or key this
/// build doesn't know is kept exactly as stored, and the value says what
/// design 6.2's "Reading tolerantly" table says it reads as. How an unknown
/// word reads for a rule (a method, a class, a species) is the rules' to
/// decide (S07-3); these values only say whether this build knows it.
/// Nothing here is ever rewritten from what was read.
library;

import 'dart:convert';

import '../map/placement.dart' show readWorkDate;

// The stored words (D6: permanent from v0.7.0). Lists that will grow have
// no list CHECK (D17); only `harvest_records.sex`'s can't grow.

/// `census_surveys.method`'s words in this build (D59). The list will grow
/// (CEN-2), so a word not here is kept and read with a fallback.
abstract final class CensusMethods {
  static const spotlight = 'spotlight';
  static const incidental = 'incidental';
  static const custom = 'custom';

  static const all = [spotlight, incidental, custom];
}

/// `census_counts.class_key`'s words in this build (D59): the five class
/// keys a count line can hold (design 6.2). What a class is called depends
/// on the species' group (the species file's label sets); the keys don't.
abstract final class CensusClassKeys {
  /// A buck, a gobbler, a boar, a male.
  static const adultMale = 'adultMale';

  /// A doe, a hen, a sow, a female.
  static const adultFemale = 'adultFemale';

  /// A fawn, a poult, a piglet, a young animal.
  static const young = 'young';

  /// An adult of either sex (`aged` label set).
  static const adult = 'adult';

  /// Not identified, or a plain count (`count` label set).
  static const unidentified = 'unidentified';

  /// The five, in the order a label set lists them.
  static const all = [adultMale, adultFemale, young, adult, unidentified];
}

/// `census_surveys.observed_from`'s words in this build.
abstract final class ObservedFromWords {
  static const feeder = 'feeder';
  static const foodPlot = 'foodPlot';
  static const blind = 'blind';
  static const vehicle = 'vehicle';
  static const other = 'other';

  static const all = [feeder, foodPlot, blind, vehicle, other];
}

/// `census_surveys.wind_direction`'s words in this build: the eight
/// compass points, then `calm` and `variable` (Q254).
abstract final class WindDirections {
  static const all = [
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SW',
    'W',
    'NW',
    'calm',
    'variable',
  ];
}

/// `harvest_records.sex`'s words: the one list with a CHECK, since it
/// can't grow (D17). Null is "not recorded".
abstract final class HarvestSexes {
  static const male = 'male';
  static const female = 'female';

  static const all = [male, female];
}

/// `harvest_records.age_class`'s words in this build.
abstract final class AgeClasses {
  static const juvenile = 'juvenile';
  static const adult = 'adult';

  static const all = [juvenile, adult];
}

/// `harvest_records.weight_kind`'s words in this build.
abstract final class WeightKinds {
  static const fieldDressed = 'fieldDressed';
  static const live = 'live';

  static const all = [fieldDressed, live];
}

/// The keys of `harvest_records.measurements` in this build: all inches
/// except the points. A later build adds keys with no migration (D59).
abstract final class HarvestMeasureKeys {
  static const pointsLeft = 'points_left';
  static const pointsRight = 'points_right';
  static const insideSpreadIn = 'inside_spread_in';
  static const mainBeamLeftIn = 'main_beam_left_in';
  static const mainBeamRightIn = 'main_beam_right_in';
  static const baseLeftIn = 'base_left_in';
  static const baseRightIn = 'base_right_in';
  static const grossScoreIn = 'gross_score_in';

  static const all = [
    pointsLeft,
    pointsRight,
    insideSpreadIn,
    mainBeamLeftIn,
    mainBeamRightIn,
    baseLeftIn,
    baseRightIn,
    grossScoreIn,
  ];
}

/// The start of a property's own species key: `custom.` and a UUID v4
/// (D59). A catalog key never starts with it.
const customSpeciesKeyPrefix = 'custom.';

/// Whether [speciesKey] is a property's own species' key.
bool isCustomSpeciesKey(String speciesKey) =>
    speciesKey.startsWith(customSpeciesKeyPrefix);

/// [word] when it is one of [known], else null: "not recorded" for the
/// rules and the form, while the record keeps the stored word.
String? _knownOrNull(String? word, List<String> known) =>
    word != null && known.contains(word) ? word : null;

/// The common columns of a census row (CLAUDE.md): its id, who made and
/// last changed it and when (UTC), and its soft delete.
final class CensusRowStamps {
  const CensusRowStamps({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
  });

  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
}

/// A `census_surveys` row: what a survey has beyond its entry (D57).
final class CensusSurveyInfo {
  const CensusSurveyInfo({
    required this.stamps,
    required this.propertyId,
    required this.logEntryId,
    required this.method,
    this.methodName,
    this.startMinute,
    this.endMinute,
    this.observedFrom,
    this.temperatureF,
    this.windMph,
    this.windDirection,
    this.cloudCoverPct,
    this.weatherNotes,
  });

  final CensusRowStamps stamps;
  String get id => stamps.id;
  bool get isDeleted => stamps.isDeleted;

  final String propertyId;
  final String logEntryId;

  /// The method as stored, known or not.
  final String method;

  /// A custom survey's name.
  final String? methodName;

  /// Minutes after midnight, 0 to 1439 (D2).
  final int? startMinute;
  final int? endMinute;

  /// The stored word, known or not; [knownObservedFrom] for the rules.
  final String? observedFrom;
  final int? temperatureF;
  final int? windMph;

  /// The stored word, known or not; [knownWindDirection] for the rules.
  final String? windDirection;
  final int? cloudCoverPct;
  final String? weatherNotes;

  /// Whether this build knows [method]. One it doesn't is listed as
  /// "Other survey", its counts shown, no method's rules applied (6.2).
  bool get hasKnownMethod => CensusMethods.all.contains(method);

  /// [observedFrom] when this build knows it; null ("not recorded") when
  /// it is null or unknown.
  String? get knownObservedFrom =>
      _knownOrNull(observedFrom, ObservedFromWords.all);

  /// [windDirection] when this build knows it; null ("not recorded") when
  /// it is null or unknown.
  String? get knownWindDirection =>
      _knownOrNull(windDirection, WindDirections.all);
}

/// A `census_counts` row: one line of a survey's counts (D58). The count
/// of a species and class is the sum of its live lines.
final class CensusCountLine {
  const CensusCountLine({
    required this.stamps,
    required this.propertyId,
    required this.surveyId,
    required this.speciesKey,
    required this.classKey,
    required this.count,
  });

  final CensusRowStamps stamps;
  String get id => stamps.id;
  bool get isDeleted => stamps.isDeleted;

  final String propertyId;
  final String surveyId;

  /// The species key as stored: a catalog key, a custom key, or one this
  /// build can't name ("Unknown species", decided by the rules with the
  /// species file and the property's rows).
  final String speciesKey;

  /// The class key as stored, known or not.
  final String classKey;
  final int count;

  /// Whether this build knows [classKey]. A line with one it doesn't is
  /// counted in its species' total, in no ratio, labeled "Other" (6.2).
  bool get hasKnownClass => CensusClassKeys.all.contains(classKey);

  /// Whether [speciesKey] is a property's own species' key.
  bool get isCustomSpecies => isCustomSpeciesKey(speciesKey);
}

/// A `harvest_records` row: what a harvest has beyond its entry (D57).
final class HarvestInfo {
  const HarvestInfo({
    required this.stamps,
    required this.propertyId,
    required this.logEntryId,
    required this.speciesKey,
    required this.quantity,
    required this.measurements,
    this.sex,
    this.ageYears,
    this.ageClass,
    this.weightLb,
    this.weightKind,
    this.lactating,
  });

  final CensusRowStamps stamps;
  String get id => stamps.id;
  bool get isDeleted => stamps.isDeleted;

  final String propertyId;
  final String logEntryId;

  /// The species key as stored, known or not.
  final String speciesKey;
  final int quantity;

  /// `male`, `female` or null (not recorded); the CHECK allows nothing
  /// else.
  final String? sex;
  final double? ageYears;

  /// The stored word, known or not; [knownAgeClass] for the rules.
  final String? ageClass;
  final double? weightLb;

  /// The stored word, known or not; [knownWeightKind] for the rules.
  final String? weightKind;

  /// Yes, no, or null (not recorded).
  final bool? lactating;

  /// The measures, read tolerantly, with the stored text kept.
  final HarvestMeasurements measurements;

  /// [ageClass] when this build knows it, else null ("not recorded").
  String? get knownAgeClass => _knownOrNull(ageClass, AgeClasses.all);

  /// [weightKind] when this build knows it, else null ("not recorded").
  String? get knownWeightKind => _knownOrNull(weightKind, WeightKinds.all);

  /// Whether [speciesKey] is a property's own species' key.
  bool get isCustomSpecies => isCustomSpeciesKey(speciesKey);
}

/// `harvest_records.measurements` as read (D59, D16): a JSON object of
/// numbers by key. Never throws.
///
/// Every stored key is kept in [stored] with its value as decoded,
/// whether this build knows the key or not, and whatever the value is; a
/// Save that changes one measure writes the stored object with that key
/// changed, never a rebuilt one (6.2). A value that isn't a finite number
/// is "not recorded" ([operator []] gives null) and kept.
final class HarvestMeasurements {
  const HarvestMeasurements._(this.text, this.stored, {required this.readable});

  /// Reads [text], the column as stored.
  factory HarvestMeasurements.read(String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    if (decoded is! Map<String, Object?>) {
      return HarvestMeasurements._(text, const {}, readable: false);
    }
    return HarvestMeasurements._(
      text,
      Map.unmodifiable(decoded),
      readable: true,
    );
  }

  /// No measures: `{}`, the column's default.
  static const none = HarvestMeasurements._('{}', {}, readable: true);

  /// The column's text, as stored.
  final String text;

  /// Every key as stored, with its decoded value. Empty when [text] isn't
  /// a JSON object (the CHECK makes that impossible in this database).
  final Map<String, Object?> stored;

  /// Whether [text] is a JSON object.
  final bool readable;

  /// The measure [key] when it is a finite number; null ("not recorded")
  /// when it is missing or anything else.
  num? operator [](String key) => switch (stored[key]) {
    final num value when value.isFinite => value,
    _ => null,
  };

  /// The keys whose value is a finite number, with their values.
  Map<String, num> get numbers => {
    for (final key in stored.keys) key: ?this[key],
  };

  /// The stored keys this build doesn't know, in stored order: kept and
  /// shown as they are.
  List<String> get unknownKeys => [
    for (final key in stored.keys)
      if (!HarvestMeasureKeys.all.contains(key)) key,
  ];
}

/// One visibility reading: the yards seen to the left and to the right at
/// one stop (TPWD's spotlight method; D61).
typedef VisibilityReading = ({num left, num right});

/// A `route_visibility` row: from [effectiveFrom] (null: from the
/// beginning), a route's visible acres, entered or worked out from
/// [readings] (D61).
final class RouteVisibilityInfo {
  const RouteVisibilityInfo({
    required this.stamps,
    required this.propertyId,
    required this.mapFeatureId,
    this.effectiveFromText,
    this.visibleAcres,
    this.readingsText,
    this.routeMiles,
    this.notes,
  });

  final CensusRowStamps stamps;
  String get id => stamps.id;
  bool get isDeleted => stamps.isDeleted;

  final String propertyId;

  /// The route, a line.
  final String mapFeatureId;

  /// The date as stored, `YYYY-MM-DD` or null.
  final String? effectiveFromText;

  final double? visibleAcres;

  /// The readings as stored: JSON text or null.
  final String? readingsText;
  final double? routeMiles;
  final String? notes;

  /// The first day the row holds, a date-only UTC value (D2), or null when
  /// it holds from the beginning or its stored date isn't a real date.
  DateTime? get effectiveFrom =>
      effectiveFromText == null ? null : readWorkDate(effectiveFromText!);

  /// The stored date when it isn't a real date (`2026-02-30`), or null.
  String? get unreadableDate =>
      effectiveFromText != null && effectiveFrom == null
      ? effectiveFromText
      : null;

  /// The readings, or null for "no readings": none stored, an empty list,
  /// or anything that isn't a list of pairs of finite numbers of zero or
  /// more yards (6.2: the entered acres apply, else none). Worked out on
  /// each read; [readingsText] is kept.
  List<VisibilityReading>? get readings => readVisibilityReadings(readingsText);
}

/// [text], `route_visibility.readings` as stored, as a list of readings,
/// or null for "no readings" (see [RouteVisibilityInfo.readings]). Never
/// throws.
List<VisibilityReading>? readVisibilityReadings(String? text) {
  if (text == null) return null;
  Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (decoded is! List<Object?> || decoded.isEmpty) return null;
  final readings = <VisibilityReading>[];
  for (final item in decoded) {
    if (item case [final num left, final num right]
        when _isYards(left) && _isYards(right)) {
      readings.add((left: left, right: right));
    } else {
      return null;
    }
  }
  return List.unmodifiable(readings);
}

bool _isYards(num value) => value.isFinite && value >= 0;

/// A `property_species` row: a species on the property's list, or the
/// property's own species (D59).
final class PropertySpeciesInfo {
  const PropertySpeciesInfo({
    required this.stamps,
    required this.propertyId,
    required this.speciesKey,
    this.name,
    this.speciesGroup,
    this.listed,
  });

  final CensusRowStamps stamps;
  String get id => stamps.id;
  bool get isDeleted => stamps.isDeleted;

  final String propertyId;

  /// The species key as stored: a catalog key or `custom.` and a UUID.
  final String speciesKey;

  /// A custom species' name; null for a catalog species.
  final String? name;

  /// A custom species' group key as stored, known or not.
  final String? speciesGroup;

  /// Shown in pickers (true), not (false), or the file's default (null).
  final bool? listed;

  /// Whether [speciesKey] is a property's own species' key.
  bool get isCustom => isCustomSpeciesKey(speciesKey);
}
