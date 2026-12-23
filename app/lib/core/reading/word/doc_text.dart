import 'dart:typed_data';

import '../../domain/plan_reading/word_fields.dart';
import 'compound_file.dart';
import 'field_scan.dart';

/// Reads the main text of a Word 97 to 2003 file ([MS-DOC]) into [scan]:
/// the method of `tool/forms/word_doc.py`, for its text alone.
///
/// The text is in pieces, each a run of the file's main stream in Windows
/// 1252 or UTF-16. Some of a character's properties change what it says, so
/// they are read too: deleted while changes were tracked (left out), and a
/// symbol from a font of symbols (its character is a stand-in, or means
/// something only in that font).
///
/// The bytes are untrusted. Throws `WordReadStopped`, or a `RangeError`
/// where an offset points outside its stream.
void scanDoc(CompoundFile file, FieldScan scan) {
  final main = file.stream('WordDocument');
  checkWord(main.length >= 34);
  final fib = ByteData.sublistView(main);
  final version = fib.getUint16(2, Endian.little);
  if (fib.getUint16(0, Endian.little) != 0xA5EC || version < 0xC1) {
    throw const WordReadStopped(WordNotReadReason.oldWord);
  }
  final flags = fib.getUint16(10, Endian.little);
  if (flags & 0x0100 != 0) {
    throw const WordReadStopped(WordNotReadReason.password);
  }
  final table = file.stream(flags & 0x0200 != 0 ? '1Table' : '0Table');

  /// Part [index] of the table stream, by the main stream's list of parts.
  Uint8List part(int index) {
    final from = fib.getUint32(154 + 8 * index, Endian.little);
    final length = fib.getUint32(158 + 8 * index, Endian.little);
    checkWord(from + length <= table.length);
    return Uint8List.sublistView(table, from, from + length);
  }

  final marks = _readMarks(main, part(12), fonts: () => _readFonts(part(15)));
  var left = fib.getUint32(76, Endian.little);
  for (final piece in _readPieces(part(33))) {
    if (left == 0) break;
    final count = piece.count < left ? piece.count : left;
    final width = piece.wide ? 2 : 1;
    checkWord(piece.from + count * width <= main.length);
    left -= count;
    var at = _lastAtOrBefore(marks, piece.from);
    for (var i = 0; i < count; i++) {
      final offset = piece.from + i * width;
      while (at + 1 < marks.length && marks[at + 1].from <= offset) {
        at++;
      }
      final mark = at >= 0 && offset < marks[at].to ? marks[at] : null;
      if (mark != null && mark.deleted) continue;
      final unit = piece.wide
          ? fib.getUint16(offset, Endian.little)
          : _windows1252[main[offset]] ?? main[offset];
      scan.add(
        mark?.symbol ??
            (mark != null && unit >> 8 == 0xF0
                ? symbolUnit(mark.font, unit)
                : unit),
      );
    }
  }
  checkWord(left == 0);
}

typedef _Piece = ({int from, int count, bool wide});

Iterable<_Piece> _readPieces(Uint8List bytes) sync* {
  final data = ByteData.sublistView(bytes);
  var at = 0;
  while (bytes[at] == 1) {
    at += 3 + data.getUint16(at + 1, Endian.little);
  }
  checkWord(bytes[at] == 2);
  final length = data.getUint32(at + 1, Endian.little);
  final from = at + 5;
  checkWord(length >= 4 && from + length <= bytes.length);
  final count = (length - 4) ~/ 12;
  final places = from + 4 * (count + 1);
  for (var i = 0; i < count; i++) {
    final start = data.getUint32(from + 4 * i, Endian.little);
    final end = data.getUint32(from + 4 * (i + 1), Endian.little);
    checkWord(end >= start);
    final place = data.getUint32(places + 8 * i + 2, Endian.little);
    final wide = place & 0x40000000 == 0;
    final offset = place & 0x3FFFFFFF;
    yield (from: wide ? offset : offset ~/ 2, count: end - start, wide: wide);
  }
}

/// The main stream's bytes from [from] to [to] are deleted text, stand for
/// [symbol], or are in [font], one of symbols.
typedef _Mark = ({int from, int to, bool deleted, int? symbol, String font});

const _propertyDeleted = 0x0800;
const _propertySymbol = 0x6A09;
const _propertyFont = 0x4A4F;
const _pageSize = 512;

/// The most marked runs kept. A plan has few or none, but a crafted file's
/// pages could list ten million.
const _maxMarks = 100000;

