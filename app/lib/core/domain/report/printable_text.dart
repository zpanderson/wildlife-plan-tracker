/// Text the report's fonts can print (S06-10 AC9; design 6.7,
/// "Characters"; P7).
///
/// A character the font lacks would print as nothing, or as an empty box,
/// so it is replaced with "?" and reported, for the review screen's advice
/// to list (S06-6, S06-8). Which characters a font has is read from the
/// font file itself ([FontMetrics]).
library;

import 'font_metrics.dart';

/// A character the font lacks, and where it was.
final class UnprintableCharacter {
  const UnprintableCharacter(this.index, this.character);

  /// Its offset in the original text, in UTF-16 code units (a Dart
  /// string's index).
  final int index;

  /// The character as it was: one Unicode code point.
  final String character;

  @override
  bool operator ==(Object other) =>
      other is UnprintableCharacter &&
      other.index == index &&
      other.character == character;

  @override
  int get hashCode => Object.hash(index, character);

  @override
  String toString() =>
      'U+${character.runes.single.toRadixString(16).toUpperCase().padLeft(4, '0')} at $index';
}

/// A character that won't print, and where it is: "Brush Management,
/// Additional Information" on the form (`unprintablePlaces`), "Work by
/// activity, Feb 3, 2026" in the evidence sections (`layoutReport`, S06-21).
typedef UnprintablePlace = ({String character, String where});

/// [text] as the font can print it, and what was replaced.
final class PrintableText {
  PrintableText(this.text, List<UnprintableCharacter> replaced)
    : replaced = List.unmodifiable(replaced);

  /// The text with each character the font lacks replaced by "?".
  final String text;

  /// What was replaced, in order; empty when nothing was.
  final List<UnprintableCharacter> replaced;
}

/// The replacement for a character the font lacks.
const unprintableReplacement = '?';

/// Replaces each character of [text] that [font] lacks with "?" and returns
/// what it replaced and where; the rest is unchanged. A typed line break
/// (`\n`, `\r`) is kept: it starts a line, it isn't printed.
PrintableText printableText(String text, FontMetrics font) {
  // Most texts print whole: they are returned as they are, unbuilt.
  StringBuffer? out;
  List<UnprintableCharacter>? replaced;
  var copied = 0;
  final runes = text.runes.iterator;
  while (runes.moveNext()) {
    final rune = runes.current;
    if (rune == 0x0A || rune == 0x0D || font.has(rune)) continue;
    final index = runes.rawIndex;
    (out ??= StringBuffer())
      ..write(text.substring(copied, index))
      ..write(unprintableReplacement);
    (replaced ??= []).add(UnprintableCharacter(index, runes.currentAsString));
    copied = index + runes.currentSize;
  }
  if (out == null) return PrintableText(text, const []);
  out.write(text.substring(copied));
  return PrintableText(out.toString(), replaced!);
}
