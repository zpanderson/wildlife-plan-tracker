// A small reader of a built PDF's bytes, for the renderer's tests (S06-11
// AC2, AC6): its objects' text with every Flate stream inflated, the
// strings a key holds, and its page boxes. Not a PDF parser: enough to
// read what `pdf` writes.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A built PDF, read.
final class PdfBytes {
  factory PdfBytes(Uint8List bytes) {
    final (text, inflated) = _withStreamsInflated(bytes);
    return PdfBytes._(bytes, text, inflated);
  }

  PdfBytes._(this.bytes, this.text, this.inflatedStreams);

  final Uint8List bytes;

  /// The file as Latin-1 text, followed by each inflated stream's text.
  final String text;

  /// How many streams were inflated.
  final int inflatedStreams;

  /// The strings `/[key]` holds, wherever it is written: `(literal)` or
  /// `<hex>`, decoded (UTF-16BE after a byte order mark, else Latin-1).
  List<String> strings(String key) => [
    for (final m in RegExp('/$key\\s*([(<])').allMatches(text))
      _decodeAt(text, m.end - 1),
  ];

  /// Whether `/[key]` appears at all.
  bool hasKey(String key) => RegExp('/$key\\b').hasMatch(text);

  /// The `/MediaBox` arrays, as numbers.
  List<List<double>> get mediaBoxes => [
    for (final m in RegExp(r'/MediaBox\s*\[([^\]]*)\]').allMatches(text))
      [for (final n in m[1]!.trim().split(RegExp(r'\s+'))) double.parse(n)],
  ];

  /// The names after `/BaseFont`.
  List<String> get baseFonts => [
    for (final m in RegExp(r'/BaseFont\s*/([^\s/\[\]<>()]+)').allMatches(text))
      m[1]!,
  ];

  /// How many page objects (`/Type /Page`, not `/Pages`).
  int get pageObjects =>
      RegExp(r'/Type\s*/Page(?![s\w])').allMatches(text).length;
}

(String, int) _withStreamsInflated(Uint8List bytes) {
  var inflated = 0;
  final raw = latin1.decode(bytes);
  final out = StringBuffer(raw);
  final start = RegExp(r'stream\r?\n');
  for (final m in start.allMatches(raw)) {
    if (m.start >= 3 && raw.substring(m.start - 3, m.start) == 'end') continue;
    // The dictionary before it: its /Length, when it is a number.
    final dictStart = raw.lastIndexOf('<<', m.start);
    final dict = dictStart < 0 ? '' : raw.substring(dictStart, m.start);
    final length = RegExp(r'/Length\s+(\d+)(?!\s+\d+\s+R)').firstMatch(dict);
    final end = length != null
        ? m.end + int.parse(length[1]!)
        : raw.indexOf('endstream', m.end);
    if (end < 0 || end > bytes.length) continue;
    final data = bytes.sublist(m.end, end);
    try {
      out
        ..write('\n')
        ..write(latin1.decode(ZLibDecoder().convert(data)));
      inflated++;
    } on FormatException {
      // Not Flate: left as it is.
    } on Exception {
      // Not Flate: left as it is.
    }
  }
  return (out.toString(), inflated);
}

/// The string starting at [at] (`(` or `<`) in [text], decoded.
String _decodeAt(String text, int at) {
  final bytes = <int>[];
  if (text[at] == '<') {
    final end = text.indexOf('>', at);
    final hex = text.substring(at + 1, end).replaceAll(RegExp(r'\s'), '');
    for (var i = 0; i + 1 < hex.length; i += 2) {
      bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
  } else {
    var depth = 0;
    for (var i = at; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if (c == 0x5c) {
        final n = text[++i];
        const simple = {'n': 10, 'r': 13, 't': 9, 'b': 8, 'f': 12};
        if (simple.containsKey(n)) {
          bytes.add(simple[n]!);
        } else if (RegExp('[0-7]').hasMatch(n)) {
          var octal = n;
          while (octal.length < 3 && RegExp('[0-7]').hasMatch(text[i + 1])) {
            octal += text[++i];
          }
          bytes.add(int.parse(octal, radix: 8));
        } else {
          bytes.add(n.codeUnitAt(0));
        }
        continue;
      }
      if (c == 0x28) {
        depth++;
        if (depth == 1) continue;
      } else if (c == 0x29) {
        depth--;
        if (depth == 0) break;
      }
      bytes.add(c);
    }
  }
  if (bytes.length >= 2 && bytes[0] == 0xfe && bytes[1] == 0xff) {
    final units = [
      for (var i = 2; i + 1 < bytes.length; i += 2)
        bytes[i] << 8 | bytes[i + 1],
    ];
    return String.fromCharCodes(units);
  }
  return latin1.decode(bytes);
}
