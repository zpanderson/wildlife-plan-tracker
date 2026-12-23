import 'dart:convert';

import '../../domain/plan_reading/word_fields.dart';

/// Ends a reading with [reason]. Caught by `readWordBytes`, so it never
/// leaves `core/reading/`.
final class WordReadStopped implements Exception {
  const WordReadStopped(this.reason);

  final WordNotReadReason reason;
}

/// Throws [WordReadStopped] as damaged unless [ok].
void checkWord(bool ok) {
  if (!ok) throw const WordReadStopped(WordNotReadReason.damaged);
}

/// Word's characters for where a field begins, where its result starts and
/// where it ends. A `.doc` holds them in its text; the `.docx` reader makes
/// them from `w:fldChar`.
const fieldBegin = 0x13;
const fieldSeparator = 0x14;
const fieldEnd = 0x15;

/// The most text and the most fields read. TPWD's plan form has 25,000
/// characters and 556 fields; past these a file isn't a filled form.
const maxWordCharacters = 5000000;
const maxWordFields = 20000;

/// Splits a Word document's characters, given one at a time in order, into
/// its text form fields' answers and the text outside them.
///
/// Only FORMTEXT fields count. Any other field (a link, a page number) is
/// as printed: its result is text where it stands, its code is left out. A
/// field inside an answer is part of that answer.
final class FieldScan {
  final _open = <_OpenField>[];
  final _answers = <StringBuffer>[];
  final _outside = [StringBuffer()];
  var _count = 0;

  static final _formText = RegExp(r'^\s*FORMTEXT\b', caseSensitive: false);

  /// Whether the next character is part of a field's code.
  bool get inCode => _open.isNotEmpty && !_open.last.separated;

  /// Adds a character, as Word's `.doc` codes it (a UTF-16 unit).
  void add(int unit) {
    if (++_count > maxWordCharacters) {
      throw const WordReadStopped(WordNotReadReason.tooLarge);
    }
    switch (unit) {
      case fieldBegin:
        final around = _open.lastOrNull;
        _open.add(
          _OpenField(
            visible: around == null || (around.visible && around.separated),
            answer: around?.answer,
          ),
        );
      case fieldSeparator:
        if (inCode) _startResult(_open.last);
      case fieldEnd:
        if (_open.isEmpty) return;
        if (inCode) _startResult(_open.last);
        _open.removeLast();
      // A paragraph's, table cell's, line's, page's and column's end.
      case 0x0D || 0x07 || 0x0B || 0x0C || 0x0E || 0x0A:
        _write(0x0A);
      case 0x1E: // A hyphen that doesn't break.
        _write(0x2D);
      case 0x09:
        _write(unit);
      default:
        // Below a space: pictures, notes and other marks; 0x1F is a hyphen
        // shown only at a line's end.
        if (unit >= 0x20) _write(unit);
    }
  }

  void _startResult(_OpenField field) {
    field.separated = true;
    if (!field.visible || field.answer != null) return;
    if (!_formText.hasMatch(field.code.toString())) return;
    if (_answers.length == maxWordFields) {
      throw const WordReadStopped(WordNotReadReason.tooLarge);
    }
    _answers.add(field.answer = StringBuffer());
    _outside.add(StringBuffer());
  }

  void _write(int unit) {
    final field = _open.lastOrNull;
    if (field == null) {
      _outside.last.writeCharCode(unit);
    } else if (!field.separated) {
      // The code's first word says what the field is.
      if (field.code.length < 64) field.code.writeCharCode(unit);
    } else if (field.visible) {
      (field.answer ?? _outside.last).writeCharCode(unit);
    }
  }

  /// What was read. A field left open is a damaged file: the text after it
  /// can't be told from its answer.
  WordFieldsRead finish() {
    checkWord(_open.isEmpty);
    return WordFieldsRead(
      answers: [for (final answer in _answers) _answer('$answer')],
      outside: [for (final text in _outside) _wording('$text')],
    );
  }

  static String _answer(String text) =>
      _wellFormed(trimUnits(text, const {0x2002}));

  static final _space = RegExp(r'\s+');

  static String _wording(String text) => _wellFormed(
    text.trim().replaceAllMapped(
      _space,
      (match) => match[0]!.contains('\n') ? '\n' : ' ',
    ),
  );

  /// [text] with half a surrogate pair as U+FFFD: Flutter's `Text` throws
  /// on one.
  static String _wellFormed(String text) => utf8.decode(utf8.encode(text));
}

/// [text] without the [units] at its ends. A pattern for the end would try
/// again from each unit of a long run, which a crafted file could make take
/// hours.
String trimUnits(String text, Set<int> units) {
  var from = 0;
  var to = text.length;
  while (from < to && units.contains(text.codeUnitAt(from))) {
    from++;
  }
  while (to > from && units.contains(text.codeUnitAt(to - 1))) {
    to--;
  }
  return text.substring(from, to);
}

final class _OpenField {
  _OpenField({required this.visible, required this.answer});

  /// Whether its result is shown: false inside another field's code.
  final bool visible;

  /// The answer its result belongs to, or null for text outside.
  StringBuffer? answer;

  final code = StringBuffer();
  var separated = false;
}

/// The character a symbol inserted from [font] at [code] shows, when it is
/// one a box is ticked or crossed with; otherwise U+FFFD, or [code] itself
/// where it is an ordinary character.
int symbolUnit(String font, int code) {
  if (code >= 0x20 && code < 0xE000 && !font.startsWith('Wingdings')) {
    return code;
  }
  return switch ((font, code & 0xFF)) {
    ('Wingdings', 0xFB) || ('Wingdings 2', 0x4F) => 0x2717, // ballot X
    ('Wingdings', 0xFC) || ('Wingdings 2', 0x50) => 0x2713, // check mark
    ('Wingdings', 0xFD) || ('Wingdings 2', 0x51) => 0x2612, // box with X
    ('Wingdings', 0xFE) || ('Wingdings 2', 0x52) => 0x2611, // checked box
    ('Wingdings', 0xA8) || ('Wingdings 2', 0xA3) => 0x2610, // empty box
    _ => 0xFFFD,
  };
}
