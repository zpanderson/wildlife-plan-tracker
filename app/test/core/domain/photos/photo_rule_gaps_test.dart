// S04-26 AC1 to AC3: S03-14's small rule gaps (observations 191 to 193):
// the whole EXIF offset checked against −12:00 to +14:00, the `ftyp` box's
// bytes over 0x7F and its sizes 0 and 1, and repeats counted only against
// accepted photos.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';

PhotoTakenAt takenAt(String offset) => photoMetadataFromExif(
  ExifValues(
    dateTimeOriginal: '2026:03:14 15:42:07',
    offsetTimeOriginal: offset,
  ),
).takenAt!;

/// 32 bytes starting with [head], padded with zeros.
List<int> padded(List<int> head, [int length = 32]) => [
  ...head,
  for (var i = head.length; i < length; i++) 0,
];

List<int> be32(int value) => [
  (value >> 24) & 0xFF,
  (value >> 16) & 0xFF,
  (value >> 8) & 0xFF,
  value & 0xFF,
];

/// A `ftyp` box whose first 4 bytes are [size], with [major] and
/// [compatible] brands; [largeSize] is the 64-bit size after the name.
List<int> box(
  int size,
  List<int> major,
  List<String> compatible, {
  List<int>? largeSize,
}) => padded([
  ...be32(size),
  ...ascii.encode('ftyp'),
  ...?largeSize,
  ...major,
  0, 0, 0, 0, // minor version
  for (final brand in compatible) ...ascii.encode(brand),
]);

/// [text] with each byte's high bit set: masked with 0x7F it reads as
/// [text].
List<int> highBit(String text) => [
  for (final b in ascii.encode(text)) b | 0x80,
];

final class Candidate implements PhotoCandidate {
  Candidate(this.name, {String? hash}) : contentHash = hash ?? name;

  @override
  final String name;
  @override
  int get sizeBytes => 3000000;
  @override
  PhotoType? get type => PhotoType.jpeg;
  @override
  final String contentHash;

  @override
  String toString() => name;
}

List<ExistingPhoto> live(int count) => [
  for (var i = 0; i < count; i++)
    (contentHash: 'existing-$i', isDeleted: false),
];

