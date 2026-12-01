import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';

final class Candidate implements PhotoCandidate {
  Candidate(
    this.name, {
    this.sizeBytes = 3000000,
    this.type = PhotoType.jpeg,
    String? hash,
  }) : contentHash = hash ?? name;

  @override
  final String name;
  @override
  final int sizeBytes;
  @override
  final PhotoType? type;
  @override
  final String contentHash;

  @override
  String toString() => name;
}

PhotoScreening<Candidate> screen(
  List<Candidate> candidates, {
  List<ExistingPhoto> existing = const [],
  PhotoTarget target = PhotoTarget.entry,
}) => screenPhotos(candidates, existing: existing, target: target);

List<ExistingPhoto> live(int count) => [
  for (var i = 0; i < count; i++)
    (contentHash: 'existing-$i', isDeleted: false),
];

void main() {
  group('S03-14 AC9: screenPhotos', () {
    test('S03-14 AC9: with none skipped there is no message, and the order is kept', () {
      final picks = [Candidate('c'), Candidate('a'), Candidate('b')];
      final result = screen(picks);
      expect(result.accepted, picks);
      expect(result.skipped, isEmpty);
      expect(result.message, isNull);
    });

    test('S03-14 AC9: one that isn\'t JPEG, PNG or HEIC', () {
      final result = screen([
        Candidate('IMG_0001.gif', type: null),
        Candidate('ok.jpg'),
      ]);
      expect(result.accepted.map((c) => c.name), ['ok.jpg']);
      expect(
        result.message,
        "IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos.",
      );
      expect(result.skipped.single.$2, PhotoSkipReason.notAPhoto);
    });

    test('S03-14 AC9: PNG, HEIC and HEIF are accepted', () {
      final result = screen([
        Candidate('a.png', type: PhotoType.png),
        Candidate('b.heic', type: PhotoType.heic),
        Candidate('c.heif', type: PhotoType.heif),
      ]);
      expect(result.accepted, hasLength(3));
    });

    test('S03-14 AC9: one larger than 50 MB; 50,000,000 bytes is accepted and 50,000,001 isn\'t', () {
      final result = screen([
        Candidate('IMG_0002.jpg', sizeBytes: 50000001),
        Candidate('edge.jpg', sizeBytes: 50000000),
      ]);
      expect(result.accepted.map((c) => c.name), ['edge.jpg']);
      expect(
        result.message,
        "IMG_0002.jpg wasn't added because it's larger than 50 MB.",
      );
      expect(maxPhotoBytes, 50000000);
    });

    test('S03-14 AC9: one with the hash of a photo already on the target', () {
      final result = screen(
        [Candidate('IMG_0003.jpg', hash: 'h')],
        existing: [(contentHash: 'h', isDeleted: false)],
      );
      expect(result.accepted, isEmpty);
      expect(
        result.message,
        "IMG_0003.jpg is already on this entry, so it wasn't added again.",
      );
    });

    test('S03-14 AC9: one with the hash of a photo earlier in the pick', () {
      final result = screen([
        Candidate('first.jpg', hash: 'h'),
        Candidate('IMG_0003.jpg', hash: 'h'),
      ]);
      expect(result.accepted.map((c) => c.name), ['first.jpg']);
      expect(
        result.message,
        "IMG_0003.jpg is already on this entry, so it wasn't added again.",
      );
    });

    test('S03-14 AC9: on a feature, "this map feature" and "A map feature"', () {
      expect(
        screen(
          [Candidate('IMG_0003.jpg', hash: 'h')],
          existing: [(contentHash: 'h', isDeleted: false)],
          target: PhotoTarget.feature,
        ).message,
        "IMG_0003.jpg is already on this map feature, so it wasn't added again.",
      );
      expect(
        screen(
          [Candidate('a'), Candidate('b')],
          existing: live(19),
          target: PhotoTarget.feature,
        ).message,
        "A map feature can have up to 20 photos, so 1 wasn't added.",
      );
      expect(
        screen([
          Candidate('a', type: null),
          Candidate('b', sizeBytes: maxPhotoBytes + 1),
        ], target: PhotoTarget.feature).message,
        "2 photos weren't added. Check that each is a JPEG, PNG or HEIC photo "
        "of up to 50 MB that isn't already on this map feature.",
      );
    });

    test('S03-14 AC9: a deleted photo\'s hash isn\'t a repeat', () {
      final result = screen(
        [Candidate('again.jpg', hash: 'h')],
        existing: [(contentHash: 'h', isDeleted: true)],
      );
      expect(result.accepted, hasLength(1));
      expect(result.message, isNull);
    });

    test('S03-14 AC9: with 18 photos on the target and a pick of 3 good ones, the first 2 are accepted', () {
      final picks = [Candidate('a'), Candidate('b'), Candidate('c')];
      final result = screen(picks, existing: live(18));
      expect(result.accepted, picks.sublist(0, 2));
      expect(result.skipped.single, (picks[2], PhotoSkipReason.overLimit));
      expect(
        result.message,
        "An entry can have up to 20 photos, so 1 wasn't added.",
      );
    });

    test('S03-14 AC9: some over the limit: "so 3 weren\'t added"', () {
      final picks = [for (var i = 0; i < 5; i++) Candidate('p$i')];
      final result = screen(picks, existing: live(18));
      expect(result.accepted, hasLength(2));
      expect(
        result.message,
        "An entry can have up to 20 photos, so 3 weren't added.",
      );
    });

    test('S03-14 AC9: deleted photos don\'t count toward the limit', () {
      final existing = [
        ...live(18),
        for (var i = 0; i < 5; i++)
          (contentHash: 'deleted-$i', isDeleted: true),
      ];
      final result = screen([
        Candidate('a'),
        Candidate('b'),
      ], existing: existing);
      expect(result.accepted, hasLength(2));
      expect(result.message, isNull);
    });

    test('S03-14 AC9: the limit is applied after the other checks', () {
      // 18 on the entry, a GIF first, then 2 good ones: both good ones fit.
      final result = screen([
        Candidate('IMG_0001.gif', type: null),
        Candidate('a'),
        Candidate('b'),
      ], existing: live(18));
      expect(result.accepted.map((c) => c.name), ['a', 'b']);
      expect(
        result.message,
        "IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos.",
      );
    });

    test('S03-14 AC9: several, all for one of the first three reasons', () {
      expect(
        screen([for (var i = 0; i < 3; i++) Candidate('g$i', type: null)])
            .message,
        "3 photos weren't added. Choose JPEG, PNG or HEIC photos.",
      );
      expect(
        screen([
          for (var i = 0; i < 3; i++) Candidate('b$i', sizeBytes: 60000000),
        ]).message,
        "3 photos weren't added because they're larger than 50 MB.",
      );
      expect(
        screen([
          for (var i = 0; i < 3; i++) Candidate('r$i', hash: 'existing-$i'),
        ], existing: live(3)).message,
        "3 photos are already on this entry, so they weren't added again.",
      );
    });

    test('S03-14 AC9: several, for different reasons', () {
      final result = screen([
        Candidate('g', type: null),
        Candidate('big', sizeBytes: 60000000),
        Candidate('repeat', hash: 'existing-0'),
      ], existing: live(1));
      expect(
        result.message,
        "3 photos weren't added. Check that each is a JPEG, PNG or HEIC photo "
        "of up to 50 MB that isn't already on this entry.",
      );
    });

    test('S03-14 AC9: a full target accepts none', () {
      final result = screen([Candidate('a')], existing: live(20));
      expect(result.accepted, isEmpty);
      expect(
        result.message,
        "An entry can have up to 20 photos, so 1 wasn't added.",
      );
      expect(maxPhotosPerTarget, 20);
    });

    test('S03-14 AC9 (assumption): another reason and the limit give both sentences', () {
      final result = screen([
        Candidate('IMG_0001.gif', type: null),
        Candidate('a'),
        Candidate('b'),
        Candidate('c'),
      ], existing: live(18));
      expect(result.accepted, hasLength(2));
      expect(
        result.message,
        "IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos. "
        "An entry can have up to 20 photos, so 1 wasn't added.",
      );
    });
  });
}
