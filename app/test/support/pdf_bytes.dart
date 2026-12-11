// A small reader of a built PDF's bytes, for the renderer's tests (S06-11
// AC2, AC3, AC6): its objects' text with every Flate stream inflated, the
// strings a key holds, its page boxes, each object by its number, its
// fonts (names, /W widths and /ToUnicode map), its pictures and its
// information dictionary (S06-15 AC9, as PDFium saves it too). Not a PDF
// parser: enough to read what `pdf` writes (no object streams; each object
// `n 0 obj … endobj`, a stream's length a number).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A built PDF, read.
final class PdfBytes {
  factory PdfBytes(Uint8List bytes) {
    final (text, inflated) = _withStreamsInflated(bytes);
    return PdfBytes._(bytes, text, inflated, _readObjects(bytes));
  }

  PdfBytes._(this.bytes, this.text, this.inflatedStreams, this.objects);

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

  /// The document information dictionary as text: the object the
  /// trailer's last `/Info` names (a file saved again names its own), or
  /// '' when there is none (S06-15 AC9: an outline item's `/Title` is not
  /// the file's).
  String get infoText {
    final refs = RegExp(r'/Info\s+(\d+)\s+0\s+R').allMatches(text);
    if (refs.isEmpty) return '';
    return objects[int.parse(refs.last[1]!)]?.head.trim() ?? '';
  }

  /// The document information dictionary's text entries, decoded as
  /// [strings] decodes them, by key (without the slash).
  Map<String, String> get info {
    final dictionary = infoText;
    return {
      for (final m in RegExp(r'/(\w+)\s*([(<])(?!<)').allMatches(dictionary))
        m[1]!: _decodeAt(dictionary, m.end - 1),
    };
  }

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

  /// Each object by its number: its dictionary or value as text, and its
  /// stream's bytes (inflated when Flate), read from the file in order.
  final Map<int, PdfObjectRead> objects;

  /// The page objects' numbers, in the page tree's order (one `/Kids`).
  List<int> get pages {
    final tree = objects.values.firstWhere(
      (o) => RegExp(r'/Type\s*/Pages\b').hasMatch(o.head),
    );
    final kids = RegExp(r'/Kids\s*\[([^\]]*)\]').firstMatch(tree.head)![1]!;
    return _refs(kids);
  }

  /// Each page's text, in the page tree's order (S06-12): every string its
  /// drawing shows (`Tj`, `TJ`), decoded through its font's `/ToUnicode`
  /// map, in drawing order, joined with single spaces (`pdf`'s widgets
  /// draw a word at a time). Enough for the app's own
  /// drawings: Type 0 fonts with two-byte codes, set with `Tf` before
  /// they are used.
  List<String> get pageTexts => [for (final page in pages) pageText(page)];

  /// The text of the page object [page] (see [pageTexts]).
  String pageText(int page) {
    final head = objects[page]!.head;
    var resources = head;
    final ref = RegExp(r'/Resources\s+(\d+)\s+0\s+R').firstMatch(head);
    if (ref != null) resources = objects[int.parse(ref[1]!)]!.head;
    final fontRefs = <String, int>{};
    final fontDict = RegExp(r'/Font\s*<<([^>]*)>>').firstMatch(resources);
    if (fontDict != null) {
      for (final m in RegExp(
        r'/([^\s/<>\[\]()]+)\s+(\d+)\s+0\s+R',
      ).allMatches(fontDict[1]!)) {
        fontRefs[m[1]!] = int.parse(m[2]!);
      }
    }
    final contents = <int>[
      ...switch (RegExp(r'/Contents\s*\[([^\]]*)\]').firstMatch(head)) {
        final m? => _refs(m[1]!),
        null => [?objects[page]!.ref('Contents')],
      },
    ];
    final out = StringBuffer();
    for (final content in contents) {
      final drawing = latin1.decode(objects[content]!.data!);
      Map<int, int>? map;
      final op = RegExp(
        r'/([^\s/<>\[\]()]+)\s+[-\d.]+\s+Tf|(\[[^\]]*\]\s*TJ|<[0-9A-Fa-f\s]*>\s*Tj)',
      );
      for (final m in op.allMatches(drawing)) {
        if (m[1] != null) {
          map = switch (fontRefs[m[1]!]) {
            final object? => _toUnicode(object),
            null => null,
          };
          continue;
        }
        final line = StringBuffer();
        for (final hex in RegExp(r'<([0-9A-Fa-f\s]*)>').allMatches(m[2]!)) {
          final digits = hex[1]!.replaceAll(RegExp(r'\s'), '');
          for (var i = 0; i + 3 < digits.length; i += 4) {
            final code = int.parse(digits.substring(i, i + 4), radix: 16);
            line.writeCharCode(map?[code] ?? 0xFFFD);
          }
        }
        if (out.isNotEmpty) out.write(' ');
        out.write(line);
      }
    }
    return out.toString();
  }

