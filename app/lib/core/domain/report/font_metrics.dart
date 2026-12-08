/// The bundled fonts, read from their own tables (S06-10 AC1; design 6.5,
/// 6.7; D49, O65, Q230).
///
/// [FontMetrics] is a small reader of a TrueType file's `cmap`, `hmtx`,
/// `hhea`, `head` (and `OS/2`'s cap height, `name`'s strings): which
/// characters the font has, how wide each is, and a line's pitch. So
/// `layoutForm` breaks lines with the widths the PDF draws with, and the
/// printable-text function takes its coverage from the font itself.
///
/// Pure Dart: the bytes are passed in.
library;

import 'dart:typed_data';

import 'form_page_spec.dart';

/// A TrueType font's metrics, read from its bytes.
final class FontMetrics {
  FontMetrics._(
    this._advances,
    this._glyphs, {
    required this.unitsPerEm,
    required this.ascender,
    required this.descender,
    required this.lineGap,
    required this.capHeight,
    required this.names,
  });

  /// Reads the font in [bytes]. Throws a [FormatException] when they are
  /// not a TrueType font with the tables it needs.
  factory FontMetrics.parse(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    if (bytes.length < 12) throw const FormatException('Not a font file');
    final tables = <String, (int, int)>{};
    final count = data.getUint16(4);
    for (var i = 0; i < count; i++) {
      final at = 12 + 16 * i;
      if (at + 16 > bytes.length) throw const FormatException('Cut short');
      final tag = String.fromCharCodes(bytes, at, at + 4);
      final offset = data.getUint32(at + 8);
      final length = data.getUint32(at + 12);
      if (offset + length > bytes.length) {
        throw FormatException('The "$tag" table runs past the file');
      }
      tables[tag] = (offset, length);
    }
    int table(String tag) {
      final t = tables[tag];
      if (t == null) throw FormatException('No "$tag" table');
      return t.$1;
    }

    final head = table('head');
    final unitsPerEm = data.getUint16(head + 18);
    final hhea = table('hhea');
    final ascender = data.getInt16(hhea + 4);
    final descender = data.getInt16(hhea + 6);
    final lineGap = data.getInt16(hhea + 8);
    final metricCount = data.getUint16(hhea + 34);
    final hmtx = table('hmtx');
    final advances = Uint16List(metricCount);
    for (var g = 0; g < metricCount; g++) {
      advances[g] = data.getUint16(hmtx + 4 * g);
    }
    var capHeight = (unitsPerEm * 0.7).round();
    final os2 = tables['OS/2'];
    if (os2 != null && os2.$2 >= 90 && data.getUint16(os2.$1) >= 2) {
      capHeight = data.getInt16(os2.$1 + 88);
    }
    if (unitsPerEm == 0 || metricCount == 0) {
      throw const FormatException('No units per em or no widths');
    }
    return FontMetrics._(
      advances,
      _cmap(data, table('cmap')),
      unitsPerEm: unitsPerEm,
      ascender: ascender,
      descender: descender,
      lineGap: lineGap,
      capHeight: capHeight,
      names: tables['name'] == null
          ? const {}
          : _names(data, tables['name']!.$1),
    );
  }

  /// Font units to the em (2,048 in the Liberation fonts).
  final int unitsPerEm;

  /// `hhea`'s ascender, descender (negative) and line gap, in font units.
  final int ascender;
  final int descender;
  final int lineGap;

  /// The height of a capital letter, in font units (`OS/2`).
  final int capHeight;

  /// The `name` table's English (Windows) strings by name ID: 0 the
  /// copyright, 5 the version, 13 the license.
  final Map<int, String> names;

  final Uint16List _advances;
  final Map<int, int> _glyphs;

  /// Whether the font has a glyph for [codePoint].
  bool has(int codePoint) => _glyphs.containsKey(codePoint);

  /// The characters the font has.
  Iterable<int> get codePoints => _glyphs.keys;

