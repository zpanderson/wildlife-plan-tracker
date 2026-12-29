/// What blocks a census save (S07-3 AC12; NFR-14, D11, D64; design 6.6's
/// first table, the backlog's "Fields and their rules"): one pure function
/// per field, called as the user types and again by the repository, each
/// returning the error under the field or null. Nothing else blocks:
/// every other census rule is advice.
///
/// Numbers are read as the app reads them (`readDecimal`: commas allowed,
/// no exponent); a whole-number field refuses a decimal point, even
/// "12.0". A repository checks a stored value by its text (`numberText`).
/// Fields whose error is an existing one reuse it: the date
/// (`entryDateError`), the observers or hunter (`performedByError`) and the
/// notes (`notesError`).
library;

import '../entry_validation.dart';
import '../formatting.dart';
import '../number_input.dart';
import '../text_input.dart';

// ---------------------------------------------------------------------------
// Limits

/// A count, a cell of the counts table or "Set the count": 0 to 9,999.
const maxCensusCount = 9999;

/// A custom survey's name, in characters.
const maxSurveyNameLength = 100;

/// A count's weather notes, in characters.
const maxWeatherNotesLength = 200;

/// A property's own species' name, in characters.
const maxCustomSpeciesNameLength = 60;

/// Temperature, °F.
const minTemperatureF = -60;
const maxTemperatureF = 140;

/// Wind, mph.
const maxWindMph = 200;

/// Cloud cover, %.
const maxCloudCoverPct = 100;

/// Number harvested.
const minHarvestQuantity = 1;
const maxHarvestQuantity = 999;

/// Age, years, one decimal (Q258).
const maxAgeYears = 40.0;

/// Weight, lb, one decimal.
const maxWeightLb = 3000.0;

/// Antler points, each side.
const maxAntlerPoints = 50;

/// Inside spread, main beams and base circumferences, inches, three
/// decimals (eighths).
const maxAntlerInches = 99.9;

/// Gross score, inches, three decimals (Q258).
const maxGrossScoreInches = 500.0;

/// Visible acres entered, two decimals.
const maxVisibleAcres = 999999.0;

/// A visibility reading, yards, each side.
const maxReadingYards = 999;

/// Miles driven while reading, two decimals.
const maxRouteMiles = 999.0;

/// Adults in a nest box or a bat house, which holds a colony (S17-3).
const maxBoxAdults = 99999;

/// Eggs, and young, in a box.
const maxBoxEggsOrYoung = 999;

/// A box's note, in characters.
const maxBoxNotesLength = 500;

/// The last minute of a day (D2).
const lastMinuteOfDay = 1439;

// ---------------------------------------------------------------------------
// Messages

/// "Enter a whole number from 0 to 9,999".
String wholeNumberRangeMessage(int min, int max) =>
    'Enter a whole number from ${formatNumber(min)} to ${formatNumber(max)}';

/// "Enter a number from 0 to 40".
String numberRangeMessage(num min, num max) =>
    'Enter a number from ${formatNumber(min)} to ${formatNumber(max)}';

/// "Use at most 1 decimal place", "Use at most 3 decimal places".
String decimalPlacesMessage(int places) =>
    'Use at most $places decimal place${places == 1 ? '' : 's'}';

/// A custom survey with no name.
const enterSurveyNameMessage = 'Enter a survey name';

/// A harvest record with no species.
const chooseSpeciesMessage = 'Choose a species';

/// A property's own species with no name (the existing wording).
const enterSpeciesNameMessage = 'Enter a name';

/// A time of day out of range. The time picker can't give one, so no form
/// shows it; a repository refuses such a value with it (D11).
const timeOfDayMessage = 'Enter a time of day';

/// A weight of 0 or less, or not a number.
const weightNotPositiveMessage = 'Enter a weight greater than 0';

/// Visible acres of 0 or less, or not a number.
const acresNotPositiveMessage = 'Enter acres greater than 0';

/// Miles of 0 or less, or not a number.
const milesNotPositiveMessage = 'Enter miles greater than 0';

// ---------------------------------------------------------------------------
// Readers

final _signedWhole = RegExp(r'^-?[0-9]+$');

/// [text] as a whole number, or null when it isn't one: commas and
/// surrounding spaces are ignored; one "-" in front is read only when
/// [signed] (Temperature alone: "-5" is -5, "-0" is 0); a decimal point,
/// even in "12.0", an exponent or other characters make it not one. A
/// number too long for an int reads as null too.
int? readWholeNumber(String text, {bool signed = false}) {
  final cleaned = text.replaceAll(',', '').trim();
  if (!_signedWhole.hasMatch(cleaned)) return null;
  final negative = cleaned.startsWith('-');
  if (negative && !signed) return null;
  final digits = negative ? cleaned.substring(1) : cleaned;
  if (digits.length > 15) return null;
  final value = int.parse(digits);
  return negative ? -value : value;
}

bool _isBlank(String text) => text.replaceAll(',', '').trim().isEmpty;

/// The error for a whole-number field from [min] to [max]: empty is valid
/// unless [required].
String? _wholeNumberError(
  String text, {
  required int min,
  required int max,
  bool required = false,
}) {
  if (_isBlank(text)) {
    return required ? wholeNumberRangeMessage(min, max) : null;
  }
  final value = readWholeNumber(text, signed: min < 0);
  if (value == null || value < min || value > max) {
    return wholeNumberRangeMessage(min, max);
  }
  return null;
}

