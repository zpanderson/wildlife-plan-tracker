import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/plan_reading/word_fields.dart';
import 'field_scan.dart';

/// The most a `.docx`'s text may unpack to. TPWD's plan form is 1.7 MB.
const maxDocumentXmlBytes = 20000000;

/// The most files a `.docx` may hold.
const _maxEntries = 10000;

/// Word's name for the text, and the one some services give it.
final _documentName = RegExp(r'^/?word/document\d*\.xml$');

/// Reads the main text of the `.docx` [bytes] into [scan].
///
/// The bytes are untrusted: only the document's own entry is unpacked, and
/// never past [maxDocumentXmlBytes]. Throws `WordReadStopped`, or what
/// `package:archive` throws.
void scanDocx(Uint8List bytes, FieldScan scan) =>
    scanDocumentXml(_unpackDocument(bytes), scan);

Uint8List _unpackDocument(Uint8List bytes) {
  final directory = ZipDirectory();
  ZipFileHeader? document;
  var entries = 0;
  for (final header in directory.headers(InputMemoryStream(bytes))) {
    if (++entries > _maxEntries) {
      throw const WordReadStopped(WordNotReadReason.tooLarge);
    }
    if (!_documentName.hasMatch(header.filename)) continue;
    checkWord(document == null);
    document = header;
  }
  checkWord(directory.filePosition >= 0 && entries > 0);
  if (document == null) throw const WordReadStopped(WordNotReadReason.notWord);

  final file = document.file!
    ..verify = true
    ..throwOnError = true;
  if (file.flags & 1 != 0) {
    throw const WordReadStopped(WordNotReadReason.password);
  }
  checkWord(
    file.unsupportedMethod == null &&
        (file.compressionMethod == CompressionType.none ||
            file.compressionMethod == CompressionType.deflate),
  );
  // Read after the entry's own header, whose size may stand in for the
  // directory's; package:archive unpacks no further than it.
  checkWord(file.uncompressedSize >= 0);
  if (file.uncompressedSize > maxDocumentXmlBytes) {
    throw const WordReadStopped(WordNotReadReason.tooLarge);
  }
  final output = OutputMemoryStream();
  file.decompress(output);
  return output.getBytes();
}

/// Elements whose content isn't the document's text as it stands: settings,
/// text deleted or moved away while changes were tracked, a text box (a
/// `.doc` keeps those apart too) and the copy of one for older programs.
const _skipped = {
  'w:pPr',
  'w:rPr',
  'w:del',
  'w:moveFrom',
  'w:txbxContent',
  'mc:Fallback',
};

/// Reads the text of `word/document.xml` into [scan]: a scan for the few
/// elements that hold it, not an XML reader. Throws `WordReadStopped`, or a
/// `FormatException` where the text isn't UTF-8.
void scanDocumentXml(Uint8List xml, FieldScan scan) {
  var at = 0;
  var started = false;
  var finished = false;

  /// The skipped element this is in, and how many of its name are open.
  String? skipping;
  var depth = 0;

  /// The text of the `w:t` or `w:instrText` this is in.
  StringBuffer? text;
  var keepSpaces = false;

  while (!finished) {
    final open = xml.indexOf(0x3C, at);
    checkWord(open >= 0 && open + 1 < xml.length);
    text?.write(_unescape(_utf8(xml, at, open)));
    if (_startsWith(xml, open, '<?')) {
      at = _after(xml, open, '?>');
      continue;
    }
    if (_startsWith(xml, open, '<!--')) {
      at = _after(xml, open + 4, '-->');
      continue;
    }
    if (_startsWith(xml, open, '<![CDATA[')) {
      at = _after(xml, open, ']]>');
      text?.write(_utf8(xml, open + 9, at - 3));
      continue;
    }
    // Word writes no document type, and one could define its own entities.
    checkWord(xml[open + 1] != 0x21);
    final close = _tagEnd(xml, open);
    at = close + 1;
    final ends = xml[open + 1] == 0x2F;
    final empty = !ends && xml[close - 1] == 0x2F;
    final from = ends ? open + 2 : open + 1;
    final to = empty ? close - 1 : close;
    var nameEnd = from;
    while (nameEnd < to && xml[nameEnd] > 0x20) {
      nameEnd++;
    }
    final name = String.fromCharCodes(xml, from, nameEnd);

    if (!started) {
      if (name != 'w:document') {
        throw const WordReadStopped(WordNotReadReason.notWord);
      }
      started = true;
      finished = empty;
      continue;
    }
    if (skipping != null) {
      if (name == skipping && !empty) depth += ends ? -1 : 1;
      if (depth == 0) skipping = null;
      continue;
    }
    if (ends) {
      switch (name) {
        case 'w:t' || 'w:instrText' when text != null:
          final value = keepSpaces ? '$text' : trimUnits('$text', _xmlSpaces);
          text = null;
          if (name == 'w:t' || scan.inCode) _addText(value, scan);
        case 'w:p':
          scan.add(0x0D);
        case 'w:document':
          finished = true;
      }
      continue;
    }
    if (!empty && _skipped.contains(name)) {
      skipping = name;
      depth = 1;
      continue;
    }
    String? attribute(String key) => _attribute(xml, nameEnd, to, key);
    switch (name) {
      case 'w:t' || 'w:instrText' when !empty:
        text = StringBuffer();
        keepSpaces = attribute('xml:space') == 'preserve';
      case 'w:fldChar':
        switch (attribute('w:fldCharType')) {
          case 'begin':
            scan.add(fieldBegin);
          case 'separate':
            scan.add(fieldSeparator);
          case 'end':
            scan.add(fieldEnd);
        }
      case 'w:br' || 'w:cr':
        scan.add(0x0D);
      case 'w:p' when empty:
        scan.add(0x0D);
      case 'w:tab' || 'w:ptab':
        scan.add(0x09);
      case 'w:noBreakHyphen':
        scan.add(0x1E);
      case 'w:sym':
        final code = int.tryParse(attribute('w:char') ?? '', radix: 16);
        scan.add(
          symbolUnit(
            attribute('w:font') ?? '',
            code == null || code > 0xFFFF ? 0xFFFD : code,
          ),
        );
    }
  }
}

