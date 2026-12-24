/// A filled plan form's answers as a reader finds them (S14-3; plan-reading
/// design 6.4), before the app knows what any of them means: the input of
/// `readPlan`.
library;

import 'word_fields.dart';

/// How a form's answers were read.
enum PlanReadBy {
  /// The Word file's fields: what was typed, exactly.
  word,

  /// A PDF's text, by its place. A wrapped answer can lose a space.
  pdf,

  /// A picture's text, as the phone recognized it.
  scan,
}

/// One field's answer.
final class PlanAnswer {
  const PlanAnswer({
    required this.number,
    required this.text,
    this.before = '',
  });

  /// From a Word file, its place among the file's fields, from 1: a file
  /// with a field deleted has other numbers than the form after it. From a
  /// PDF or a scan, the form's own number, since the reader found it by the
  /// form's wording.
  final int number;

  /// What is in it, as typed. Blank when it is empty.
  final String text;

  /// The wording between the field before it and this one, for a Word file:
  /// how the app knows the field is the form's.
  final String before;
}

/// Text that is in no field, from a PDF or a scan.
final class PlanLooseText {
  const PlanLooseText(this.text, {this.after});

  final String text;

  /// The form's number of the field it comes after, when that is known.
  final int? after;
}

/// Why nothing was read from a page of a scan.
enum PlanPageProblem {
  /// Too blurred, too small or too dark to be sure of.
  unclear,

  /// It isn't a page of the form: it has next to none of its wording, or
  /// says which other form it is.
  notTheForm,

  /// Its words don't say which way up it is.
  turned,

  /// It has some of the form's wording, but not enough to place it.
  unsure,

  /// It couldn't be opened, or the recognizer didn't finish.
  failed,
}

/// Page [page], from 1, of a scan's [of], that nothing was read from. For
/// one of several photos, [photo] is its name.
typedef PlanPageNotRead = ({
  int page,
  int of,
  PlanPageProblem problem,
  String? photo,
});

/// A filled form's answers.
final class PlanAnswers {
  const PlanAnswers({
    required this.readBy,
    required this.fields,
    this.after = '',
    this.loose = const [],
    this.elsewhere = const {},
    this.pagesNotRead = const [],
    this.disagreeing = const {},
  });

  /// A Word file's fields and the wording between them (S14-2).
  PlanAnswers.word(WordFieldsRead read)
    : this(
        readBy: PlanReadBy.word,
        fields: [
          for (final field in read.fields)
            PlanAnswer(
              number: field.number,
              text: field.text,
              before: field.before,
            ),
        ],
        after: read.outside.last,
      );

  final PlanReadBy readBy;

  /// In order. A Word file gives every one of its fields, empty or not. A
  /// PDF or a scan leaves out a field it couldn't read, which is not the
  /// same as an empty one.
  final List<PlanAnswer> fields;

  /// A Word file's wording after its last field.
  final String after;

  /// Text in no field. A Word file's is found in the wording between its
  /// fields, so its reader leaves this empty.
  final List<PlanLooseText> loose;

  /// The numbers of the form's fields that aren't in the file at all, when
  /// it is known to be only some pages of the form, such as a photo of one.
  final Set<int> elsewhere;

  /// A scan's pages that nothing was read from.
  final List<PlanPageNotRead> pagesNotRead;

  /// The numbers of the form's fields that two photos of one page give
  /// different answers for. [fields] has the clearer photo's.
  final Set<int> disagreeing;
}
