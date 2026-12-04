// QA round 4 (v0.4.0), S04-26 AC1 to AC3: probes past the developer's
// tests. The whole EXIF offset against −12:00 to +14:00 (both EXIF
// dates, every out-of-range value from −12:01 to −14:00 now ignored,
// "−00:00" as UTC); the `ftyp` box's sizes 0, 1, 2 to 15, a 64-bit size
// of 4 GB or more or under 16, truncated data and high bytes; and repeats
// counted only against accepted photos, with the skipped list's order.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';

final _wallClock = DateTime.utc(2026, 12, 31, 23, 30);

PhotoTakenAt? _original(String offset) => photoMetadataFromExif(
  ExifValues(
    dateTimeOriginal: '2026:12:31 23:30:00',
    offsetTimeOriginal: offset,
  ),
).takenAt;

PhotoTakenAt? _digitized(String offset) => photoMetadataFromExif(
  ExifValues(
    dateTimeDigitized: '2026:12:31 23:30:00',
    offsetTimeDigitized: offset,
  ),
).takenAt;

String _offset(int signedMinutes) {
  final sign = signedMinutes < 0 ? '-' : '+';
  final size = signedMinutes.abs();
  String two(int n) => n.toString().padLeft(2, '0');
  return '$sign${two(size ~/ 60)}:${two(size % 60)}';
}

List<int> _be32(int value) => [
  (value >> 24) & 0xFF,
  (value >> 16) & 0xFF,
  (value >> 8) & 0xFF,
  value & 0xFF,
];

List<int> _ascii(String text) => ascii.encode(text);

/// The first bytes of a file: [bytes] padded with zeros to [length].
List<int> _padded(List<int> bytes, [int length = 32]) => [
  ...bytes,
  for (var i = bytes.length; i < length; i++) 0,
];

/// A `ftyp` box of 32-bit [size] with [major] and [compatible] brands.
List<int> _box(int size, String major, List<String> compatible) => _padded([
  ..._be32(size),
  ..._ascii('ftyp'),
  ..._ascii(major),
  0, 0, 0, 0, // minor version
  for (final brand in compatible) ..._ascii(brand),
]);

/// A `ftyp` box of size 1 with the 64-bit size [high]:[low].
List<int> _large(
  int high,
  int low,
  String major,
  List<String> compatible, {
  int length = 32,
}) => _padded([
  ..._be32(1),
  ..._ascii('ftyp'),
  ..._be32(high),
  ..._be32(low),
  ..._ascii(major),
  0, 0, 0, 0, // minor version
  for (final brand in compatible) ..._ascii(brand),
], length);

List<int> _high(String brand) => [for (final b in _ascii(brand)) b | 0x80];

final class _Candidate implements PhotoCandidate {
  _Candidate(
    this.name, {
    String? hash,
    this.type = PhotoType.jpeg,
    this.sizeBytes = 3000000,
  }) : contentHash = hash ?? name;

  @override
  final String name;
  @override
  final int sizeBytes;
  @override
  final PhotoType? type;
  @override
  final String contentHash;
}

List<ExistingPhoto> _live(int count, {List<String> deleted = const []}) => [
  for (var i = 0; i < count; i++) (contentHash: 'live-$i', isDeleted: false),
  for (final hash in deleted) (contentHash: hash, isDeleted: true),
];

List<(String, PhotoSkipReason)> _skips(PhotoScreening<_Candidate> s) => [
  for (final (candidate, reason) in s.skipped) (candidate.name, reason),
];

