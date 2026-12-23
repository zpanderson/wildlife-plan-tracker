/// What reading a Word file's form fields gave (S14-2; plan-reading.md
/// 6.4): each field's text by its number, and the wording between fields.
/// It knows nothing of any particular form.
library;

/// Why a file wasn't read as a Word file.
enum WordNotReadReason {
  /// The file couldn't be opened on this phone.
  unreadable,

  /// A Word file that is damaged, cut short or empty.
  damaged,

  /// It needs a password.
  password,

  /// It holds more than a plan does, or than is safe to unpack.
  tooLarge,

  /// Saved by Word 95 or earlier.
  oldWord,

  /// Rich text (RTF), whatever its name says.
  richText,

  /// A web page (HTML), whatever its name says.
  webPage,

  /// Some other kind of file.
  notWord,
}

/// What reading a file gave.
sealed class WordReading {
  const WordReading();
}

/// The file wasn't read, for [reason].
final class WordNotRead extends WordReading {
  const WordNotRead(this.reason);

  final WordNotReadReason reason;

  @override
  bool operator ==(Object other) =>
      other is WordNotRead && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'WordNotRead(${reason.name})';
}

/// The file's text form fields, in document order.
final class WordFieldsRead extends WordReading {
  /// [answers] are the fields' texts; [outside] is the text before the
  /// first, between each two and after the last, so one longer.
  WordFieldsRead({required List<String> answers, required List<String> outside})
    : assert(outside.length == answers.length + 1),
      outside = List.unmodifiable(outside),
      fields = List.unmodifiable([
        for (final (i, text) in answers.indexed)
          WordField(
            number: i + 1,
            text: text,
            before: outside[i],
            after: outside[i + 1],
          ),
      ]);

  /// Empty for a Word file with no form fields.
  final List<WordField> fields;

  /// The text outside any field: `outside[i]` comes after field `i` and
  /// before field `i + 1`. Always one longer than [fields].
  ///
  /// Each run of white space is one space, or one line break where the run
  /// holds a line, paragraph or table cell's end, and the ends are trimmed,
  /// so the same form reads alike from a `.doc` and a `.docx`.
  final List<String> outside;
}

/// One text form field.
final class WordField {
  const WordField({
    required this.number,
    required this.text,
    required this.before,
    required this.after,
  });

  /// Its place among the file's fields, from 1.
  final int number;

  /// Its text as typed, each line or paragraph break a `\n`. Word's own
  /// filler for an empty field (en spaces) is left out.
  final String text;

  /// The wording between the field before and this one, and between this one
  /// and the next, as in [WordFieldsRead.outside].
  final String before;
  final String after;

  /// Whether nothing, or only white space, is in it.
  bool get isEmpty => text.trim().isEmpty;

  @override
  String toString() => 'WordField($number, "$text")';
}
