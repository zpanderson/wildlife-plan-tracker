import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

/// A UUID v5 string, lowercase as the `uuid` package writes it.
final _uuidV5 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  // The expected ids below were worked out with another implementation
  // (Python's uuid.uuid5), so they pin D1's wire format: if one of these
  // tests fails, the namespace or the name format changed, and phones would
  // stop agreeing on ids. Don't update the values; restore the format.
  group('S03-25 AC1: derived ids (D1 wire format)', () {
    test('S03-25 AC1: the app namespace is fixed', () {
      expect(derivedIdNamespace, '315ef2f6-080b-4f13-b4c1-d0149114919b');
    });

    test('S03-25 AC1: the name is the parts as UTF-8 netstrings', () {
      expect(derivedIdName(['ab', 'c']), '2:ab,1:c,');
      expect(derivedIdName(['a', 'bc']), '1:a,2:bc,');
      expect(derivedIdName(['']), '0:,');
      // The length is in UTF-8 bytes, not characters.
      expect(derivedIdName(['é']), '2:é,');
      expect(
        derivedIdName(['practice_completions', 'p', 'k', '2026']),
        '20:practice_completions,1:p,1:k,4:2026,',
      );
    });

    test('S03-25 AC1: derivedId is the UUID v5 of the name', () {
      expect(derivedId(['ab', 'c']), 'f83242ae-b2ac-5771-9444-6256d21b527b');
      expect(derivedId(['a', 'bc']), 'f633a804-de54-5cc2-bdde-e5e4005b90ce');
      expect(derivedId(['é']), '08938a40-537e-5f99-8e8c-e56636982213');
      expect(derivedId(['ab', 'c']), matches(_uuidV5));
    });

    test('S03-25 AC1: the join is unambiguous', () {
      expect(derivedId(['ab', 'c']), isNot(derivedId(['a', 'bc'])));
      expect(derivedId(['a:b', 'c']), isNot(derivedId(['a', 'b:c'])));
      expect(derivedId(['a,', 'b']), isNot(derivedId(['a', ',b'])));
      expect(derivedId(['ab']), isNot(derivedId(['a', 'b'])));
      expect(derivedId(['a', '']), isNot(derivedId(['a'])));
    });

    test('S03-25 AC1: an empty list of parts is refused', () {
      expect(() => derivedId(const []), throwsArgumentError);
    });

    test('S03-25 AC1: a done mark id is derived from property, practice key '
        'and year', () {
      const propertyId = '8a2c1f4e-3b7d-4e9a-9c1f-2d6e8b4a7c30';
      const practiceKey = '5f0e2d1c-9a8b-4c7d-8e6f-1a2b3c4d5e6f';
      final id = practiceCompletionId(propertyId, practiceKey, 2026);
      expect(id, '8e3be430-5ea6-573a-b153-b4475b4c635c');
      expect(
        id,
        derivedId(['practice_completions', propertyId, practiceKey, '2026']),
      );
      expect(
        practiceCompletionId('p', 'k', 2026),
        derivedId(['practice_completions', 'p', 'k', '2026']),
      );
      expect(
        practiceCompletionId('p', 'k', 2026),
        '30aec393-34a1-57eb-bbd5-c7379d462a3d',
      );
      // Each part changes the id.
      expect({
        id,
        practiceCompletionId('other', practiceKey, 2026),
        practiceCompletionId(propertyId, 'other', 2026),
        practiceCompletionId(propertyId, practiceKey, 2027),
      }, hasLength(4));
    });
  });
}