void main() {
  group('QA S04-26 AC1: the whole offset is checked', () {
    test(
      'QA S04-26 AC1: every minute from -14:59 to +14:59 is read exactly '
      'when it is from -12:00 to +14:00, as an instant that subtracts it',
      () {
        for (
          var minutes = -(14 * 60 + 59);
          minutes <= 14 * 60 + 59;
          minutes++
        ) {
          final text = _offset(minutes);
          final taken = _original(text)!;
          final inRange = minutes >= -12 * 60 && minutes <= 14 * 60;
          expect(taken.isInstant, inRange, reason: text);
          expect(
            taken.value,
            inRange
                ? _wallClock.subtract(Duration(minutes: minutes))
                : _wallClock,
            reason: text,
          );
        }
      },
    );

    test('QA S04-26 AC1: "-12:01" to "-14:00", read before, are ignored '
        '(S03-14 assumption 4 overridden); "-12:00" still reads', () {
      for (final text in ['-12:01', '-12:30', '-13:00', '-13:59', '-14:00']) {
        final taken = _original(text)!;
        expect(taken.isInstant, isFalse, reason: text);
        expect(taken.value, _wallClock, reason: text);
      }
      expect(_original('-12:00')!.value, DateTime.utc(2027, 1, 1, 11, 30));
    });

    test('QA S04-26 AC1: "-00:00" and "+00:00" read as UTC instants, with '
        'the wall-clock value', () {
      for (final text in ['-00:00', '+00:00']) {
        final taken = _original(text)!;
        expect(taken.isInstant, isTrue, reason: text);
        expect(taken.value, _wallClock, reason: text);
      }
    });

    test('QA S04-26 AC1: "+14:00" keeps Dec 31, and "-12:00" moves the '
        'instant across the year end', () {
      expect(_original('+14:00')!.value, DateTime.utc(2026, 12, 31, 9, 30));
      expect(_original('-12:00')!.value.year, 2027);
    });

    test('QA S04-26 AC1: the same range applies to the digitized date\'s '
        'offset', () {
      expect(_digitized('+14:00')!.isInstant, isTrue);
      expect(_digitized('-12:00')!.isInstant, isTrue);
      for (final text in ['+14:01', '-12:01', '-14:00']) {
        expect(_digitized(text)!.isInstant, isFalse, reason: text);
        expect(_digitized(text)!.value, _wallClock, reason: text);
      }
    });

    test('QA S04-26 AC1: minutes over 59 and very large hours are still '
        'ignored, never thrown', () {
      for (final text in ['+13:60', '-11:99', '+99:00', '-99:59', '+00:60']) {
        final taken = _original(text)!;
        expect(taken.isInstant, isFalse, reason: text);
        expect(taken.value, _wallClock, reason: text);
      }
    });
  });

  group('QA S04-26 AC2: the ftyp box', () {
    test('QA S04-26 AC2: a 32-bit size under 16 (2 to 15) still reads the '
        'major brand, and only it', () {
      for (var size = 2; size < 16; size++) {
        expect(
          sniffPhotoType(_box(size, 'heic', [])),
          PhotoType.heic,
          reason: '$size',
        );
        expect(
          sniffPhotoType(_box(size, 'isom', ['heic'])),
          isNull,
          reason: 'size $size ends before the compatible brands',
        );
      }
    });

    test('QA S04-26 AC2: size 1 is never a box of 1 byte: its brands are '
        'read after the 64-bit size', () {
      expect(sniffPhotoType(_large(0, 32, 'isom', ['heic'])), PhotoType.heic);
      expect(sniffPhotoType(_large(0, 32, 'isom', ['mif1'])), PhotoType.heif);
      expect(sniffPhotoType(_large(0, 32, 'isom', ['avif'])), isNull);
      // AVIF wins over HEIF, HEIC over both, as for a 32-bit size.
      expect(sniffPhotoType(_large(0, 32, 'avif', ['mif1', 'miaf'])), isNull);
      expect(
        sniffPhotoType(_large(0, 32, 'avif', ['mif1', 'heic'])),
        PhotoType.heic,
      );
    });

    test('QA S04-26 AC2: a 64-bit size of 4 GB or more (high word not 0) '
        'runs to the end of the bytes read', () {
      for (final (high, low) in [
        (1, 0),
        (1, 0xFFFFFFFF),
        (0xFFFFFFFF, 0xFFFFFFFF),
        (0x7FFFFFFF, 0),
      ]) {
        expect(
          sniffPhotoType(_large(high, low, 'isom', ['miaf', 'heic'])),
          PhotoType.heic,
          reason: '$high:$low',
        );
      }
      // Just under 4 GB is a 32-bit low word: past the bytes read too.
      expect(
        sniffPhotoType(_large(0, 0xFFFFFFFF, 'isom', ['miaf', 'heic'])),
        PhotoType.heic,
      );
    });

    test('QA S04-26 AC2: a 64-bit size under 16 (or of 0 or 1) still reads '
        'the major brand, never a compatible one, and never throws', () {
      for (final low in [0, 1, 8, 15, 16, 20, 23]) {
        expect(
          sniffPhotoType(_large(0, low, 'heic', [])),
          PhotoType.heic,
          reason: '$low',
        );
        expect(
          sniffPhotoType(_large(0, low, 'isom', ['heic'])),
          isNull,
          reason: '$low ends before the compatible brands',
        );
      }
    });

    test('QA S04-26 AC2: size 1, truncated: 12 to 19 bytes give null, 20 '
        'bytes read the major brand, 28 bytes a compatible brand too', () {
      final full = _large(1, 0, 'heic', ['mif1']);
      for (var length = 12; length < 20; length++) {
        expect(
          sniffPhotoType(full.sublist(0, length)),
          isNull,
          reason: '$length bytes',
        );
      }
      expect(sniffPhotoType(full.sublist(0, 20)), PhotoType.heic);
      final compatible = _large(1, 0, 'isom', ['mif1']);
      expect(sniffPhotoType(compatible.sublist(0, 27)), isNull);
      expect(sniffPhotoType(compatible.sublist(0, 28)), PhotoType.heif);
    });

    test('QA S04-26 AC2: size 0 runs to the end of the data, as far as the '
        '32 bytes read go, and truncated data is read as far as it goes', () {
      final heic = _box(0, 'isom', ['mif1', 'miaf', 'heic']);
      expect(sniffPhotoType(heic), PhotoType.heic);
      // The fifth compatible brand starts at byte 32: past what is read.
      final late = _box(0, 'isom', ['mif1', 'miaf', 'iso8', 'MiHE', 'heic']);
      expect(sniffPhotoType([...late, ...List.filled(64, 0)]), PhotoType.heif);
      expect(sniffPhotoType(heic.sublist(0, 12)), isNull);
      expect(
        sniffPhotoType(_box(0, 'heic', []).sublist(0, 12)),
        PhotoType.heic,
      );
      expect(sniffPhotoType(heic.sublist(0, 11)), isNull);
      // A 32-bit size past the data is read as far as it goes.
      expect(
        sniffPhotoType(_box(0x7FFFFFFF, 'isom', ['heic']).sublist(0, 24)),
        PhotoType.heic,
      );
    });

    test('QA S04-26 AC2: a high-byte brand matches no brand, and a '
        'readable HEIC or HEIF brand in the same box still counts (D16)', () {
      final highMajor = _padded([
        ..._be32(24),
        ..._ascii('ftyp'),
        ..._high('heic'),
        0,
        0,
        0,
        0,
        ..._ascii('mif1'),
      ]);
      expect(sniffPhotoType(highMajor), PhotoType.heif);
      final highCompatible = _padded([
        ..._be32(28),
        ..._ascii('ftyp'),
        ..._ascii('mif1'),
        0,
        0,
        0,
        0,
        ..._high('heic'),
        ..._ascii('heic'),
      ]);
      expect(sniffPhotoType(highCompatible), PhotoType.heic);
      // Only high-byte brands: unknown, whatever they would mask to.
      for (final brand in ['heic', 'heix', 'mif1', 'msf1', 'avif']) {
        final only = _padded([
          ..._be32(24),
          ..._ascii('ftyp'),
          ..._high(brand),
          0,
          0,
          0,
          0,
          ..._high(brand),
        ]);
        expect(sniffPhotoType(only), isNull, reason: brand);
      }
      // A high byte in the minor version is not a brand and changes
      // nothing.
      final minor = _padded([
        ..._be32(20),
        ..._ascii('ftyp'),
        ..._ascii('heic'),
        0xFF,
        0xFF,
        0xFF,
        0xFF,
      ]);
      expect(sniffPhotoType(minor), PhotoType.heic);
    });

    test('QA S04-26 AC2: a high byte in the size-1 box\'s brands is no brand '
        'either', () {
      final bytes = _padded([
        ..._be32(1),
        ..._ascii('ftyp'),
        ..._be32(0),
        ..._be32(32),
        ..._high('heic'),
        0,
        0,
        0,
        0,
        ..._high('mif1'),
      ]);
      expect(sniffPhotoType(bytes), isNull);
    });

    test('QA S04-26 AC2: "ftyp" with any one byte over 0x7F is not a box '
        'name', () {
      for (var i = 0; i < 4; i++) {
        final name = _ascii('ftyp')..[i] |= 0x80;
        final bytes = _padded([..._be32(16), ...name, ..._ascii('heic')]);
        expect(sniffPhotoType(bytes), isNull, reason: 'byte $i');
      }
    });

    test('QA S04-26 AC2: JPEG and PNG are unchanged', () {
      expect(sniffPhotoType(_padded([0xFF, 0xD8, 0xFF, 0xE1])), PhotoType.jpeg);
      expect(
        sniffPhotoType(
          _padded([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        ),
        PhotoType.png,
      );
    });
  });

  group('QA S04-26 AC3: only accepted photos count as repeats', () {
    test('QA S04-26 AC3: copies of A with room for one: A is added and '
        'its copies are repeats of an added photo', () {
      final s = screenPhotos(
        [
          _Candidate('A'),
          _Candidate('A copy', hash: 'A'),
          _Candidate('A copy 2', hash: 'A'),
        ],
        existing: _live(19),
        target: PhotoTarget.entry,
      );
      expect(s.accepted.map((c) => c.name), ['A']);
      expect(_skips(s), [
        ('A copy', PhotoSkipReason.repeat),
        ('A copy 2', PhotoSkipReason.repeat),
      ]);
      expect(
        s.message,
        "2 photos are already on this entry, so they weren't added again.",
      );
    });

    test('QA S04-26 AC3: copies across the limit: with room for two, A, B, '
        'C, a copy of C and a copy of A: the copy of C is over the limit '
        'with C, the copy of A is a repeat', () {
      final s = screenPhotos(
        [
          _Candidate('A'),
          _Candidate('B'),
          _Candidate('C'),
          _Candidate('C copy', hash: 'C'),
          _Candidate('A copy', hash: 'A'),
        ],
        existing: _live(18),
        target: PhotoTarget.feature,
      );
      expect(s.accepted.map((c) => c.name), ['A', 'B']);
      expect(_skips(s), [
        ('A copy', PhotoSkipReason.repeat),
        ('C', PhotoSkipReason.overLimit),
        ('C copy', PhotoSkipReason.overLimit),
      ]);
      expect(
        s.message,
        "A copy is already on this map feature, so it wasn't added again. "
        "A map feature can have up to 20 photos, so 2 weren't added.",
      );
    });

    test('QA S04-26 AC3: a copy of a live photo is a repeat even with no '
        'room; a copy of a deleted one is neither a repeat nor counted', () {
      final full = screenPhotos(
        [_Candidate('L copy', hash: 'live-4'), _Candidate('B')],
        existing: _live(20),
        target: PhotoTarget.entry,
      );
      expect(_skips(full), [
        ('L copy', PhotoSkipReason.repeat),
        ('B', PhotoSkipReason.overLimit),
      ]);
      final deleted = screenPhotos(
        [
          _Candidate('D again', hash: 'gone'),
          _Candidate('D twice', hash: 'gone'),
        ],
        existing: _live(19, deleted: ['gone']),
        target: PhotoTarget.entry,
      );
      expect(deleted.accepted.map((c) => c.name), ['D again']);
      expect(_skips(deleted), [('D twice', PhotoSkipReason.repeat)]);
    });

    test('QA S04-26 AC3: the skipped list keeps its order: the checks\' '
        'skips in pick order, then those over the limit in pick order', () {
      final s = screenPhotos(
        [
          _Candidate('X.pdf', type: null),
          _Candidate('A'),
          _Candidate('B'),
          _Candidate('A copy', hash: 'A'),
          _Candidate('Huge', sizeBytes: maxPhotoBytes + 1),
          _Candidate('B copy', hash: 'B'),
          _Candidate('C'),
          _Candidate('Edge', sizeBytes: maxPhotoBytes),
        ],
        existing: _live(19),
        target: PhotoTarget.entry,
      );
      expect(s.accepted.map((c) => c.name), ['A']);
      expect(_skips(s), [
        ('X.pdf', PhotoSkipReason.notAPhoto),
        ('A copy', PhotoSkipReason.repeat),
        ('Huge', PhotoSkipReason.tooLarge),
        ('B', PhotoSkipReason.overLimit),
        ('B copy', PhotoSkipReason.overLimit),
        ('C', PhotoSkipReason.overLimit),
        ('Edge', PhotoSkipReason.overLimit),
      ]);
      expect(
        s.message,
        "3 photos weren't added. Check that each is a JPEG, PNG or HEIC "
        "photo of up to 50 MB that isn't already on this entry. An entry "
        "can have up to 20 photos, so 4 weren't added.",
      );
    });

    test('QA S04-26 AC3: with room for all, a copy of an earlier pick is a '
        'repeat and the order of accepted photos is the pick\'s', () {
      final s = screenPhotos(
        [
          _Candidate('C'),
          _Candidate('A'),
          _Candidate('C copy', hash: 'C'),
          _Candidate('B'),
        ],
        existing: _live(0),
        target: PhotoTarget.entry,
      );
      expect(s.accepted.map((c) => c.name), ['C', 'A', 'B']);
      expect(_skips(s), [('C copy', PhotoSkipReason.repeat)]);
    });

    test('QA S04-26 AC3: reserved over the limit, a negative reserved and a '
        'limit of 0 never throw and never accept past the room', () {
      final over = screenPhotos(
        [_Candidate('A'), _Candidate('A copy', hash: 'A')],
        existing: _live(10),
        reserved: 25,
        target: PhotoTarget.feature,
      );
      expect(over.accepted, isEmpty);
      expect(
        over.message,
        "A map feature can have up to 20 photos, so 2 weren't added.",
      );
      final negative = screenPhotos(
        [_Candidate('A'), _Candidate('B')],
        existing: _live(19),
        reserved: -5,
        target: PhotoTarget.feature,
      );
      expect(negative.accepted.map((c) => c.name), ['A']);
      final none = screenPhotos(
        [_Candidate('A')],
        existing: const [],
        limit: 0,
        target: PhotoTarget.entry,
      );
      expect(none.accepted, isEmpty);
      expect(
        none.message,
        "An entry can have up to 0 photos, so 1 wasn't added.",
      );
    });

    test('QA S04-26 AC3: an empty pick gives nothing and no message', () {
      final s = screenPhotos<_Candidate>(
        const [],
        existing: _live(20),
        target: PhotoTarget.entry,
      );
      expect(s.accepted, isEmpty);
      expect(s.skipped, isEmpty);
      expect(s.message, isNull);
    });
  });
}
