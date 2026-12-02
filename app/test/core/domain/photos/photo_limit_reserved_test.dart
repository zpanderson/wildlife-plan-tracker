// D03-172: photos still being prepared from an earlier pick count toward
// the 20 (S03-14 AC9, S03-15 AC3).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';

import 'photo_screening_test.dart' show Candidate, live;

void main() {
  group('S03-14 AC9 (D03-172): photos being prepared count toward the '
      'limit', () {
    test('S03-14 AC9 (D03-172): with 17 live and 2 reserved, 1 of 3 fits '
        'and the message names the limit', () {
      final screening = screenPhotos(
        [Candidate('a'), Candidate('b'), Candidate('c')],
        existing: live(17),
        reserved: 2,
        target: PhotoTarget.entry,
      );
      expect(screening.accepted.map((c) => c.name), ['a']);
      expect(
        screening.message,
        "An entry can have up to 20 photos, so 2 weren't added.",
      );
    });

    test('S03-14 AC9 (D03-172): with 18 live and 2 reserved, none fits; '
        'a negative reserve counts as none', () {
      expect(
        screenPhotos(
          [Candidate('a')],
          existing: live(18),
          reserved: 2,
          target: PhotoTarget.feature,
        ).message,
        "A map feature can have up to 20 photos, so 1 wasn't added.",
      );
      expect(
        screenPhotos(
          [Candidate('a')],
          existing: live(19),
          reserved: -3,
          target: PhotoTarget.entry,
        ).accepted,
        hasLength(1),
      );
    });

    test('S03-15 AC3 (D03-172): PhotoIntakeTarget.remaining leaves out '
        'the live and reserved photos, never below 0; deleted ones free '
        'their place', () {
      PhotoIntakeTarget target(int live, int reserved, {int deleted = 0}) =>
          PhotoIntakeTarget(
            kind: PhotoTarget.entry,
            propertyId: 'p',
            existing: [
              for (var i = 0; i < live; i++)
                (contentHash: 'l$i', isDeleted: false),
              for (var i = 0; i < deleted; i++)
                (contentHash: 'd$i', isDeleted: true),
            ],
            reserved: reserved,
          );
      expect(target(0, 0).remaining, 20);
      expect(target(17, 2).remaining, 1);
      expect(target(18, 2).remaining, 0);
      expect(target(19, 4).remaining, 0);
      expect(target(10, 2, deleted: 5).remaining, 8);
    });

    test('S03-14 AC9: overLimitMessage, one and several', () {
      expect(
        overLimitMessage(PhotoTarget.entry, 1),
        "An entry can have up to 20 photos, so 1 wasn't added.",
      );
      expect(
        overLimitMessage(PhotoTarget.feature, 3),
        "A map feature can have up to 20 photos, so 3 weren't added.",
      );
    });
  });
}
