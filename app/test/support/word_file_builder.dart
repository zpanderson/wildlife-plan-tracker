import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Word files made for the reader's tests (S14-2), with invented answers:
/// small ones built here byte by byte, where a test needs what LibreOffice
/// doesn't write, or a file that is wrong in one place.
///
/// The files in `test/support/word/` are whole ones: one invented form
/// saved by LibreOffice as `.doc` and `.docx`, and each again with a
/// password.

/// A form field of a `.doc`'s text: its marks, code and [result].
String docField(String result, {String code = ' FORMTEXT \x01'}) =>
    '\x13$code\x14$result\x15';

/// A run of a `.doc`'s text, in UTF-16 or as [bytes] in Windows 1252.
final class DocPiece {
  DocPiece(String text)
    : wide = true,
      count = text.length,
      bytes = _utf16(text);

  DocPiece.windows1252(this.bytes) : wide = false, count = bytes.length;

  final bool wide;
  final int count;
  final List<int> bytes;
}

/// The characters from [from], [count] of them, have [properties], a list
/// of Word's property modifiers. The text must be one UTF-16 piece.
typedef DocRun = ({int from, int count, List<int> properties});

/// The byte where the text starts in the `WordDocument` stream.
const docTextStart = 1024;

/// A `.doc` holding [pieces], each stream in full sectors of
/// 2^[sectorShift] bytes.
Uint8List buildDoc(
  List<DocPiece> pieces, {
  List<DocRun> runs = const [],
  List<String> fonts = const [],
  int sectorShift = 9,
  int ident = 0xA5EC,
  int flags = 0x0200,
  int? characters,
  Map<String, List<int>> embedded = const {},
}) => buildCompoundFile(
  buildDocStreams(
    pieces,
    runs: runs,
    fonts: fonts,
    ident: ident,
    flags: flags,
    characters: characters,
  ),
  sectorShift: sectorShift,
  embedded: embedded,
);

/// The two streams of [buildDoc].
Map<String, List<int>> buildDocStreams(
  List<DocPiece> pieces, {
  List<DocRun> runs = const [],
  List<String> fonts = const [],
  int ident = 0xA5EC,
  int flags = 0x0200,
  int? characters,
}) {
  final main = BytesBuilder()..add(Uint8List(docTextStart));
  final starts = [0];
  final places = <int>[];
  for (final piece in pieces) {
    places.add(piece.wide ? main.length : (main.length * 2) | 0x40000000);
    main.add(piece.bytes);
    starts.add(starts.last + piece.count);
  }
  final pieceTable = [
    for (final start in starts) ..._le32(start),
    for (final place in places) ...[0, 0, ..._le32(place), 0, 0],
  ];
  final clx = [2, ..._le32(pieceTable.length), ...pieceTable];
  final fontTable = [
    ..._le16(fonts.length),
    ..._le16(0),
    for (final font in fonts) ...[
      39 + 2 * font.length + 2,
      ...Uint8List(39),
      ..._utf16(font),
      0,
      0,
    ],
  ];
  // One page of character properties, at the stream's second 512 bytes.
  final pages = runs.isEmpty
      ? const <int>[]
      : [..._le32(0), ..._le32(0x7FFFFFFF), ..._le32(1)];

  final bytes = main.toBytes();
  final data = ByteData.sublistView(bytes)
    ..setUint16(0, ident, Endian.little)
    ..setUint16(2, 0xC1, Endian.little)
    ..setUint16(10, flags, Endian.little)
    ..setUint32(76, characters ?? starts.last, Endian.little);
  final table = <int>[];
  for (final (index, part) in [(33, clx), (15, fontTable), (12, pages)]) {
    data
      ..setUint32(154 + 8 * index, table.length, Endian.little)
      ..setUint32(158 + 8 * index, part.length, Endian.little);
    table.addAll(part);
  }
  if (runs.isNotEmpty) {
    final page = ByteData.sublistView(bytes, 512, 1024);
    // Each run, and an unmarked one after it.
    final count = runs.length * 2;
    page.setUint8(511, count);
    var at = 508;
    for (final (i, run) in runs.indexed) {
      final from = docTextStart + run.from * 2;
      page
        ..setUint32(8 * i, from, Endian.little)
        ..setUint32(8 * i + 4, from + run.count * 2, Endian.little)
        ..setUint32(8 * i + 8, from + run.count * 2, Endian.little);
      at = (at - run.properties.length - 1) & ~1;
      assert(at > 5 * count + 4, 'the runs fit one page');
      page
        ..setUint8(4 * (count + 1) + 2 * i, at ~/ 2)
        ..setUint8(at, run.properties.length);
      for (final (j, byte) in run.properties.indexed) {
        page.setUint8(at + 1 + j, byte);
      }
    }
  }
  return {'WordDocument': bytes, '1Table': table};
}

/// The property modifiers for text deleted while changes were tracked, and
/// for symbol [code] of font number [font].
const deletedProperties = [0x00, 0x08, 1];
List<int> symbolProperties(int font, int code) => [
  0x09,
  0x6A,
  ..._le16(font),
  ..._le16(code),
];