/// Adds a text's characters. A line break in the XML itself is a space, and
/// no character is taken as one of Word's own marks.
void _addText(String text, FieldScan scan) {
  for (final unit in text.codeUnits) {
    scan.add(unit < 0x20 && unit != 0x09 ? 0x20 : unit);
  }
}

String _utf8(Uint8List xml, int from, int to) =>
    utf8.decode(Uint8List.sublistView(xml, from, to));

bool _startsWith(Uint8List xml, int at, String pattern) {
  if (at + pattern.length > xml.length) return false;
  for (var i = 0; i < pattern.length; i++) {
    if (xml[at + i] != pattern.codeUnitAt(i)) return false;
  }
  return true;
}

/// Just after the next [pattern] from [at].
int _after(Uint8List xml, int at, String pattern) {
  final first = pattern.codeUnitAt(0);
  var found = xml.indexOf(first, at);
  while (found >= 0 && !_startsWith(xml, found, pattern)) {
    found = xml.indexOf(first, found + 1);
  }
  checkWord(found >= 0);
  return found + pattern.length;
}

/// The `>` that ends the tag at [open], not one in a quoted value.
int _tagEnd(Uint8List xml, int open) {
  int? quote;
  for (var i = open + 1; i < xml.length; i++) {
    final byte = xml[i];
    if (quote != null) {
      if (byte == quote) quote = null;
    } else if (byte == 0x22 || byte == 0x27) {
      quote = byte;
    } else if (byte == 0x3E) {
      return i;
    }
  }
  throw const WordReadStopped(WordNotReadReason.damaged);
}

/// An attribute, from the space before it, so that a long name is tried
/// once and not from each of its letters.
final _attributes = RegExp('\\s([^\\s=]+)\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')');

const _xmlSpaces = {0x20, 0x09, 0x0D, 0x0A};

/// The value of [key] among the attributes in a tag's bytes.
String? _attribute(Uint8List xml, int from, int to, String key) {
  for (final match in _attributes.allMatches(_utf8(xml, from, to))) {
    if (match[1] == key) return _unescape(match[2] ?? match[3]!);
  }
  return null;
}

final _entity = RegExp('&([^;&]{1,12});');

String _unescape(String text) => !text.contains('&')
    ? text
    : text.replaceAllMapped(_entity, (match) {
        final name = match[1]!;
        final code = switch (name) {
          'amp' => 0x26,
          'lt' => 0x3C,
          'gt' => 0x3E,
          'quot' => 0x22,
          'apos' => 0x27,
          _ when name.startsWith('#x') => int.tryParse(
            name.substring(2),
            radix: 16,
          ),
          _ when name.startsWith('#') => int.tryParse(name.substring(1)),
          _ => null,
        };
        final valid = code != null && code > 0 && code <= 0x10FFFF;
        return String.fromCharCode(valid ? code : 0xFFFD);
      });
