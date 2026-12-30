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

  group('S07-1 AC8: the census ids (D1 wire format)', () {
    // Worked out with Python's uuid.uuid5 over the netstring name
    // (2026-12-12), as the values above were. Don't update them; restore
    // the format. The species keys are examples, not the species file's.
    const entry = '0b6f1f0e-3333-4aaa-8bbb-000000000001';
    const feature = '0b6f1f0e-4444-4aaa-8bbb-000000000001';
    const property = '8a2c1f4e-3b7d-4e9a-9c1f-2d6e8b4a7c30';
    const custom = 'custom.0b6f1f0e-7777-4aaa-8bbb-000000000001';

    test('S07-1 AC8: censusSurveyId is derivedId of census_surveys and the '
        "entry id, pinned by Python's uuid5", () {
      expect(censusSurveyId(entry), '98482dab-2782-5643-821e-98ca392fc3ad');
      expect(censusSurveyId('e'), 'b54bef72-841a-5f2f-82a3-ea41c007d1a2');
      expect(censusSurveyId(entry), derivedId(['census_surveys', entry]));
      expect(censusSurveyId(entry), matches(_uuidV5));
    });

    test('S07-1 AC8: harvestRecordId is derivedId of harvest_records and the '
        "entry id, pinned by Python's uuid5", () {
      expect(harvestRecordId(entry), '0039b8b1-8f2a-56f8-b221-de962721df95');
      expect(harvestRecordId('e'), 'a014cae8-e1c0-50a5-8f69-c6a504d94bb1');
      expect(harvestRecordId(entry), derivedId(['harvest_records', entry]));
      expect(harvestRecordId(entry), matches(_uuidV5));
    });

    test('S07-1 AC8: firstRouteVisibilityId is derivedId of route_visibility '
        "and the feature id, pinned by Python's uuid5", () {
      expect(
        firstRouteVisibilityId(feature),
        '3d95d094-6721-5f28-878b-db70a99d425f',
      );
      expect(
        firstRouteVisibilityId('f'),
        '958b889a-d383-5133-9930-281df7d8157c',
      );
      expect(
        firstRouteVisibilityId(feature),
        derivedId(['route_visibility', feature]),
      );
      expect(firstRouteVisibilityId(feature), matches(_uuidV5));
    });

    test('S07-1 AC8: propertySpeciesId is derivedId of property_species, the '
        "property id and the species key, pinned by Python's uuid5", () {
      expect(
        propertySpeciesId(property, 'white_tailed_deer'),
        '467a5f80-76ec-5b36-a471-c9991eac17ac',
      );
      expect(
        propertySpeciesId(property, custom),
        '1c951f02-d1a0-56c4-80f5-327f691df97e',
      );
      expect(
        propertySpeciesId('p', 'k'),
        'cf0de1b1-d58a-580b-81a6-082aae99b7bb',
      );
      expect(
        propertySpeciesId(property, custom),
        derivedId(['property_species', property, custom]),
      );
      expect(propertySpeciesId(property, custom), matches(_uuidV5));
    });

    test('S07-1 AC8: each is the same on every call (nothing but its parts '
        'goes in) and different when any part differs, or for another '
        'table', () {
      expect(censusSurveyId(entry), censusSurveyId(entry));
      expect(harvestRecordId(entry), harvestRecordId(entry));
      expect(firstRouteVisibilityId(feature), firstRouteVisibilityId(feature));
      expect(
        propertySpeciesId(property, custom),
        propertySpeciesId(property, custom),
      );
      expect({
        censusSurveyId(entry),
        censusSurveyId('${entry}x'),
        harvestRecordId(entry),
        harvestRecordId('${entry}x'),
        firstRouteVisibilityId(entry),
        firstRouteVisibilityId(feature),
        firstPlacementId(feature),
        propertySpeciesId(property, custom),
        propertySpeciesId('other', custom),
        propertySpeciesId(property, 'custom.other'),
        mapSymbolChoiceId(property, custom),
      }, hasLength(11));
      // The property and the key are separate parts.
      expect(propertySpeciesId('ab', 'c'), isNot(propertySpeciesId('a', 'bc')));
    });
  });

  test('S10-1 (D84): entryDetailId is derivedId of entry_details, the entry id '
      "and the detail key, pinned by Python's uuid5; each part counts", () {
    const entry = '0b6f1f0e-3333-4aaa-8bbb-000000000001';
    expect(
      entryDetailId(entry, 'food_plot.crops'),
      '54235653-bbcf-5bbe-9868-b292f5e9b46b',
    );
    expect(entryDetailId('e', 'k'), '75eac0b6-d6bd-58dc-9e42-194e939bf4fd');
    expect(
      entryDetailId(entry, 'food_plot.crops'),
      derivedId(['entry_details', entry, 'food_plot.crops']),
    );
    expect(entryDetailId(entry, 'food_plot.crops'), matches(_uuidV5));
    expect({
      entryDetailId('ab', 'c'),
      entryDetailId('a', 'bc'),
      entryDetailId('ab', 'd'),
      censusSurveyId('ab'),
    }, hasLength(4));
  });

  test('S15-4 (D19): featurePracticeId is derivedId of feature_practices, the '
      "place id and the practice key, pinned by Python's uuid5; each part "
      'counts', () {
    const place = '0b6f1f0e-3333-4aaa-8bbb-000000000001';
    expect(
      featurePracticeId(place, 'practice-key-1'),
      '37b8586c-a00c-5ebe-914b-ecbe145aee70',
    );
    expect(featurePracticeId('f', 'k'), 'dc5ea478-9f89-5bcb-a48a-08941492f97c');
    expect(featurePracticeId(place, 'k'), matches(_uuidV5));
    expect({
      featurePracticeId('ab', 'c'),
      featurePracticeId('a', 'bc'),
      featurePracticeId('ab', 'd'),
      entryDetailId('ab', 'c'),
    }, hasLength(4));
  });

  test('S17-1 (D78, D109): nestBoxCheckId and featureFactId are derivedId of '
      "their table and their parts, pinned by Python's uuid5; each part "
      'counts', () {
    const id = '0b6f1f0e-3333-4aaa-8bbb-000000000001';
    expect(nestBoxCheckId(id), 'ad721d7c-4b0b-5b9b-8a5c-813967df88e9');
    expect(nestBoxCheckId('l'), 'd9d1f65c-5be5-577d-93c6-6fa788021caa');
    expect(
      featureFactId(id, 'nest_box.target_species'),
      '6d442cb6-5a24-594a-8e61-7ea8e0ca4a7e',
    );
    expect(featureFactId('f', 'k'), 'b76c804f-cacd-5181-9148-fffc30a2b912');
    expect({
      featureFactId('ab', 'c'),
      featureFactId('a', 'bc'),
      featureFactId('ab', 'd'),
      entryDetailId('ab', 'c'),
      featurePracticeId('ab', 'c'),
    }, hasLength(5));
  });
}
