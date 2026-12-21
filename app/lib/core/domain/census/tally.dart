/// The tally (S07-9; D58, D62; design 6.1, "The tally" and "A count in
/// progress"): its words, the banner's line, the top line, the undo bar,
/// "Set the count"'s rule, and the ledger that shows a tap's number before
/// its line is read back.
///
/// Pure Dart: dates and times come in as values (a date and the minutes
/// after midnight), so nothing here reads the clock or the time zone.
library;

import '../formatting.dart' show formatMonthDay, formatTimeOfDay;
import 'census_records.dart' show CensusClassKeys;
import 'census_validation.dart'
    show maxCensusCount, readWholeNumber, wholeNumberRangeMessage;
import 'count_lines.dart';
import 'count_texts.dart' show durationText;

/// The tally's words (the backlog's "Texts and labels", "Starting,
/// tallying and finishing a count").
abstract final class TallyTexts {
  /// The count's form (AC1).
  static const startCounting = 'Start counting';

  /// The form of a saved count that has a start time, and the Entry
  /// screen's first button for the count in progress (AC1, AC13).
  static const continueCounting = 'Continue counting';

  /// The tile's chip for the count in progress (AC13).
  static const inProgress = 'In progress';

  /// The banner's button (AC11).
  static const bannerContinue = 'Continue';

  /// The tooltip of "+ Species" (AC6).
  static const countAnotherSpecies = 'Count another species';

  /// The bottom row's button that adds a species (S08-3, C3).
  static const species = 'Species';

  /// "Set the count" (AC5, AC6).
  static const setTitle = 'Set the count';
  static const cancel = 'Cancel';
  static const set = 'Set';

  /// "Finish" and its question (AC9).
  static const finish = 'Finish';
  static const finishTitle = 'Finish this count?';
  static const keepCounting = 'Keep counting';

  /// The undo bar's button (AC4).
  static const undo = 'Undo';

  /// A tap whose write fails (AC3); the number steps back.
  static const tapFailed = "That tap couldn't be saved.";

  /// A failed "Set the count", "Finish" or "Undo".
  static const countFailed = "The count couldn't be saved.";

  /// "The end time is saved as 11:52 PM. You can add the weather and notes
  /// next."
  static String finishMessage(int endMinute) =>
      'The end time is saved as ${formatTimeOfDay(endMinute)}. You can add '
      'the weather and notes next.';
}

/// The four buttons' classes, in order (Q255): the main species' buck,
/// doe, fawn and unidentified.
const tallyButtonClasses = [
  CensusClassKeys.adultMale,
  CensusClassKeys.adultFemale,
  CensusClassKeys.young,
  CensusClassKeys.unidentified,
];

/// The class a chip counts (Q255): one line of `unidentified` a tap
/// ("Count" for a species counted with the `count` label set).
const tallyChipClass = CensusClassKeys.unidentified;

/// The banner on Home, Entries and a new count's form (AC11, AC12): "Count
/// in progress · North Loop · started 9:42 PM"; with [propertyName] (the
/// count's property, when it isn't the current one) first; without
/// [routeName], the route left out; started on a [date] other than
/// [today], "started Aug 12, 9:42 PM"; with no [startMinute], no "started"
/// part. [date] and [today] are calendar dates (their own year, month and
/// day are read).
String countBannerText({
  String? propertyName,
  String? routeName,
  required DateTime date,
  required DateTime today,
  int? startMinute,
}) {
  final sameDay =
      date.year == today.year &&
      date.month == today.month &&
      date.day == today.day;
  final started = switch (startMinute) {
    null => null,
    final minute when sameDay => 'started ${formatTimeOfDay(minute)}',
    final minute =>
      'started ${formatMonthDay(date)}, ${formatTimeOfDay(minute)}',
  };
  return [
    'Count in progress',
    ?_named(propertyName),
    ?_named(routeName),
    ?started,
  ].join(' · ');
}

String? _named(String? name) =>
    name == null || name.trim().isEmpty ? null : name;

/// The tally's top line (AC7): "North Loop · 1 h 12 min · 47 white-tailed
/// deer"; without [routeName], the route left out; without
/// [elapsedMinutes] (no start time), the time left out. [counted] is the
/// four buttons' total with the main species' word ("47 white-tailed
/// deer").
String tallyTopLine({
  String? routeName,
  int? elapsedMinutes,
  required String counted,
}) => [
  ?_named(routeName),
  if (elapsedMinutes != null)
    durationText(elapsedMinutes < 0 ? 0 : elapsedMinutes),
  counted,
].join(' · ');

/// The undo bar's line for the last tap (AC4): the class or the species
/// ([label]) and the count after the tap ([undoBarCount]): "Doe · 12",
/// "Feral hog · 6".
String undoBarText(String label, int countAfter) => '$label · $countAfter';

/// The number the undo bar names after a tap of [speciesKey] and
/// [classKey], read from the totals shown with the tap counted ([shown]):
/// a button's tap names its class's count, the button's number ("Doe ·
/// 12"); a chip's tap ([chip]) names the species' total, the chip's
/// number ("Feral hog · 6" beside the chip "Feral hog 6", though its
/// `unidentified` lines hold 3; S07-26).
int undoBarCount(
  SurveyTotals shown,
  String speciesKey,
  String classKey, {
  required bool chip,
}) => chip ? shown.speciesTotal(speciesKey) : shown.count(speciesKey, classKey);