  /// The `/ToUnicode` map of the Type 0 font object [font]: code to
  /// character.
  Map<int, int> _toUnicode(int font) {
    final head = objects[font]!.head;
    final map = latin1.decode(objects[_ref(head, 'ToUnicode')]!.data!);
    final at = map.indexOf('beginbfchar');
    return {
      if (at >= 0)
        for (final m in RegExp(
          r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>',
        ).allMatches(map.substring(at)))
          int.parse(m[1]!, radix: 16): int.parse(m[2]!, radix: 16),
    };
  }

  /// The fonts the file holds (each Type 0 font with its CID font), read
  /// from their objects.
  List<PdfFontRead> get fonts => [
    for (final type0 in objects.values.where(
      (o) => RegExp(r'/Subtype\s*/Type0\b').hasMatch(o.head),
    ))
      _font(type0.head),
  ];

  /// The pictures (`/Subtype /Image`) by object number.
  Map<int, PdfObjectRead> get images => {
    for (final MapEntry(:key, :value) in objects.entries)
      if (RegExp(r'/Subtype\s*/Image\b').hasMatch(value.head)) key: value,
  };

  PdfFontRead _font(String head) {
    // The Type 0 font's own entries, and its one CID font's.
    final at = head.indexOf('/DescendantFonts');
    final open = head.indexOf('[', at);
    var close = open;
    for (var depth = 0; ; close++) {
      if (head[close] == '[') depth++;
      if (head[close] == ']' && --depth == 0) break;
    }
    final descendant = head.substring(open + 1, close);
    final type0 = head.substring(0, at) + head.substring(close + 1);
    final descriptor = objects[_ref(descendant, 'FontDescriptor')]!.head;
    final toUnicode = latin1.decode(objects[_ref(type0, 'ToUnicode')]!.data!);
    final cids = <int, int>{
      for (final m in RegExp(
        r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>',
      ).allMatches(toUnicode.substring(toUnicode.indexOf('beginbfchar'))))
        int.parse(m[2]!, radix: 16): int.parse(m[1]!, radix: 16),
    };
    // `/W [first ref]` (an array object) or `/W [first [w …]]`.
    final w = RegExp(r'/W\s*\[\s*(\d+)\s+(?:(\d+)\s+0\s+R|\[([^\]]*)\])\s*\]')
        .firstMatch(descendant)!;
    final list = w[2] != null
        ? RegExp(r'^\s*\[([^\]]*)\]')
              .firstMatch(objects[int.parse(w[2]!)]!.head)![1]!
        : w[3]!;
    final first = int.parse(w[1]!);
    final widths = [for (final n in list.trim().split(RegExp(r'\s+'))) n];
    return PdfFontRead(
      baseFont: _name(type0, 'BaseFont'),
      cidBaseFont: _name(descendant, 'BaseFont'),
      descriptorFontName: _name(descriptor, 'FontName'),
      widthTexts: {
        for (final MapEntry(key: rune, value: cid) in cids.entries)
          if (cid - first >= 0 && cid - first < widths.length)
            rune: widths[cid - first],
      },
    );
  }
}