/// The error for a number field from 0 to [max] with at most [places]
/// decimals; empty is valid.
String? _decimalError(String text, {required double max, required int places}) {
  if (_isBlank(text)) return null;
  final number = readDecimal(text);
  if (number == null || !isWithinMax(number.value, max)) {
    return numberRangeMessage(0, max);
  }
  if (number.decimalPlaces > places) return decimalPlacesMessage(places);
  return null;
}

/// The error for a number field over 0 and up to [max] with at most
/// [places] decimals; empty is valid.
String? _positiveError(
  String text, {
  required double max,
  required int places,
  required String notPositiveMessage,
}) => switch (readPositiveNumber(
  text,
  max: max,
  maxDecimalPlaces: places,
).error) {
  null => null,
  PositiveNumberError.notPositive => notPositiveMessage,
  PositiveNumberError.tooLarge => tooLargeMessage(max),
  PositiveNumberError.tooManyDecimals => decimalPlacesMessage(places),
};

// ---------------------------------------------------------------------------
// One function per field

/// A count (a cell of the counts table, "Set the count"): a whole number,
/// 0 to 9,999; an empty cell is 0.
String? censusCountError(String text) =>
    _wholeNumberError(text, min: 0, max: maxCensusCount);

/// A start or end time, in minutes after midnight: empty, or a time of day.
/// An end earlier than the start is valid: the count ended after midnight
/// (O78), so the two are never checked against each other.
String? countTimeError(int? minute) =>
    minute == null || (minute >= 0 && minute <= lastMinuteOfDay)
    ? null
    : timeOfDayMessage;

/// Another survey's name: required, 100 characters at most.
String? surveyNameError(String text) => text.trim().isEmpty
    ? enterSurveyNameMessage
    : maxLengthError(text, maxSurveyNameLength);

/// Temperature (°F): a whole number, -60 to 140; empty is not recorded.
String? temperatureError(String text) =>
    _wholeNumberError(text, min: minTemperatureF, max: maxTemperatureF);

/// Wind (mph): a whole number, 0 to 200.
String? windError(String text) =>
    _wholeNumberError(text, min: 0, max: maxWindMph);

/// Cloud cover (%): a whole number, 0 to 100.
String? cloudCoverError(String text) =>
    _wholeNumberError(text, min: 0, max: maxCloudCoverPct);

/// Weather notes: 200 characters at most.
String? weatherNotesError(String text) =>
    maxLengthError(text, maxWeatherNotesLength);

/// A harvest record's species: required.
String? harvestSpeciesError(String? speciesKey) =>
    speciesKey == null || speciesKey.isEmpty ? chooseSpeciesMessage : null;

/// Number harvested: a whole number, 1 to 999; required.
String? harvestQuantityError(String text) => _wholeNumberError(
  text,
  min: minHarvestQuantity,
  max: maxHarvestQuantity,
  required: true,
);

/// Age (years): 0 to 40, at most one decimal (Q258).
String? ageError(String text) =>
    _decimalError(text, max: maxAgeYears, places: 1);

/// Weight (lb): over 0, up to 3,000, at most one decimal.
String? weightError(String text) => _positiveError(
  text,
  max: maxWeightLb,
  places: 1,
  notPositiveMessage: weightNotPositiveMessage,
);

/// Antler points, left or right: a whole number, 0 to 50.
String? antlerPointsError(String text) =>
    _wholeNumberError(text, min: 0, max: maxAntlerPoints);

/// Inside spread, a main beam or a base circumference (in): 0 to 99.9, at
/// most three decimals (eighths).
String? antlerInchesError(String text) =>
    _decimalError(text, max: maxAntlerInches, places: 3);

/// Gross score (in): 0 to 500, at most three decimals (Q258).
String? grossScoreError(String text) =>
    _decimalError(text, max: maxGrossScoreInches, places: 3);

/// Visible acres: over 0, up to 999,999, at most two decimals. Whether the
/// field is needed is the measurement editor's (S07-6).
String? visibleAcresError(String text) => _positiveError(
  text,
  max: maxVisibleAcres,
  places: 2,
  notPositiveMessage: acresNotPositiveMessage,
);

/// A visibility reading, left or right: a whole number of yards, 0 to 999.
String? readingYardsError(String text) =>
    _wholeNumberError(text, min: 0, max: maxReadingYards);

/// Miles driven: over 0, up to 999, at most two decimals.
String? routeMilesError(String text) => _positiveError(
  text,
  max: maxRouteMiles,
  places: 2,
  notPositiveMessage: milesNotPositiveMessage,
);

/// A measurement's "In effect from": a real date not after [today], or
/// null for "From the beginning".
String? measurementDateError(DateTime? date, DateTime today) =>
    date == null ? null : entryDateError(date, today);

/// A property's own species' name: required, 60 characters at most.
String? customSpeciesNameError(String text) => text.trim().isEmpty
    ? enterSpeciesNameMessage
    : maxLengthError(text, maxCustomSpeciesNameLength);

/// Adults in a box: a whole number, 0 to 99,999; empty is not counted.
String? boxAdultsError(String text) =>
    _wholeNumberError(text, min: 0, max: maxBoxAdults);

/// Eggs, or young, in a box: a whole number, 0 to 999; empty is not counted.
String? boxEggsOrYoungError(String text) =>
    _wholeNumberError(text, min: 0, max: maxBoxEggsOrYoung);

/// A box's note: 500 characters at most.
String? boxNotesError(String text) => maxLengthError(text, maxBoxNotesLength);