/// The number "Set the count" reads from [text]: an empty field is 0
/// (an empty cell is 0, "Fields and their rules"); null when it isn't a
/// whole number.
int? readSetCount(String text) {
  if (text.replaceAll(',', '').trim().isEmpty) return 0;
  return readWholeNumber(text);
}

/// "Set the count"'s error as typed (AC5, AC6): a whole number from [min]
/// to 9,999, else "Enter a whole number from 0 to 9,999" (with [min] in
/// place of 0: a chip's species total can't go below what its other
/// classes hold, "Enter a whole number from 3 to 9,999", Q255).
String? setCountError(String text, {int min = 0}) {
  final value = readSetCount(text);
  if (value == null || value < min || value > maxCensusCount) {
    return wholeNumberRangeMessage(min, maxCensusCount);
  }
  return null;
}

// ---------------------------------------------------------------------------
// The ledger (AC3, AC4; design risk 2)

/// One tap made in the tally: a species and class, and the id of the
/// line its write makes (a UUID v4 made with the tap, so the line is known
/// before the write answers).
final class TallyTap {
  TallyTap._(this.speciesKey, this.classKey, this.lineId);

  final String speciesKey;
  final String classKey;
  final String lineId;

  /// Whether its write has committed.
  bool get committed => _committed;
  var _committed = false;

  /// Whether "Undo" was tapped for it: its line is to be removed, once
  /// committed when it wasn't yet.
  bool get undone => _undone;
  var _undone = false;

  @override
  String toString() => 'TallyTap($speciesKey/$classKey, $lineId)';
}

/// What the tally shows while writes are on their way (design risk 2: the
/// number changes first, the write follows): the survey's live lines as
/// read, with each tap whose line isn't read back yet added, and each line
/// whose "Undo" isn't done and read back yet taken away. A failed write is
/// taken out, so its number steps back.
///
/// A tap counts once whatever comes first, its write's answer or its line
/// read back: its line's id is known from the tap.
final class TallyLedger {
  /// Taps whose lines aren't read back yet, not undone, in order.
  final _adds = <TallyTap>[];

  /// Lines being undone, until their delete is written and read back.
  final _undoing = <String>{};

  /// Of [_undoing], those whose delete is written.
  final _undoWritten = <String>{};

  /// Whether nothing is on its way.
  bool get settled => _adds.isEmpty && _undoing.isEmpty;

  /// A tap of [speciesKey] and [classKey] whose write makes line [lineId]:
  /// shown at once.
  TallyTap tap(String speciesKey, String classKey, String lineId) {
    final tap = TallyTap._(speciesKey, classKey, lineId);
    _adds.add(tap);
    return tap;
  }

  /// [tap]'s write committed. When [tap] was undone meanwhile
  /// ([TallyTap.undone]), the caller now removes its line.
  void committed(TallyTap tap) => tap._committed = true;

  /// [tap]'s write was refused or failed: its number steps back.
  void failed(TallyTap tap) {
    _adds.remove(tap);
    _undoing.remove(tap.lineId);
    _undoWritten.remove(tap.lineId);
  }

  /// "Undo" of [tap]: it shows as gone at once. Returns its line's id to
  /// remove now, or null while its write is still on its way (the caller
  /// removes it once [committed]).
  String? undo(TallyTap tap) {
    tap._undone = true;
    _adds.remove(tap);
    _undoing.add(tap.lineId);
    return tap._committed ? tap.lineId : null;
  }

  /// Line [lineId]'s delete is written: once the lines are read without
  /// it, it settles. Until then it shows as gone, so lines read before the
  /// delete and handed out after it never bring it back.
  void undoDone(String lineId) {
    if (_undoing.contains(lineId)) _undoWritten.add(lineId);
  }

  /// Line [lineId]'s "Undo" was refused or failed: it shows again.
  void undoFailed(String lineId) {
    _undoing.remove(lineId);
    _undoWritten.remove(lineId);
  }

  /// The survey's lines as read now: taps read back and undos written and
  /// read back are settled.
  void observe(Iterable<CountLine> lines) {
    final live = {
      for (final line in lines)
        if (!line.deleted) line.id,
    };
    _adds.removeWhere((tap) => live.contains(tap.lineId));
    final gone = [
      for (final id in _undoWritten)
        if (!live.contains(id)) id,
    ];
    _undoWritten.removeAll(gone);
    _undoing.removeAll(gone);
  }

  /// The totals to show: [lines] (the survey's lines as read), less the
  /// undos on their way, with the taps on their way.
  SurveyTotals shown(Iterable<CountLine> lines) {
    final live = [
      for (final line in lines)
        if (!line.deleted) line,
    ];
    final ids = {for (final line in live) line.id};
    return countTotals([
      for (final line in live)
        if (!_undoing.contains(line.id)) line,
      for (final tap in _adds)
        if (!ids.contains(tap.lineId))
          CountLine(
            id: tap.lineId,
            speciesKey: tap.speciesKey,
            classKey: tap.classKey,
            count: 1,
          ),
    ]);
  }
}