  /// [codePoint]'s advance at [size] points: the missing glyph's when the
  /// font lacks it.
  double advance(int codePoint, double size) {
    final glyph = _glyphs[codePoint] ?? 0;
    final units =
        _advances[glyph < _advances.length ? glyph : _advances.length - 1];
    return units * size / unitsPerEm;
  }

  /// The width of [text] at [size] points: its characters' advances.
  double width(String text, double size) {
    var units = 0;
    for (final rune in text.runes) {
      final glyph = _glyphs[rune] ?? 0;
      units +=
          _advances[glyph < _advances.length ? glyph : _advances.length - 1];
    }
    return units * size / unitsPerEm;
  }

  /// The distance between two lines of [size] points: the ascender less the
  /// descender, plus the line gap (design 6.5). 1.149902 em in the
  /// Liberation fonts: 12.65 pt at 11 pt.
  double pitch(double size) =>
      (ascender - descender + lineGap) * size / unitsPerEm;

  /// How far a line's text reaches below its baseline at [size] points.
  double descent(double size) => -descender * size / unitsPerEm;

  /// How far a capital letter reaches above its baseline at [size] points.
  double capHeightAt(double size) => capHeight * size / unitsPerEm;
}

/// `cmap`: the Unicode subtable (3, 10) in format 12 if there is one, else
/// (3, 1) or (0, *) in format 4.
Map<int, int> _cmap(ByteData data, int cmap) {
  final count = data.getUint16(cmap + 2);
  int? format12;
  int? format4;
  for (var i = 0; i < count; i++) {
    final at = cmap + 4 + 8 * i;
    final platform = data.getUint16(at);
    final encoding = data.getUint16(at + 2);
    final offset = cmap + data.getUint32(at + 4);
    final format = data.getUint16(offset);
    final unicode =
        platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
    if (!unicode) continue;
    if (format == 12) format12 ??= offset;
    if (format == 4) format4 ??= offset;
  }
  final glyphs = <int, int>{};
  if (format12 != null) {
    final groups = data.getUint32(format12 + 12);
    for (var g = 0; g < groups; g++) {
      final at = format12 + 16 + 12 * g;
      final start = data.getUint32(at);
      final end = data.getUint32(at + 4);
      final glyph = data.getUint32(at + 8);
      for (var c = start; c <= end; c++) {
        if (glyph + c - start != 0) glyphs[c] = glyph + c - start;
      }
    }
    return glyphs;
  }
  if (format4 == null) throw const FormatException('No Unicode "cmap"');
  final segments = data.getUint16(format4 + 6) ~/ 2;
  final ends = format4 + 14;
  final starts = ends + 2 * segments + 2;
  final deltas = starts + 2 * segments;
  final ranges = deltas + 2 * segments;
  for (var s = 0; s < segments; s++) {
    final start = data.getUint16(starts + 2 * s);
    final end = data.getUint16(ends + 2 * s);
    final delta = data.getInt16(deltas + 2 * s);
    final rangeAt = ranges + 2 * s;
    final range = data.getUint16(rangeAt);
    for (var c = start; c <= end && c != 0xFFFF; c++) {
      var glyph = 0;
      if (range == 0) {
        glyph = (c + delta) & 0xFFFF;
      } else {
        final at = rangeAt + range + 2 * (c - start);
        if (at + 2 > data.lengthInBytes) continue;
        glyph = data.getUint16(at);
        if (glyph != 0) glyph = (glyph + delta) & 0xFFFF;
      }
      if (glyph != 0) glyphs[c] = glyph;
    }
  }
  return glyphs;
}

