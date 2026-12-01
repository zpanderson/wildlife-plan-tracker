import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';

void main() {
  group('S03-14 AC12: labels', () {
    test('S03-14 AC12: photoCountLabel gives "1 photo" and "3 photos"', () {
      expect(photoCountLabel(1), '1 photo');
      expect(photoCountLabel(3), '3 photos');
      expect(photoCountLabel(0), '0 photos');
      expect(photoCountLabel(1200), '1,200 photos');
    });

    test('S03-14 AC12: takenLabel gives "Taken Mar 14, 2026 at 3:42 PM" for a local time', () {
      expect(
        takenLabel(DateTime(2026, 3, 14, 15, 42, 7)),
        'Taken Mar 14, 2026 at 3:42 PM',
      );
    });

    test('S03-14 AC12: takenLabel gives "Date taken unknown" without one', () {
      expect(takenLabel(null), 'Date taken unknown');
    });

    test('S03-14 AC12: photoOriginLabel gives "Taken in app" and "Imported from gallery" (PHO-10)', () {
      expect(photoOriginLabel(PhotoOrigin.camera), 'Taken in app');
      expect(photoOriginLabel(PhotoOrigin.gallery), 'Imported from gallery');
      expect(PhotoOrigin.fromName('camera'), PhotoOrigin.camera);
      expect(PhotoOrigin.fromName('gallery'), PhotoOrigin.gallery);
      expect(PhotoOrigin.fromName('scanner'), isNull);
    });

    test('S03-14 AC12: validateCaption accepts 200 characters and gives "Use 200 characters or fewer" for 201', () {
      expect(validateCaption('a' * 200), isNull);
      expect(validateCaption('a' * 201), 'Use 200 characters or fewer');
      expect(validateCaption(''), isNull);
    });

    test(
      'S03-14 AC12: characters are counted as the user sees them (S02-7 AC2)',
      () {
        // 200 emoji with skin tones are 200 characters.
        expect(validateCaption('👍🏽' * 200), isNull);
        expect(validateCaption('👍🏽' * 201), 'Use 200 characters or fewer');
        // Surrounding spaces don't count.
        expect(validateCaption('  ${'a' * 200}  '), isNull);
      },
    );

    test('S03-14 AC12: a caption of only spaces is saved as none', () {
      expect(cleanCaption('   '), isNull);
      expect(cleanCaption(''), isNull);
      expect(cleanCaption(null), isNull);
      expect(cleanCaption('  Feeder at dawn '), 'Feeder at dawn');
    });
  });
}
