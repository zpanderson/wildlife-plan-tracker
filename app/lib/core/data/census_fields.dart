/// What a census form gives the write path (S07-4; D41, D57): a survey's
/// or a harvest record's fields, their blocking rules (S07-3 AC12; D11,
/// D64) by column, and the columns a Save writes: on an update, only those
/// whose value the form changed.
///
/// These are a form's values, not rows: a stored row is read as
/// `CensusSurveyInfo` or `HarvestInfo` (`census_mappers.dart`).
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/activity.dart';
import '../domain/census/census_records.dart';
import '../domain/census/census_validation.dart';
import '../domain/number_input.dart' show numberText;
import '../domain/text_input.dart' show maxLengthError;
import '../domain/write_refusal.dart';
import 'database.dart';

/// The detail row a census entry has (D57): a survey or a harvest record.
sealed class CensusDetailFields {
  const CensusDetailFields();

  /// The blocking rules' errors (S07-3 AC12), by the column they read; a
  /// column that passes is absent.
  Map<String, String> errors();
}

/// Throws [WriteRefused] with the reason `invalid` (D11, D45) for the
/// first of [errors] whose column is in [columns] (every column when
/// null), naming the column and its error, for a developer reading a log.
void refuseInvalid(Map<String, String> errors, {Iterable<String>? columns}) {
  final checked = columns?.toSet();
  for (final MapEntry(key: column, value: error) in errors.entries) {
    if (checked != null && !checked.contains(column)) continue;
    throw WriteRefused(WriteRefusalReason.invalid, '$column: $error');
  }
}

/// [value] for a whole-number rule, which reads text: null passes.
String? _whole(int? value, String? Function(String) rule) =>
    value == null ? null : rule('$value');

/// [value] for a decimal rule, which reads text: null passes.
String? _decimal(double? value, String? Function(String) rule) =>
    value == null ? null : rule(numberText(value));

/// [now] when it differs from [opened], else absent (D41).
Value<T> _ifChanged<T>(T now, T opened) =>
    now == opened ? const Value.absent() : Value(now);

// ---------------------------------------------------------------------------
// A survey