/// `name`: the Windows, Unicode, US English strings.
Map<int, String> _names(ByteData data, int name) {
  final count = data.getUint16(name + 2);
  final strings = name + data.getUint16(name + 4);
  final out = <int, String>{};
  for (var i = 0; i < count; i++) {
    final at = name + 6 + 12 * i;
    final platform = data.getUint16(at);
    final language = data.getUint16(at + 4);
    final id = data.getUint16(at + 6);
    final length = data.getUint16(at + 8);
    final offset = strings + data.getUint16(at + 10);
    if (platform != 3 || language != 0x409 || out.containsKey(id)) continue;
    final units = [
      for (var k = 0; k + 1 < length; k += 2) data.getUint16(offset + k),
    ];
    out[id] = String.fromCharCodes(units);
  }
  return out;
}

/// The font files the app bundles (O65): Liberation 2.1.5, SIL OFL 1.1.
/// Each one's asset, size and SHA-256 are checked by a test (S06-10 AC1).
///
/// Q230: if the owner adds Liberation Serif Bold, it is one more value here,
/// one line in [fontFileFor] and its name on the Licenses page.
enum FormFontFile {
  sansRegular(
    'assets/fonts/LiberationSans-Regular.ttf',
    410820,
    '4659bc0c58c5028dd488ec928d41d9265db43d9b669fc14ca8b0832daca7b144',
  ),
  sansBold(
    'assets/fonts/LiberationSans-Bold.ttf',
    414568,
    '3973aa5054fb467dd5627245d3dc82e37bf16fe075756156a570455871351582',
  ),
  sansItalic(
    'assets/fonts/LiberationSans-Italic.ttf',
    415920,
    '830c5fa600505fb4c1a271b4271c53c44bae43f492b2a240d0e98a3a7a380121',
  ),
  sansBoldItalic(
    'assets/fonts/LiberationSans-BoldItalic.ttf',
    409108,
    'c80fa7f2ffa0e01d4d8dcd6a6d1e43eda665222d1b4db597dde1174c456006cf',
  ),
  serifRegular(
    'assets/fonts/LiberationSerif-Regular.ttf',
    393692,
    '705903ae1382f0150f115d6f10a30f5b2f3d6ade649c474afe6366c39174fb65',
  );

  const FormFontFile(this.asset, this.bytes, this.sha256);

  /// The asset's path, from app/.
  final String asset;

  /// Its size in bytes.
  final int bytes;

  /// Its SHA-256, in lowercase hex.
  final String sha256;

  /// The file's name, as the Licenses page names it.
  String get fileName => asset.substring(asset.lastIndexOf('/') + 1);
}

/// The file the app prints [type] in (design 6.7): `Arial` in Liberation
/// Sans and `Times New Roman` in Liberation Serif, by face. A face the app
/// doesn't bundle (the year's Times New Roman bold, Q230) prints in its
/// family's regular file.
FormFontFile fontFileFor(FormType type) => switch ((type.family, type.face)) {
  (FormFontFamily.arial, FormFontFace.regular) => FormFontFile.sansRegular,
  (FormFontFamily.arial, FormFontFace.bold) => FormFontFile.sansBold,
  (FormFontFamily.arial, FormFontFace.italic) => FormFontFile.sansItalic,
  (FormFontFamily.arial, FormFontFace.boldItalic) =>
    FormFontFile.sansBoldItalic,
  (FormFontFamily.timesNewRoman, FormFontFace.regular) =>
    FormFontFile.serifRegular,
  // Not bundled: the family's regular file.
  (FormFontFamily.timesNewRoman, _) => FormFontFile.serifRegular,
};

/// The bundled fonts' metrics, one for each [FormFontFile].
final class FormFonts {
  FormFonts(Map<FormFontFile, FontMetrics> metrics)
    : _metrics = Map.unmodifiable(metrics) {
    for (final file in FormFontFile.values) {
      if (!_metrics.containsKey(file)) {
        throw ArgumentError('No metrics for ${file.fileName}');
      }
    }
  }

  final Map<FormFontFile, FontMetrics> _metrics;

  /// The metrics of [file].
  FontMetrics operator [](FormFontFile file) => _metrics[file]!;

  /// The metrics [type] prints with ([fontFileFor]).
  FontMetrics forType(FormType type) => _metrics[fontFileFor(type)]!;
}
