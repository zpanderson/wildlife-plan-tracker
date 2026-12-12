// A small PNG reader, for the renderer's test of the logo (S06-11 AC2): a
// picture's pixels as 8-bit RGBA, read with the PNG specification's own
// steps (chunks, zlib, the five row filters, palettes and bit depths), not
// with the `image` package that `pdf` decodes the logo with, so the test
// doesn't check a decoder against itself. Non-interlaced pictures of up to
// 8 bits a sample only, which the form's logo is.
import 'dart:io';
import 'dart:typed_data';

/// A decoded picture.
final class PngPixels {
  const PngPixels(this.width, this.height, this.rgba);

  final int width;
  final int height;

  /// Four bytes a pixel, row by row from the top.
  final Uint8List rgba;

  /// The pixels' red, green and blue, three bytes a pixel.
  Uint8List get rgb => Uint8List.fromList([
    for (var i = 0; i < rgba.length; i += 4) ...rgba.sublist(i, i + 3),
  ]);

  /// The pixels' alpha, one byte a pixel.
  Uint8List get alpha =>
      Uint8List.fromList([for (var i = 3; i < rgba.length; i += 4) rgba[i]]);
}

/// [png]'s pixels.
PngPixels decodePng(Uint8List png) {
  const signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  for (var i = 0; i < 8; i++) {
    if (png[i] != signature[i]) throw const FormatException('Not a PNG');
  }
  final view = ByteData.sublistView(png);
  late int width, height, depth, colorType;
  Uint8List? palette, transparency;
  final idat = BytesBuilder(copy: false);
  for (var at = 8; at < png.length;) {
    final length = view.getUint32(at);
    final type = String.fromCharCodes(png.sublist(at + 4, at + 8));
    final body = Uint8List.sublistView(png, at + 8, at + 8 + length);
    switch (type) {
      case 'IHDR':
        final h = ByteData.sublistView(body);
        width = h.getUint32(0);
        height = h.getUint32(4);
        depth = body[8];
        colorType = body[9];
        if (body[12] != 0) throw const FormatException('Interlaced');
        if (depth > 8) throw const FormatException('16-bit');
      case 'PLTE':
        palette = body;
      case 'tRNS':
        transparency = body;
      case 'IDAT':
        idat.add(body);
    }
    at += 12 + length;
  }
  final channels = switch (colorType) {
    0 || 3 => 1,
    2 => 3,
    4 => 2,
    6 => 4,
    _ => throw FormatException('Color type $colorType'),
  };
  final bitsPerPixel = channels * depth;
  final stride = (width * bitsPerPixel + 7) ~/ 8;
  final step = (bitsPerPixel + 7) ~/ 8;
  final data = Uint8List.fromList(ZLibDecoder().convert(idat.takeBytes()));
  final rows = Uint8List(stride * height);
  for (var y = 0; y < height; y++) {
    final filter = data[y * (stride + 1)];
    final src = y * (stride + 1) + 1;
    final row = y * stride;
    for (var x = 0; x < stride; x++) {
      final raw = data[src + x];
      final a = x >= step ? rows[row + x - step] : 0;
      final b = y > 0 ? rows[row - stride + x] : 0;
      final c = x >= step && y > 0 ? rows[row - stride + x - step] : 0;
      rows[row + x] =
          (raw +
              switch (filter) {
                0 => 0,
                1 => a,
                2 => b,
                3 => (a + b) >> 1,
                4 => _paeth(a, b, c),
                _ => throw FormatException('Filter $filter'),
              }) &
          0xff;
    }
  }
  final rgba = Uint8List(width * height * 4);
  final max = (1 << depth) - 1;
  int sample(int y, int index) {
    if (depth == 8) return rows[y * stride + index];
    final bit = index * depth;
    final byte = rows[y * stride + (bit >> 3)];
    return (byte >> (8 - depth - (bit & 7))) & max;
  }

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final o = (y * width + x) * 4;
      final s = x * channels;
      int scaled(int v) => v * 255 ~/ max;
      switch (colorType) {
        case 3:
          final i = sample(y, s);
          rgba
            ..setRange(o, o + 3, palette!, i * 3)
            ..[o + 3] = transparency != null && i < transparency.length
                ? transparency[i]
                : 255;
        case 0 || 4:
          final g = scaled(sample(y, s));
          rgba
            ..fillRange(o, o + 3, g)
            ..[o + 3] = colorType == 4 ? sample(y, s + 1) : 255;
        case 2 || 6:
          for (var k = 0; k < 3; k++) {
            rgba[o + k] = sample(y, s + k);
          }
          rgba[o + 3] = colorType == 6 ? sample(y, s + 3) : 255;
      }
    }
  }
  return PngPixels(width, height, rgba);
}

int _paeth(int a, int b, int c) {
  final p = a + b - c;
  final pa = (p - a).abs(), pb = (p - b).abs(), pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  return pb <= pc ? b : c;
}
