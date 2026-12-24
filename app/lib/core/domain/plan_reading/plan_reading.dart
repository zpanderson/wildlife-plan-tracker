/// What a filled plan form says (S14-3; plan-reading design 3 and 6.2; D94
/// to D96): suggestions for the plan and the property, each with the plan's
/// own words, for the person to check. Nothing here is saved.
library;

import '../activity.dart';
import '../practice_unit.dart';
import 'plan_answers.dart';
import 'plan_form.dart';

/// What came of reading a file.
enum PlanReadOutcome {
  /// It is a plan form the app knows, and was read.
  read,

  /// It is pictures of pages, to read only when the person asks.
  scan,

  /// It is no plan form the app knows.
  otherForm,

  /// It couldn't be opened: damaged, or it needs a password.
  unreadable,

  /// It is a scan the person asked to read, and none of its pages was clear
  /// enough, or could be placed on the form: [PlanReading.pagesNotRead] says
  /// which.
  unclear,

  /// It is another kind of file than its name says, such as rich text named
  /// `.doc`: it may be the form, but the app can't tell (S14-4).
  otherKind,
}

/// How far a value can be trusted (D95).
enum ReadCertainty {
  /// Exactly what the plan says, and valid: it starts ticked.
  exact,

  /// Valid, but to be checked first: it starts unticked, with why.
  unsure,

  /// Only the plan's words: they gave no value the app can use.
  asWritten,
}

/// A value for one of the app's fields.
final class ReadValue {
  const ReadValue({
    required this.target,
    required this.field,
    required this.asWritten,
    this.value,
    String? shown,
    this.why,
  }) : shown = shown ?? value;

  /// The app's field. Several values can share [PlanField.planActivities],
  /// [PlanField.planTargetSpecies] or [PlanField.propertyAdditionalCounties]:
  /// one for each activity, species or county.
  final PlanField target;

  /// The form's field it was read from: its part and label say where.
  final PlanFormField field;

  /// The plan's own words.
  final String asWritten;

  /// The value as the app's field takes it, already passed by the field's
  /// own validation: text and years as typed, acres as plain digits, a
  /// county's FIPS code, an ecoregion's key, and an activity's and a high
  /// fence's stored name. Null when the words gave none.
  final String? value;

  /// [value] as a person reads it: "Llano", "Habitat control".
  final String? shown;

  /// Why it doesn't start ticked, as a sentence; null when it does.
  final String? why;

  ReadCertainty get certainty => _certainty(value, why);

  @override
  String toString() =>
      'ReadValue(${target.column}: $value, "$asWritten", $why)';
}

/// A practice the plan names.
final class ReadPractice {
  const ReadPractice({
    required this.activity,
    required this.items,
    required this.choices,
    required this.words,
    this.amount,
    this.why,
  });

  /// Its activity on the form.
  final Activity activity;

  /// The form's items it was read from: two or more when they are one
  /// practice in the app.
  final List<PlanFormItem> items;

  /// The catalog practices it can be: one, or two or three to pick from.
  final List<String> choices;

  /// The practice, or null when the person has to pick.
  String? get catalogKey => choices.length == 1 ? choices.single : null;

  /// Its target amount, or null when the plan gives nothing for it.
  final ReadAmount? amount;

  /// What else the plan says about it: its dates, its "Additional
  /// Information" and its other words, in the form's order.
  final List<ReadWords> words;

  /// Why it doesn't start ticked, as a sentence; null when it does.
  final String? why;

  ReadCertainty get certainty => _certainty(catalogKey, why);

  @override
  String toString() => 'ReadPractice($choices, $amount, $words, $why)';
}

/// A practice's target amount.
final class ReadAmount {
  const ReadAmount({
    required this.unit,
    required this.written,
    this.value,
    this.why,
  });

  /// The practice's own unit.
  final PracticeUnit unit;

  /// The plan's amounts: several add up to [value].
  final List<ReadWords> written;

  /// The amount, already passed by the field's own validation. Null when
  /// the words gave none.
  final double? value;

  /// Why it doesn't start ticked, as a sentence; null when it does.
  final String? why;

  ReadCertainty get certainty => _certainty(value, why);

  @override
  String toString() => 'ReadAmount($value $unit, $written, $why)';
}

ReadCertainty _certainty(Object? value, String? why) => value == null
    ? ReadCertainty.asWritten
    : why == null
    ? ReadCertainty.exact
    : ReadCertainty.unsure;

/// Words of the plan that fill nothing, to show as they are.
final class ReadWords {
  const ReadWords({
    required this.text,
    this.part,
    this.field,
    this.label,
    this.ticked = false,
  });

  /// What was written. For a ticked box it is the tick.
  final String text;

  /// The form's part they are in, when that is known.
  final PlanFormPart? part;

  /// The form's field, or null for text in no field, or in a part that
  /// doesn't match the form.
  final PlanFormField? field;

  /// The form's wording for it, or null for text in no field.
  final String? label;

  /// Whether it is a ticked box, so [label] says it all.
  final bool ticked;

  /// Which of a practice's words they are, or null.
  PracticeWords? get kind => field?.target?.beside;

  @override
  String toString() => ticked ? '[x] $label' : '${label ?? ''} "$text"';
}

/// What one file says.
final class PlanReading {
  const PlanReading({
    required this.readBy,
    required PlanForm this.form,
    required this.answered,
    this.values = const [],
    this.practices = const [],
    this.mismatches = const [],
    this.alsoWritten = const [],
    this.unplaced = const [],
    this.partsNotRead = const [],
    this.partsPartlyRead = const [],
    this.pagesNotRead = const [],
  }) : outcome = PlanReadOutcome.read;

  /// A file nothing was read from.
  const PlanReading.notRead(this.outcome, {this.pagesNotRead = const []})
    : assert(outcome != PlanReadOutcome.read),
      readBy = null,
      form = null,
      answered = 0,
      values = const [],
      practices = const [],
      mismatches = const [],
      alsoWritten = const [],
      unplaced = const [],
      partsNotRead = const [],
      partsPartlyRead = const [];

  final PlanReadOutcome outcome;
  final PlanReadBy? readBy;

  /// The form it is, or null when it wasn't read.
  final PlanForm? form;

  /// How many of the form's fields are filled in, in the parts that were
  /// read.
  final int answered;

  /// The plan's and the property's values, in the form's order.
  final List<ReadValue> values;

  /// The practices, in the form's order.
  final List<ReadPractice> practices;

  /// Activities with a practice ticked in Part VIII that aren't ticked in
  /// Part V: shown, never resolved (O18). Their practices start unticked.
  final List<Activity> mismatches;

  /// Everything else that is written on the form, in its order: read, but
  /// the app has no field for it.
  final List<ReadWords> alsoWritten;

  /// What is written on the form that couldn't be read as any field's
  /// answer, in its order (D14-2): a PDF's or a scan's words that are in no
  /// field's place, and a Word file's answers in [partsNotRead]. The app may
  /// well have a field for them, so the person has to look. Each has its
  /// part of the form, when that is known.
  final List<ReadWords> unplaced;

  /// The parts whose fields or wording aren't the form's, from which
  /// nothing was read (D96). What is written in them is in [unplaced].
  final List<PlanFormPart> partsNotRead;

  /// The parts some of whose fields couldn't be read, by a reader that finds
  /// each by its place (D14-2). An answer can be missing from them with no
  /// words in [unplaced].
  final List<PlanFormPart> partsPartlyRead;

  /// A scan's pages that nothing was read from, and why.
  final List<PlanPageNotRead> pagesNotRead;
}