/// A `census_surveys` row's fields as a form gives them (design 6.2): a
/// spotlight count, an incidental observation or another survey. The
/// date, observers, notes, route and photos are the entry's (D57).
final class SurveyFields extends CensusDetailFields {
  const SurveyFields({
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

  /// `spotlight`, `incidental` or `custom` ([CensusMethods]); set once.
  final String method;

  /// Another survey's name.
  final String? methodName;

  /// Minutes after midnight (D2). An end before the start is a count that
  /// ended after midnight (O78).
  final int? startMinute;
  final int? endMinute;
  final String? observedFrom;
  final int? temperatureF;
  final int? windMph;
  final String? windDirection;
  final int? cloudCoverPct;
  final String? weatherNotes;

  /// "Fields and their rules": a custom survey's name is required and
  /// every name has 100 characters at most; times of day; temperature,
  /// wind and cloud cover in their ranges; weather notes 200 characters at
  /// most. A word (`observed_from`, `wind_direction`) is never checked
  /// against a list (D17).
  @override
  Map<String, String> errors() => {
    if (method.trim().isEmpty) 'method': 'no method',
    'method_name': ?(method == CensusMethods.custom
        ? surveyNameError(methodName ?? '')
        : methodName == null
        ? null
        : maxLengthError(methodName!, maxSurveyNameLength)),
    'start_minute': ?countTimeError(startMinute),
    'end_minute': ?countTimeError(endMinute),
    'temperature_f': ?_whole(temperatureF, temperatureError),
    'wind_mph': ?_whole(windMph, windError),
    'cloud_cover_pct': ?_whole(cloudCoverPct, cloudCoverError),
    'weather_notes': ?(weatherNotes == null
        ? null
        : weatherNotesError(weatherNotes!)),
  };

  /// Every column, for a new row (`property_id`, `log_entry_id` and the id
  /// are the caller's).
  CensusSurveysCompanion get values => CensusSurveysCompanion(
    method: Value(method),
    methodName: Value(methodName),
    startMinute: Value(startMinute),
    endMinute: Value(endMinute),
    observedFrom: Value(observedFrom),
    temperatureF: Value(temperatureF),
    windMph: Value(windMph),
    windDirection: Value(windDirection),
    cloudCoverPct: Value(cloudCoverPct),
    weatherNotes: Value(weatherNotes),
  );

  /// The columns whose value differs from [opened]'s, with this value
  /// (D41). The method is set once and never among them.
  CensusSurveysCompanion changesFrom(SurveyFields opened) =>
      CensusSurveysCompanion(
        methodName: _ifChanged(methodName, opened.methodName),
        startMinute: _ifChanged(startMinute, opened.startMinute),
        endMinute: _ifChanged(endMinute, opened.endMinute),
        observedFrom: _ifChanged(observedFrom, opened.observedFrom),
        temperatureF: _ifChanged(temperatureF, opened.temperatureF),
        windMph: _ifChanged(windMph, opened.windMph),
        windDirection: _ifChanged(windDirection, opened.windDirection),
        cloudCoverPct: _ifChanged(cloudCoverPct, opened.cloudCoverPct),
        weatherNotes: _ifChanged(weatherNotes, opened.weatherNotes),
      );
}

// ---------------------------------------------------------------------------
// A harvest record

/// A `harvest_records` row's fields as a form gives them (design 6.2): one
/// animal, or a bag of one kind. The date, the hunter and the location are
/// the entry's (D57).
final class HarvestFields extends CensusDetailFields {
  const HarvestFields({
    required this.speciesKey,
    this.quantity = 1,
    this.sex,
    this.ageYears,
    this.ageClass,
    this.weightLb,
    this.weightKind,
    this.lactating,
    this.measurements = const {},
  });

  final String speciesKey;
  final int quantity;

  /// `male`, `female` ([HarvestSexes]) or null: not recorded.
  final String? sex;
  final double? ageYears;
  final String? ageClass;
  final double? weightLb;
  final String? weightKind;
  final bool? lactating;

  /// The measures the form shows, by permanent key ([HarvestMeasureKeys]):
  /// a point count as a whole number, an inch measure as typed. A measure
  /// that isn't here isn't recorded (a cleared one's key is removed).
  final Map<String, num> measurements;

  /// "Fields and their rules": a species; the number harvested 1 to 999;
  /// a sex the CHECK takes; the age, the weight and each measure in their
  /// ranges and decimals. A measure whose key this build doesn't know is
  /// only checked to be a finite number.
  @override
  Map<String, String> errors() => {
    'species_key': ?harvestSpeciesError(
      speciesKey.trim().isEmpty ? null : speciesKey,
    ),
    'quantity': ?harvestQuantityError('$quantity'),
    if (sex != null && !HarvestSexes.all.contains(sex))
      'sex': 'not one of ${HarvestSexes.all}',
    'age_years': ?_decimal(ageYears, ageError),
    'weight_lb': ?_decimal(weightLb, weightError),
    'measurements': ?_measurementsError(measurements),
  };

  /// Every column, for a new row: the measures as a JSON object.
  HarvestRecordsCompanion get values => HarvestRecordsCompanion(
    speciesKey: Value(speciesKey),
    quantity: Value(quantity),
    sex: Value(sex),
    ageYears: Value(ageYears),
    ageClass: Value(ageClass),
    weightLb: Value(weightLb),
    weightKind: Value(weightKind),
    lactating: Value(_yesNo(lactating)),
    measurements: Value(jsonEncode(measurements)),
  );

  /// The columns whose value differs from [opened]'s, with this value
  /// (D41). The age and its class, and the weight and its kind, merge
  /// whole (design 6.2's groups): a change to either writes both.
  /// `measurements` is left to [measuresChangedFrom].
  HarvestRecordsCompanion changesFrom(HarvestFields opened) {
    final age = ageYears != opened.ageYears || ageClass != opened.ageClass;
    final weight =
        weightLb != opened.weightLb || weightKind != opened.weightKind;
    return HarvestRecordsCompanion(
      speciesKey: _ifChanged(speciesKey, opened.speciesKey),
      quantity: _ifChanged(quantity, opened.quantity),
      sex: _ifChanged(sex, opened.sex),
      ageYears: age ? Value(ageYears) : const Value.absent(),
      ageClass: age ? Value(ageClass) : const Value.absent(),
      weightLb: weight ? Value(weightLb) : const Value.absent(),
      weightKind: weight ? Value(weightKind) : const Value.absent(),
      lactating: _ifChanged(_yesNo(lactating), _yesNo(opened.lactating)),
    );
  }

  /// The measures whose value differs from [opened]'s: each key with its
  /// value now, or null where it was cleared.
  Map<String, num?> measuresChangedFrom(HarvestFields opened) => {
    for (final key in {...opened.measurements.keys, ...measurements.keys})
      if (measurements[key] != opened.measurements[key]) key: measurements[key],
  };
}

int? _yesNo(bool? value) => value == null ? null : (value ? 1 : 0);

/// The first measure out of its range or decimals, or null.
String? _measurementsError(Map<String, num> measurements) {
  for (final MapEntry(:key, :value) in measurements.entries) {
    final error = !value.isFinite
        ? 'not a number'
        : switch (key) {
            HarvestMeasureKeys.pointsLeft ||
            HarvestMeasureKeys.pointsRight => antlerPointsError('$value'),
            HarvestMeasureKeys.grossScoreIn => grossScoreError(
              numberText(value),
            ),
            HarvestMeasureKeys.insideSpreadIn ||
            HarvestMeasureKeys.mainBeamLeftIn ||
            HarvestMeasureKeys.mainBeamRightIn ||
            HarvestMeasureKeys.baseLeftIn ||
            HarvestMeasureKeys.baseRightIn => antlerInchesError(
              numberText(value),
            ),
            _ => null,
          };
    if (error != null) return '$key: $error';
  }
  return null;
}

/// [storedText], `harvest_records.measurements` as stored, with [changes]
/// applied: a key set to its new value, or removed where it is null. Every
/// other key is kept as stored, known or not, whatever its value (D16,
/// design 6.2: never a rebuilt object). Stored text that isn't an object
/// (the CHECK makes it impossible) starts from `{}`.
String applyMeasureChanges(String storedText, Map<String, num?> changes) {
  final stored = HarvestMeasurements.read(storedText);
  final next = Map<String, Object?>.of(stored.stored);
  for (final MapEntry(:key, :value) in changes.entries) {
    if (value == null) {
      next.remove(key);
    } else {
      next[key] = value;
    }
  }
  return jsonEncode(next);
}

// ---------------------------------------------------------------------------
// The entry a detail row belongs to

/// The live entry [entryId] that a detail row may be written to (AC2;
/// design 6.2's registry rules): its activity is `census`, and it has no
/// live detail of another kind: a harvest record when [forSurvey], else a
/// survey; or a nest box check (S17-1). Throws [WriteRefused]: `gone` when
/// there is no such live entry, `invalid` otherwise. Writes nothing.
Future<LogEntry> entryForDetail(
  AppDatabase db,
  String entryId, {
  required bool forSurvey,
}) async {
  final entry =
      await (db.select(db.logEntries)
            ..where((e) => e.id.equals(entryId) & e.deletedAt.isNull()))
          .getSingleOrNull();
  if (entry == null) {
    throw WriteRefused(WriteRefusalReason.gone, 'no live entry $entryId');
  }
  if (entry.activity != Activity.census) {
    throw WriteRefused(
      WriteRefusalReason.invalid,
      "entry $entryId's activity is ${entry.activity.name}, not census",
    );
  }
  final other = forSurvey
      ? await (db.select(db.harvestRecords)..where(
              (h) => h.logEntryId.equals(entryId) & h.deletedAt.isNull(),
            ))
            .get()
      : await (db.select(db.censusSurveys)..where(
              (s) => s.logEntryId.equals(entryId) & s.deletedAt.isNull(),
            ))
            .get();
  if (other.isNotEmpty) {
    throw WriteRefused(
      WriteRefusalReason.invalid,
      'entry $entryId already has a '
      '${forSurvey ? 'harvest record' : 'survey'}',
    );
  }
  final l = db.entryFeatures;
  final checks =
      await (db.select(db.nestBoxChecks).join([
            innerJoin(l, l.id.equalsExp(db.nestBoxChecks.entryFeatureId)),
          ])..where(
            l.logEntryId.equals(entryId) & db.nestBoxChecks.deletedAt.isNull(),
          ))
          .get();
  if (checks.isNotEmpty) {
    throw WriteRefused(
      WriteRefusalReason.invalid,
      'entry $entryId already has nest box checks',
    );
  }
  return entry;
}