/// A compound file of [streams], each padded to at least 4096 bytes, with
/// [embedded] streams in a folder of their own listed after them. Its first
/// sector is the table of sectors.
Uint8List buildCompoundFile(
  Map<String, List<int>> streams, {
  int sectorShift = 9,
  Map<String, List<int>> embedded = const {},
}) {
  final size = 1 << sectorShift;
  final all = [...streams.entries, ...embedded.entries];
  final sectorsOf = [
    for (final stream in all)
      ((stream.value.length < 4096 ? 4096 : stream.value.length) / size).ceil(),
  ];
  // The root, the streams, and a folder when there are embedded ones.
  final entries = 1 + all.length + (embedded.isEmpty ? 0 : 1);
  final directorySectors = (entries * 128 / size).ceil();
  final total = 1 + directorySectors + sectorsOf.fold<int>(0, (a, b) => a + b);
  assert(total <= size ~/ 4, 'one table sector is enough');

  final bytes = Uint8List(size * (total + 1));
  final data = ByteData.sublistView(bytes);
  void u16(int at, int value) => data.setUint16(at, value, Endian.little);
  void u32(int at, int value) => data.setUint32(at, value, Endian.little);
  const none = 0xFFFFFFFF;
  const last = 0xFFFFFFFE;
  bytes.setAll(0, const [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]);
  u16(26, sectorShift == 9 ? 3 : 4);
  u16(28, 0xFFFE);
  u16(30, sectorShift);
  u16(32, 6);
  u32(44, 1); // table sectors
  u32(48, 1); // the directory's first
  u32(56, 4096);
  u32(60, last);
  u32(68, last);
  u32(76, 0);
  for (var i = 1; i < 109; i++) {
    u32(76 + 4 * i, none);
  }
  for (var i = 0; i < size ~/ 4; i++) {
    u32(size + 4 * i, none);
  }
  u32(size, 0xFFFFFFFD);
  void chain(int first, int count) {
    for (var i = 0; i < count; i++) {
      u32(size * 1 + 4 * (first + i), i == count - 1 ? last : first + i + 1);
    }
  }

  chain(1, directorySectors);
  void entry(
    int number,
    String name, {
    required int type,
    int right = none,
    int child = none,
    int start = last,
    int length = 0,
  }) {
    final at = size * 2 + number * 128;
    bytes.setAll(at, _utf16(name));
    u16(at + 64, name.length * 2 + 2);
    bytes[at + 66] = type;
    u32(at + 68, none);
    u32(at + 72, right);
    u32(at + 76, child);
    u32(at + 116, start);
    u32(at + 120, length);
  }

  entry(0, 'Root Entry', type: 5, child: 1);
  final folder = all.length + 1;
  var first = 1 + directorySectors;
  for (final (i, stream) in all.indexed) {
    final lastOfFolder = i == streams.length - 1 || i == all.length - 1;
    entry(
      i + 1,
      stream.key,
      type: 2,
      right: !lastOfFolder
          ? i + 2
          : i == streams.length - 1 && embedded.isNotEmpty
          ? folder
          : none,
      start: first,
      length: stream.value.length < 4096 ? 4096 : stream.value.length,
    );
    bytes.setAll(size * (first + 1), stream.value);
    chain(first, sectorsOf[i]);
    first += sectorsOf[i];
  }
  if (embedded.isNotEmpty) {
    entry(folder, 'ObjectPool', type: 1, child: streams.length + 1);
  }
  return bytes;
}

/// A form field of a `.docx`: its marks, code and [result], as runs.
String docxField(String result, {String code = ' FORMTEXT '}) =>
    '<w:r><w:fldChar w:fldCharType="begin"/></w:r>'
    '<w:r><w:instrText xml:space="preserve">$code</w:instrText></w:r>'
    '<w:r><w:fldChar w:fldCharType="separate"/></w:r>$result'
    '<w:r><w:fldChar w:fldCharType="end"/></w:r>';

/// A run of a `.docx`'s text; [text] is XML.
String docxRun(String text) =>
    '<w:r><w:t xml:space="preserve">$text</w:t></w:r>';

/// `word/document.xml` with [body] in it.
Uint8List documentXml(String body) => utf8.encode(
  '<?xml version="1.0" encoding="UTF-8"?>\n'
  '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/'
  '2006/main"><w:body>$body</w:body></w:document>',
);

/// A zip of [files].
Uint8List buildZip(Map<String, List<int>> files) {
  final archive = Archive();
  files.forEach((name, bytes) => archive.add(ArchiveFile.bytes(name, bytes)));
  return ZipEncoder().encodeBytes(archive);
}

/// A `.docx` with [body] as its document's body.
Uint8List buildDocx(String body) => buildZip({
  '[Content_Types].xml': utf8.encode('<Types/>'),
  'word/document.xml': documentXml(body),
});

List<int> _le16(int value) => [value & 0xFF, value >> 8 & 0xFF];
List<int> _le32(int value) => [..._le16(value), ..._le16(value >> 16)];
List<int> _utf16(String text) => [
  for (final unit in text.codeUnits) ..._le16(unit),
];