/// The marked runs, in order, from the character properties' pages, which
/// [pages] lists. No two start at the same place.
List<_Mark> _readMarks(
  Uint8List main,
  Uint8List pages, {
  required List<String> Function() fonts,
}) {
  if (pages.length < 12) return const [];
  final marks = <_Mark>[];
  final list = ByteData.sublistView(pages);
  final count = (pages.length - 4) ~/ 8;
  // Each page is its own part of the stream.
  checkWord(count <= main.length ~/ _pageSize);
  late final fontNames = fonts();
  String fontName(int? font) =>
      font == null || font >= fontNames.length ? '' : fontNames[font];
  for (var i = 0; i < count; i++) {
    final number = list.getUint32(4 * (count + 1) + 4 * i, Endian.little);
    final start = number * _pageSize;
    checkWord(start + _pageSize <= main.length);
    final page = ByteData.sublistView(main, start, start + _pageSize);
    final runs = page.getUint8(_pageSize - 1);
    for (var run = 0; run < runs; run++) {
      final at = page.getUint8(4 * (runs + 1) + run) * 2;
      if (at == 0) continue;
      final length = page.getUint8(at);
      final (:deleted, :symbol, :font) = _readProperties(
        ByteData.sublistView(page, at + 1, at + 1 + length),
      );
      final name = fontName(font);
      if (!deleted && symbol == null && !name.startsWith('Wingdings')) {
        continue;
      }
      if (marks.length == _maxMarks) {
        throw const WordReadStopped(WordNotReadReason.tooLarge);
      }
      marks.add((
        from: page.getUint32(4 * run, Endian.little),
        to: page.getUint32(4 * run + 4, Endian.little),
        deleted: deleted,
        symbol: symbol == null
            ? null
            : symbolUnit(fontName(symbol.font), symbol.code),
        font: name,
      ));
    }
  }
  marks.sort((a, b) => a.from.compareTo(b.from));
  return [
    for (final (i, mark) in marks.indexed)
      if (i == 0 || mark.from != marks[i - 1].from) mark,
  ];
}

({bool deleted, ({int font, int code})? symbol, int? font}) _readProperties(
  ByteData bytes,
) {
  var deleted = false;
  int? font;
  ({int font, int code})? symbol;
  var at = 0;
  while (at + 2 <= bytes.lengthInBytes) {
    final property = bytes.getUint16(at, Endian.little);
    at += 2;
    // The top three bits give the length of its value.
    final length = switch (property >> 13) {
      0 || 1 => 1,
      2 || 4 || 5 => 2,
      3 => 4,
      7 => 3,
      _ => at < bytes.lengthInBytes ? 1 + bytes.getUint8(at) : 1,
    };
    if (at + length > bytes.lengthInBytes) break;
    if (property == _propertyDeleted) {
      deleted = bytes.getUint8(at) == 1;
    } else if (property == _propertyFont) {
      font = bytes.getUint16(at, Endian.little);
    } else if (property == _propertySymbol) {
      symbol = (
        font: bytes.getUint16(at, Endian.little),
        code: bytes.getUint16(at + 2, Endian.little),
      );
    }
    at += length;
  }
  return (deleted: deleted, symbol: symbol, font: font);
}

/// The font table's names, in order.
List<String> _readFonts(Uint8List bytes) {
  if (bytes.length < 4) return const [];
  final data = ByteData.sublistView(bytes);
  final names = <String>[];
  final count = data.getUint16(0, Endian.little);
  var at = 4;
  while (names.length < count && at < bytes.length) {
    final end = at + 1 + bytes[at];
    if (end > bytes.length) break;
    final name = StringBuffer();
    for (var i = at + 40; i + 2 <= end; i += 2) {
      final unit = data.getUint16(i, Endian.little);
      if (unit == 0) break;
      name.writeCharCode(unit);
    }
    names.add('$name');
    at = end;
  }
  return names;
}

/// The index of the last of [marks] starting at or before [offset], or -1.
int _lastAtOrBefore(List<_Mark> marks, int offset) {
  var low = 0;
  var high = marks.length;
  while (low < high) {
    final middle = (low + high) ~/ 2;
    if (marks[middle].from <= offset) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  return low - 1;
}

/// Windows 1252 where it isn't Latin-1.
const _windows1252 = <int, int>{
  0x80: 0x20AC, 0x82: 0x201A, 0x83: 0x0192, 0x84: 0x201E, 0x85: 0x2026, //
  0x86: 0x2020, 0x87: 0x2021, 0x88: 0x02C6, 0x89: 0x2030, 0x8A: 0x0160,
  0x8B: 0x2039, 0x8C: 0x0152, 0x8E: 0x017D, 0x91: 0x2018, 0x92: 0x2019,
  0x93: 0x201C, 0x94: 0x201D, 0x95: 0x2022, 0x96: 0x2013, 0x97: 0x2014,
  0x98: 0x02DC, 0x99: 0x2122, 0x9A: 0x0161, 0x9B: 0x203A, 0x9C: 0x0153,
  0x9E: 0x017E, 0x9F: 0x0178,
};