/// One object of the file: [head], its dictionary or value as text (Latin-1),
/// and [data], its stream's bytes, inflated when Flate.
final class PdfObjectRead {
  const PdfObjectRead(this.head, this.data);

  final String head;
  final Uint8List? data;

  /// The object `/[key]` refers to in [head] (`/[key] n 0 R`).
  int? ref(String key) {
    final m = RegExp('/$key\\s*(\\d+)\\s+0\\s+R').firstMatch(head);
    return m == null ? null : int.parse(m[1]!);
  }

  /// The number after `/[key]` in [head].
  int? number(String key) {
    final m = RegExp('/$key\\s+(\\d+)(?!\\s+\\d+\\s+R)').firstMatch(head);
    return m == null ? null : int.parse(m[1]!);
  }
}

/// A font as the file holds it.
final class PdfFontRead {
  const PdfFontRead({
    required this.baseFont,
    required this.cidBaseFont,
    required this.descriptorFontName,
    required this.widthTexts,
  });

  /// The Type 0 font's `/BaseFont`.
  final String baseFont;

  /// Its CID font's `/BaseFont`.
  final String cidBaseFont;

  /// The CID font's descriptor's `/FontName`.
  final String descriptorFontName;

  /// Each character the `/ToUnicode` map names, and its `/W` width as
  /// written (thousandths of an em).
  final Map<int, String> widthTexts;

  /// [widthTexts] as numbers.
  Map<int, double> get widths => {
    for (final MapEntry(:key, :value) in widthTexts.entries)
      key: double.parse(value),
  };

  /// [text]'s width at [size] points, from [widths].
  double width(String text, double size) =>
      text.runes.map((r) => widths[r]!).fold(0.0, (a, b) => a + b) *
      size /
      1000;
}

Map<int, PdfObjectRead> _readObjects(Uint8List bytes) {
  final raw = latin1.decode(bytes);
  final objects = <int, PdfObjectRead>{};
  final start = RegExp(r'(\d+)\s+0\s+obj\b');
  final streamWord = RegExp(r'stream\r?\n');
  var at = 0;
  while (true) {
    final m = start.allMatches(raw, at).firstOrNull;
    if (m == null) break;
    final end = raw.indexOf('endobj', m.end);
    final stream = streamWord.allMatches(raw, m.end).firstOrNull;
    if (stream != null && stream.start < end) {
      final head = raw.substring(m.end, stream.start);
      final length = int.parse(
        RegExp(r'/Length\s+(\d+)(?!\s+\d+\s+R)').firstMatch(head)![1]!,
      );
      var data = bytes.sublist(stream.end, stream.end + length);
      if (RegExp(r'/Filter\s*/FlateDecode\b').hasMatch(head)) {
        data = Uint8List.fromList(ZLibDecoder().convert(data));
      }
      objects[int.parse(m[1]!)] = PdfObjectRead(head, data);
      at = raw.indexOf('endobj', stream.end + length) + 6;
    } else {
      objects[int.parse(m[1]!)] = PdfObjectRead(
        raw.substring(m.end, end),
        null,
      );
      at = end + 6;
    }
  }
  return objects;
}

List<int> _refs(String text) => [
  for (final m in RegExp(r'(\d+)\s+0\s+R').allMatches(text)) int.parse(m[1]!),
];

int _ref(String text, String key) =>
    int.parse(RegExp('/$key\\s*(\\d+)\\s+0\\s+R').firstMatch(text)![1]!);

String _name(String text, String key) =>
    RegExp('/$key\\s*/([^\\s/\\[\\]<>()]+)').firstMatch(text)![1]!;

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
