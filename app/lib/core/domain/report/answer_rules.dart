/// A year's answers to the annual report (S06-4; RPT-9, RPT-10, D11, D50,
/// D55; reports design 6.2, 6.4, 6.6, 6.10): which keys take an answer,
/// the values each can hold, which ones "Start from last year" copies, and
/// the one validation the editor and the repository both call (D11).
///
/// Three kinds of key take an answer:
///
/// - a field of the form's file (`pwd888.part3.member`): its kind, its
///   options and its `carry` come from the file;
/// - the package's choice of a document, `package.document.<documentId>`:
///   `yes` or `no`, carried (design 6.4, 6.6);
/// - whether a plan practice belongs in one of the items that list its
///   catalog key, `<form>.item_for.<catalogKey>.<itemKey>`: `yes` or `no`,
///   as a check box, carried (design 6.6).
///
/// Built to the design at `76e82ff` (6.2 "What a value holds", 6.4, 6.6
/// and section 9), where the architect answered Q228; the owner's
/// acceptance of D50's amendment (Q232) is pending. Every stored name here
/// is permanent (D6) and listed in `wire_names_test.dart`; a different
/// answer changes these constants and their tests.
library;

import '../text_input.dart';
import 'form_definition.dart';

/// A check box's stored answer when it is checked (design 6.2, D6).
const answerYes = 'yes';

/// A check box's stored answer when it is cleared on purpose.
const answerNo = 'no';

/// The values a check box, a package document's choice and an `item_for`
/// answer can hold.
const checkAnswerValues = [answerYes, answerNo];

/// A `choice` answered "neither box, on purpose" (design 6.2, Q228 (a)):
/// the empty value. A check box is never empty: its "on purpose" is `no`.
const choiceNeither = '';

/// The first segment of the package's answers (design 6.4): answers about
/// the year's package rather than one of the form's fields.
const packageKeySegment = 'package';

/// What starts a package document's answer: `package.document.<id>`.
const packageDocumentKeyPrefix = '$packageKeySegment.document.';

/// The answer saying whether document [documentId] goes into the year's
/// package: `yes` or `no` (design 6.4). An entry's documents are in unless
/// answered `no`; the property's own are out unless answered `yes` (S06-5
/// AC7).
String packageDocumentKey(String documentId) =>
    '$packageDocumentKeyPrefix$documentId';

/// The document id of a package document's answer [key], or null when
/// [key] isn't one.
String? packageDocumentIdOf(String key) {
  if (!key.startsWith(packageDocumentKeyPrefix)) return null;
  final id = key.substring(packageDocumentKeyPrefix.length);
  return id.isEmpty || id.contains('.') ? null : id;
}

/// The answer saying whether the plan's practice with [catalogKey] belongs
/// in item [itemKey] of [form] this year (design 6.6, Q228 (b)): `yes` or
/// `no`, such as
/// `pwd888.item_for.riparian_wetland_management.habitat.riparian_management`.
/// The third segment is the catalog key, which has no dot; the rest is the
/// item's key.
String itemForKey(FormDefinition form, String catalogKey, String itemKey) =>
    '${form.form}.$itemForSegment.$catalogKey.$itemKey';

/// The catalog key and item key of an `item_for` answer's [key] on [form],
/// or null when [key] isn't of that shape. Whether the form has the pair
/// is [answerSpec]'s to say.
({String catalogKey, String itemKey})? itemForPartsOf(
  FormDefinition form,
  String key,
) {
  final prefix = '${form.form}.$itemForSegment.';
  if (!key.startsWith(prefix)) return null;
  final rest = key.substring(prefix.length);
  final dot = rest.indexOf('.');
  if (dot <= 0 || dot == rest.length - 1) return null;
  return (catalogKey: rest.substring(0, dot), itemKey: rest.substring(dot + 1));
}

/// The items of [form] that list catalog practice [catalogKey], in the
/// form's order, when there are two or more: the practice may belong in
/// any of them (design 6.6). Empty when one item or none lists it.
List<FormItem> candidateItems(FormDefinition form, String catalogKey) {
  final items = [
    for (final item in form.allItems)
      if (item.catalogKeys.contains(catalogKey)) item,
  ];
  return items.length < 2 ? const [] : items;
}

/// What an answer's key takes: its kind, the values it can hold, and
/// whether "Start from last year" copies it.
final class AnswerSpec {
  const AnswerSpec({
    required this.kind,
    this.values = const [],
    required this.carry,
    this.field,
  });

  /// A check box, a choice, or a blank ([FormFieldKind.text] or
  /// [FormFieldKind.longText]); never [FormFieldKind.unknown].
  final FormFieldKind kind;

  /// For a check box or a choice, the values it can hold, in order: `yes`
  /// and `no`, or a choice's option keys then the empty value (Q228 (a)).
  /// Empty for a blank.
  final List<String> values;

  /// Whether "Start from last year" copies it (design 6.6).
  final bool carry;

  /// The form's field, or null for a package or `item_for` answer.
  final FormFieldDef? field;

  /// The longest answer, in user-perceived characters; null for a check
  /// box or a choice.
  int? get maxLength => switch (kind) {
    FormFieldKind.text => formTextMaxLength,
    FormFieldKind.longText => formLongTextMaxLength,
    _ => null,
  };