void main() {
  group('S04-26 AC1: the whole EXIF offset is checked', () {
    test('S04-26 AC1: "+14:00" and "-12:00" are read as instants', () {
      expect(takenAt('+14:00').isInstant, isTrue);
      expect(takenAt('+14:00').value, DateTime.utc(2026, 3, 14, 1, 42, 7));
      expect(takenAt('-12:00').isInstant, isTrue);
      expect(takenAt('-12:00').value, DateTime.utc(2026, 3, 15, 3, 42, 7));
    });

    test('S04-26 AC1: "+14:01", "+14:59", "-12:01" and "-14:59" are '
        'ignored, leaving the wall-clock time', () {
      for (final offset in ['+14:01', '+14:59', '-12:01', '-14:59']) {
        final taken = takenAt(offset);
        expect(taken.isInstant, isFalse, reason: offset);
        expect(
          taken.value,
          DateTime.utc(2026, 3, 14, 15, 42, 7),
          reason: offset,
        );
      }
    });

    test('S04-26 AC1: just inside the range is read: "+13:45", "-11:59", '
        '"-00:00"', () {
      expect(takenAt('+13:45').isInstant, isTrue);
      expect(takenAt('-11:59').isInstant, isTrue);
      expect(takenAt('-00:00').value, DateTime.utc(2026, 3, 14, 15, 42, 7));
      expect(takenAt('-00:00').isInstant, isTrue);
    });
  });

  group('S04-26 AC2: the ftyp box', () {
    test('S04-26 AC2: a box name read only through a mask (E6 F4 F9 F0) '
        "isn't ftyp", () {
      final bytes = padded([
        ...be32(20),
        ...highBit('ftyp'),
        ...ascii.encode('heic'),
        0,
        0,
        0,
        0,
        ...ascii.encode('mif1'),
      ]);
      expect(bytes.sublist(4, 8), [0xE6, 0xF4, 0xF9, 0xF0]);
      expect(sniffPhotoType(bytes), isNull);
    });

    test('S04-26 AC2: a major brand with a byte over 0x7F gives null, never '
        'a brand read through a mask', () {
      expect(sniffPhotoType(box(16, highBit('heic'), [])), isNull);
      expect(sniffPhotoType(box(16, highBit('mif1'), [])), isNull);
      // One high byte is enough.
      expect(
        sniffPhotoType(box(16, [...ascii.encode('hei'), 0xE3], [])),
        isNull,
      );
    });

    test('S04-26 AC2: a compatible brand with a byte over 0x7F matches no '
        'brand', () {
      final bytes = padded([
        ...be32(24),
        ...ascii.encode('ftyp'),
        ...ascii.encode('isom'),
        0,
        0,
        0,
        0,
        ...highBit('heic'),
        ...highBit('mif1'),
      ]);
      expect(sniffPhotoType(bytes), isNull);
    });

    test('S04-26 AC2: a box of size 1 reads its 64-bit size, and its brands '
        'after it', () {
      // Size 1, a 64-bit size of 32: major brand mif1, compatible heic.
      final heic = box(
        1,
        ascii.encode('mif1'),
        ['heic'],
        largeSize: [0, 0, 0, 0, ...be32(32)],
      );
      expect(sniffPhotoType(heic), PhotoType.heic);
      // Read as a box of 1 byte, its major brand would be the size's first
      // bytes and its compatible brands none: no type at all.
      final heif = box(
        1,
        ascii.encode('mif1'),
        ['miaf'],
        largeSize: [0, 0, 0, 0, ...be32(28)],
      );
      expect(sniffPhotoType(heif), PhotoType.heif);
      final major = box(
        1,
        ascii.encode('heic'),
        [],
        largeSize: [0, 0, 0, 0, ...be32(24)],
      );
      expect(sniffPhotoType(major), PhotoType.heic);
    });

    test('S04-26 AC2: a 64-bit size of 4 GB or more runs past the bytes '
        'read', () {
      final bytes = box(
        1,
        ascii.encode('mif1'),
        ['miaf', 'heic'],
        largeSize: [0, 0, 0, 1, 0, 0, 0, 0],
      );
      expect(sniffPhotoType(bytes), PhotoType.heic);
    });

    test('S04-26 AC2: the 64-bit size bounds the compatible brands', () {
      // 24 bytes: no room for the compatible heic after the minor version.
      final bytes = box(
        1,
        ascii.encode('mif1'),
        ['heic'],
        largeSize: [0, 0, 0, 0, ...be32(24)],
      );
      expect(sniffPhotoType(bytes), PhotoType.heif);
    });

    test('S04-26 AC2: a box of size 1 with fewer than 20 bytes gives null', () {
      final bytes = [
        ...be32(1),
        ...ascii.encode('ftyp'),
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        24,
        ...ascii.encode('he'),
      ];
      expect(bytes, hasLength(18));
      expect(sniffPhotoType(bytes), isNull);
    });

    test('S04-26 AC2: a box of size 0 runs to the end of the data', () {
      expect(
        sniffPhotoType(box(0, ascii.encode('mif1'), ['miaf', 'heic'])),
        PhotoType.heic,
      );
      expect(
        sniffPhotoType(box(0, ascii.encode('mif1'), ['miaf'])),
        PhotoType.heif,
      );
      expect(sniffPhotoType(box(0, ascii.encode('mif1'), ['avif'])), isNull);
    });
  });

  group('S04-26 AC3: repeats count only accepted photos', () {
    test(
      'S04-26 AC3: room for one and A, B and a copy of B: A is added, B '
      'and its copy are over the limit, and no message says "already on"',
      () {
        final screening = screenPhotos(
          [Candidate('A'), Candidate('B'), Candidate('B copy', hash: 'B')],
          existing: live(19),
          target: PhotoTarget.entry,
        );
        expect(screening.accepted.map((c) => c.name), ['A']);
        expect(screening.skipped.map((s) => (s.$1.name, s.$2)), [
          ('B', PhotoSkipReason.overLimit),
          ('B copy', PhotoSkipReason.overLimit),
        ]);
        expect(
          screening.message,
          "An entry can have up to 20 photos, so 2 weren't added.",
        );
        expect(screening.message, isNot(contains('already on')));
      },
    );

    test('S04-26 AC3: a copy of an accepted photo is still a repeat', () {
      final screening = screenPhotos(
        [Candidate('A'), Candidate('A copy', hash: 'A'), Candidate('B')],
        existing: live(19),
        target: PhotoTarget.feature,
      );
      expect(screening.accepted.map((c) => c.name), ['A']);
      expect(screening.skipped.map((s) => (s.$1.name, s.$2)), [
        ('A copy', PhotoSkipReason.repeat),
        ('B', PhotoSkipReason.overLimit),
      ]);
      expect(
        screening.message,
        "A copy is already on this map feature, so it wasn't added again. "
        "A map feature can have up to 20 photos, so 1 wasn't added.",
      );
    });

    test('S04-26 AC3: with no room, a photo and its copy are both over the '
        'limit; photos being prepared count too', () {
      final full = screenPhotos(
        [Candidate('B'), Candidate('B copy', hash: 'B')],
        existing: live(18),
        reserved: 2,
        target: PhotoTarget.feature,
      );
      expect(full.accepted, isEmpty);
      expect(
        full.message,
        "A map feature can have up to 20 photos, so 2 weren't added.",
      );
    });

    test('S04-26 AC3: a copy of a photo already on the target is a repeat '
        'whatever the room', () {
      final screening = screenPhotos(
        [Candidate('again', hash: 'existing-3'), Candidate('B')],
        existing: live(20),
        target: PhotoTarget.entry,
      );
      expect(screening.skipped.map((s) => (s.$1.name, s.$2)), [
        ('again', PhotoSkipReason.repeat),
        ('B', PhotoSkipReason.overLimit),
      ]);
    });
  });
}
