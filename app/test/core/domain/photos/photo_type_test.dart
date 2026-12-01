import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';

/// 32 bytes starting with [head], padded with zeros.
List<int> padded(List<int> head, [int length = 32]) => [
  ...head,
  for (var i = head.length; i < length; i++) 0,
];

/// A `ftyp` box of [size] bytes with [major] and [compatible] brands.
List<int> ftyp(String major, List<String> compatible, {int? size}) {
  final boxSize = size ?? 16 + 4 * compatible.length;
  return padded([
    (boxSize >> 24) & 0xFF,
    (boxSize >> 16) & 0xFF,
    (boxSize >> 8) & 0xFF,
    boxSize & 0xFF,
    ...ascii.encode('ftyp'),
    ...ascii.encode(major),
    0, 0, 0, 0, // minor version
    for (final brand in compatible) ...ascii.encode(brand),
  ]);
}

void main() {
  group('S03-14 AC1: sniffPhotoType', () {
    test('S03-14 AC1: FF D8 FF is JPEG (image/jpeg, jpg)', () {
      final type = sniffPhotoType(padded([0xFF, 0xD8, 0xFF, 0xE1]));
      expect(type, PhotoType.jpeg);
      expect(type!.mimeType, 'image/jpeg');
      expect(type.extension, 'jpg');
    });

    test('S03-14 AC1: the PNG signature is PNG (image/png, png)', () {
      final type = sniffPhotoType(
        padded([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
      );
      expect(type, PhotoType.png);
      expect(type!.mimeType, 'image/png');
      expect(type.extension, 'png');
    });

    for (final brand in ['heic', 'heix', 'heim', 'heis', 'hevc', 'hevx']) {
      test('S03-14 AC1: a ftyp box with major brand $brand is HEIC', () {
        final type = sniffPhotoType(ftyp(brand, ['mif1']));
        expect(type, PhotoType.heic);
        expect(type!.mimeType, 'image/heic');
        expect(type.extension, 'heic');
      });

      test('S03-14 AC1: a ftyp box with compatible brand $brand is HEIC', () {
        expect(sniffPhotoType(ftyp('mif1', ['miaf', brand])), PhotoType.heic);
      });
    }

    test('S03-14 AC1: an iPhone HEIC (heic, mif1, heic) is HEIC', () {
      expect(sniffPhotoType(ftyp('heic', ['mif1', 'heic'])), PhotoType.heic);
    });

    test('S03-14 AC1: a ftyp box with only mif1 or msf1 is HEIF (image/heif, heif)', () {
      final mif1 = sniffPhotoType(ftyp('mif1', ['mif1']));
      expect(mif1, PhotoType.heif);
      expect(mif1!.mimeType, 'image/heif');
      expect(mif1.extension, 'heif');
      expect(sniffPhotoType(ftyp('msf1', ['msf1'])), PhotoType.heif);
      expect(sniffPhotoType(ftyp('mif1', [])), PhotoType.heif);
    });

    test('S03-14 AC1: compatible brands past the box end are not read', () {
      // A box of 16 bytes has no compatible brands; "heic" after it is the
      // next box's data.
      expect(sniffPhotoType(ftyp('mif1', ['heic'], size: 16)), PhotoType.heif);
    });

    test('S03-14 AC1: TIFF, GIF, WebP, BMP, PDF and a video give null', () {
      final notPhotos = {
        'TIFF II': padded([0x49, 0x49, 0x2A, 0x00]),
        'TIFF MM': padded([0x4D, 0x4D, 0x00, 0x2A]),
        'GIF': padded(ascii.encode('GIF89a')),
        'WebP': padded([
          ...ascii.encode('RIFF'),
          0x24,
          0,
          0,
          0,
          ...ascii.encode('WEBPVP8 '),
        ]),
        'BMP': padded(ascii.encode('BM')),
        'PDF': padded(ascii.encode('%PDF-1.7')),
        'mp42 video': ftyp('mp42', ['isom', 'mp42']),
        'AVIF': ftyp('avif', ['avif', 'mif1', 'miaf']),
      };
      for (final MapEntry(:key, :value) in notPhotos.entries) {
        expect(sniffPhotoType(value), isNull, reason: key);
      }
    });

    test('S03-14 AC1: fewer than 12 bytes and no bytes give null', () {
      expect(sniffPhotoType(const []), isNull);
      expect(sniffPhotoType(const [0xFF, 0xD8, 0xFF]), isNull);
      expect(
        sniffPhotoType(const [0xFF, 0xD8, 0xFF, 0, 0, 0, 0, 0, 0, 0, 0]),
        isNull,
      );
      expect(
        sniffPhotoType(const [0xFF, 0xD8, 0xFF, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        PhotoType.jpeg,
      );
    });

    test('S03-14 AC1: only the first 32 bytes are read', () {
      // A ftyp box claiming 40 bytes with heic as its 5th compatible brand,
      // at bytes 32 to 35, beyond what is read.
      final bytes = [
        ...ftyp('mif1', ['miaf', 'MiHE', 'MiPr', 'miaf'], size: 40),
        ...ascii.encode('heic'),
        0,
        0,
        0,
        0,
      ];
      expect(bytes.length, 40);
      expect(sniffPhotoType(bytes), PhotoType.heif);
    });

    test('S03-14 AC1: the type comes from the content, never the name', () {
      // `sniffPhotoType` takes no name: IMG_0001.jpg holding a PNG is a PNG.
      const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      expect(sniffPhotoType(padded(png)), PhotoType.png);
    });

    test('S03-14 AC1: fromMimeType reads each stored type back', () {
      for (final type in PhotoType.values) {
        expect(PhotoType.fromMimeType(type.mimeType), type);
      }
      expect(PhotoType.fromMimeType('image/gif'), isNull);
    });
  });
}