  /// Whether the answer is a blank's text (trimmed, any value up to
  /// [maxLength]), rather than one of [values].
  bool get isText => maxLength != null;

  @override
  String toString() => 'AnswerSpec(${kind.name}, carry: $carry)';
}

final _specs = Expando<Map<String, AnswerSpec>>('answer specs');

/// The form's own fields' specs by full key, worked out once per form.
Map<String, AnswerSpec> _fieldSpecs(FormDefinition form) => _specs[form] ??= {
  for (final field in form.allFields) field.fullKey: ?_fieldSpec(field),
};

AnswerSpec? _fieldSpec(FormFieldDef field) => switch (field.kind) {
  FormFieldKind.check => AnswerSpec(
    kind: FormFieldKind.check,
    values: checkAnswerValues,
    carry: field.carry,
    field: field,
  ),
  FormFieldKind.choice => AnswerSpec(
    kind: FormFieldKind.choice,
    // Q228 (a): a choice stores its option's key, or empty for neither.
    values: [for (final option in field.options) option.key, choiceNeither],
    carry: field.carry,
    field: field,
  ),
  FormFieldKind.text || FormFieldKind.longText => AnswerSpec(
    kind: field.kind,
    carry: field.carry,
    field: field,
  ),
  // A kind this build doesn't know is left for the user (D16): no answer
  // is written to it.
  FormFieldKind.unknown => null,
};

/// The spec of a package document's choice and of an `item_for` answer:
/// `yes` or `no`, as a check box, carried.
const _carriedCheckSpec = AnswerSpec(
  kind: FormFieldKind.check,
  values: checkAnswerValues,
  carry: true,
);

/// What answer [key] takes on [form], or null when this build doesn't know
/// the key: it is malformed, names no field of the form, names a field of a
/// kind this build doesn't know, or is an `item_for` answer whose item the
/// form doesn't have or doesn't list that catalog key in `catalogKeys`.
AnswerSpec? answerSpec(FormDefinition form, String key) {
  if (!isWellFormedFormKey(key)) return null;
  if (_fieldSpecs(form)[key] case final spec?) return spec;
  if (packageDocumentIdOf(key) != null) return _carriedCheckSpec;
  if (itemForPartsOf(form, key) case (:final catalogKey, :final itemKey)) {
    for (final item in form.allItems) {
      if (item.key == itemKey && item.catalogKeys.contains(catalogKey)) {
        return _carriedCheckSpec;
      }
    }
  }
  return null;
}

/// Why an answer is refused (design 6.10, D55). Each blocks a save with
/// `WriteRefused(invalid)` (D45); none is advice.
enum AnswerProblem {
  /// The key isn't a well-formed key.
  malformedKey,

  /// A well-formed key this build doesn't know ([answerSpec] is null): an
  /// answer to it would rewrite a row this build can only keep (D16).
  unknownKey,

  /// The report's year is after today's.
  futureYear,

  /// A blank's text is longer than its [AnswerSpec.maxLength].
  tooLong,

  /// A check box or choice given a value it can't hold.
  notAValue,
}

/// [value] as stored for [spec]: a blank's text trimmed (so "Blank on
/// purpose" is the empty text); a check box's or choice's value as given.
/// Null stays null ("Use the app's value").
String? cleanAnswer(AnswerSpec spec, String? value) =>
    value == null || !spec.isText ? value : value.trim();

/// Whether [value] is one [spec] can hold: null always is; a blank's text
/// when it has at most [AnswerSpec.maxLength] user-perceived characters
/// once trimmed (an emoji counts one); a check box's or choice's value when
/// it is one of [AnswerSpec.values], exactly.
AnswerProblem? answerValueProblem(AnswerSpec spec, String? value) {
  if (value == null) return null;
  if (spec.maxLength case final max?) {
    return characterCount(value.trim()) > max ? AnswerProblem.tooLong : null;
  }
  return spec.values.contains(value) ? null : AnswerProblem.notAValue;
}

/// The validation of one answer (D11): null when [value] may be written to
/// [key] for [year] on [form], else why not. [today] is today's local
/// calendar date; a year after its year is refused. Null [value] is "Use
/// the app's value" and takes any key this build knows. The editor calls
/// it to show a field's error and the repository calls it before every
/// write; changes from another phone skip it (D11).
AnswerProblem? answerProblem(
  FormDefinition form, {
  required String key,
  required String? value,
  required int year,
  required DateTime today,
}) {
  if (!isWellFormedFormKey(key)) return AnswerProblem.malformedKey;
  final spec = answerSpec(form, key);
  if (spec == null) return AnswerProblem.unknownKey;
  if (year > today.year) return AnswerProblem.futureYear;
  return answerValueProblem(spec, value);
}

/// Whether a stored [value] for [key] reads as an answer on [form]: it
/// isn't null, this build knows the key, and the value is one the key can
/// hold (D16, D50). Anything else is kept as stored and read as no answer.
bool readsAsAnswer(FormDefinition form, String key, String? value) {
  if (value == null) return false;
  final spec = answerSpec(form, key);
  return spec != null && answerValueProblem(spec, value) == null;
}
