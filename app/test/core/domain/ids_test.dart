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

  group('S04-2 AC8: an icon choice id (D1 wire format)', () {
    // Worked out with Python's uuid.uuid5 over the netstring name, as the
    // values above were. Don't update them; restore the format.
    const propertyId = '8a2c1f4e-3b7d-4e9a-9c1f-2d6e8b4a7c30';

    test('S04-2 AC8: mapSymbolChoiceId is derivedId of map_symbol_choices, '
        'the property id and the symbol, pinned by a written-out value', () {
      final id = mapSymbolChoiceId(propertyId, 'feeder');
      expect(id, '3bafef99-97e5-5c95-b0d4-b05d38c62e8a');
      expect(id, derivedId(['map_symbol_choices', propertyId, 'feeder']));
      expect(id, matches(_uuidV5));
      expect(
        mapSymbolChoiceId('p', 'k'),
        '89aac47d-e6b0-52bb-9810-d0e124ee5837',
      );
    });

    test('S04-2 AC8: the same two parts give the same id on every call; '
        'each part changes it', () {
      expect(
        mapSymbolChoiceId(propertyId, 'feeder'),
        mapSymbolChoiceId(propertyId, 'feeder'),
      );
      expect({
        mapSymbolChoiceId(propertyId, 'feeder'),
        mapSymbolChoiceId(propertyId, 'waterSource'),
        mapSymbolChoiceId('other', 'feeder'),
      }, hasLength(3));
    });

    test('S04-2 AC8: it differs from practiceCompletionId for the same '
        'parts', () {
      expect(
        mapSymbolChoiceId('p', 'k'),
        isNot(derivedId(['practice_completions', 'p', 'k'])),
      );
      expect(
        derivedId(['practice_completions', 'p', 'k']),
        '1699c288-9dba-57d6-a42f-395580e1a451',
      );
      expect(
        mapSymbolChoiceId(propertyId, '2026'),
        isNot(practiceCompletionId(propertyId, '2026', 2026)),
      );
      expect(
        mapSymbolChoiceId('p', 'k'),
        isNot(practiceCompletionId('p', 'k', 2026)),
      );
    });
  });

  group('S06-1 AC6: a report answer id (D1 wire format)', () {
    // Worked out with Python's uuid.uuid5 over the netstring name, as the
    // values above were. Don't update them; restore the format.
    const propertyId = '8a2c1f4e-3b7d-4e9a-9c1f-2d6e8b4a7c30';

    test('S06-1 AC6: reportAnswerId is derivedId of report_answers, the '
        'property id, the year in decimal and the field key, pinned by a '
        'written-out value', () {
      final id = reportAnswerId(propertyId, 2026, 'pwd888.part3.member');
      expect(id, 'cbafc03a-3b7a-550c-aed3-6c064576c437');
      expect(
        id,
        derivedId([
          'report_answers',
          propertyId,
          '2026',
          'pwd888.part3.member',
        ]),
      );
      expect(id, matches(_uuidV5));
      expect(
        reportAnswerId('p', 2026, 'k'),
        'd5daf509-5052-5db8-9187-dd9aaa10a995',
      );
    });

    test('S06-1 AC6: the same three give the same id on every call (any '
        'phone: nothing but the three goes in); each one changes it', () {
      expect(
        reportAnswerId(propertyId, 2026, 'pwd888.part3.member'),
        reportAnswerId(propertyId, 2026, 'pwd888.part3.member'),
      );
      expect({
        reportAnswerId(propertyId, 2026, 'pwd888.part3.member'),
        reportAnswerId('other', 2026, 'pwd888.part3.member'),
        reportAnswerId(propertyId, 2025, 'pwd888.part3.member'),
        reportAnswerId(propertyId, 2026, 'pwd888.part3.name'),
      }, hasLength(4));
      // The year and the key are separate parts: 202 and "6k" aren't 2026
      // and "k".
      expect(
        reportAnswerId('p', 202, '6k'),
        isNot(reportAnswerId('p', 2026, 'k')),
      );
      // Another table's id from the same parts differs (table name first).
      expect(
        reportAnswerId('p', 2026, 'k'),
        isNot(practiceCompletionId('p', 'k', 2026)),
      );
    });
  });

  group('QA S06-1 AC6 (round 1): more known report answer ids', () {
    // Worked out by QA with Python's uuid.uuid5 over the netstring name
    // (2026-12-08), apart from the developer's two. Don't update them.
    test('QA S06-1 AC6 (round 1): a nested field key, the next year, and '
        "a package key (S06-4's) give the ids Python's uuid5 gives", () {
      const property = '0b6f1f0e-1111-4aaa-8bbb-000000000001';
      const grubber = 'pwd888.habitat.brush_management.mechanical.grubber';
      expect(
        reportAnswerId(property, 2026, grubber),
        '9156daa7-cb28-5be6-b483-50218a624dd2',
      );
      expect(
        reportAnswerId(property, 2027, grubber),
        '5c9050de-c0ef-5974-86af-bf55fdd2b6e1',
      );
      expect(
        reportAnswerId(
          property,
          2026,
          'package.document.0b6f1f0e-5555-4aaa-8bbb-000000000001',
        ),
        'cd228a10-3ad5-5fff-8c7a-073e2f0341fd',
      );
      for (final year in [1, 999, 2026, 10000]) {
        expect(
          reportAnswerId(property, year, grubber),
          matches(_uuidV5),
          reason: '$year',
        );
      }
    });
  });
}
