import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/count_word.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

// dart format off
/// The catalog table from docs/backlog/sprint-01.md (S01-3), in file order:
/// key, activity, name, unit, (window start, window end), frequency.
final expectedRows = <(String, Activity, String, PracticeUnit, (int, int), Frequency)>[
  ('grazing_management', Activity.habitatControl, 'Grazing management', PracticeUnit.acres, (1, 12), Frequency.ongoing),
  ('prescribed_burning', Activity.habitatControl, 'Prescribed burning', PracticeUnit.acres, (12, 3), Frequency.once),
  ('range_reseeding', Activity.habitatControl, 'Range reseeding', PracticeUnit.acres, (1, 12), Frequency.once),
  ('brush_management', Activity.habitatControl, 'Brush management', PracticeUnit.acres, (8, 2), Frequency.once),
  ('forest_management', Activity.habitatControl, 'Forest management', PracticeUnit.acres, (1, 12), Frequency.once),
  ('riparian_wetland_management', Activity.habitatControl, 'Riparian and wetland management', PracticeUnit.acres, (1, 12), Frequency.ongoing),
  ('species_of_concern_habitat', Activity.habitatControl, 'Protecting habitat for species of concern', PracticeUnit.acres, (1, 12), Frequency.ongoing),
  ('exotic_invasive_control', Activity.habitatControl, 'Controlling exotic or invasive species', PracticeUnit.acres, (1, 12), Frequency.once),
  ('wildlife_restoration', Activity.habitatControl, 'Wildlife restoration', PracticeUnit.acres, (1, 12), Frequency.once),
  ('pond_construction', Activity.erosionControl, 'Pond construction', PracticeUnit.each, (1, 12), Frequency.once),
  ('gully_shaping', Activity.erosionControl, 'Gully shaping', PracticeUnit.acres, (1, 12), Frequency.once),
  ('bank_revegetation', Activity.erosionControl, 'Revegetating stream, pond or wetland banks', PracticeUnit.acres, (1, 12), Frequency.once),
  ('critical_area_planting', Activity.erosionControl, 'Planting critical areas', PracticeUnit.acres, (1, 12), Frequency.once),
  ('dike_levee_management', Activity.erosionControl, 'Dike or levee management', PracticeUnit.each, (1, 12), Frequency.once),
  ('water_diversion', Activity.erosionControl, 'Water diversion', PracticeUnit.each, (1, 12), Frequency.once),
  ('predator_management', Activity.predatorControl, 'Coyote and other predator management', PracticeUnit.head, (1, 12), Frequency.ongoing),
  ('predator_control_pre_fawning', Activity.predatorControl, 'Predator control, pre-fawning', PracticeUnit.head, (2, 5), Frequency.ongoing),
  ('feral_hog_control', Activity.predatorControl, 'Feral hog control', PracticeUnit.head, (1, 12), Frequency.ongoing),
  ('fire_ant_control', Activity.predatorControl, 'Fire ant control', PracticeUnit.acres, (1, 12), Frequency.once),
  // S02-3: TPWD's cowbird trapping season, March 1 to May 31.
  ('cowbird_control', Activity.predatorControl, 'Cowbird control', PracticeUnit.head, (3, 5), Frequency.ongoing),
  ('grackle_starling_sparrow_control', Activity.predatorControl, 'Grackle, starling and house sparrow control', PracticeUnit.head, (1, 12), Frequency.ongoing),
  ('troughs_and_drinkers', Activity.supplementalWater, 'Wildlife troughs and drinkers', PracticeUnit.each, (1, 12), Frequency.once),
  ('well_windmill_overflow', Activity.supplementalWater, 'Well or windmill overflow', PracticeUnit.each, (1, 12), Frequency.ongoing),
  ('marsh_wetland_development', Activity.supplementalWater, 'Marsh or wetland development', PracticeUnit.acres, (1, 12), Frequency.once),
  ('spring_development', Activity.supplementalWater, 'Spring development', PracticeUnit.each, (1, 12), Frequency.once),
  ('pond_tank_improvements', Activity.supplementalWater, 'Pond and tank improvements', PracticeUnit.each, (1, 12), Frequency.once),
  ('water_source_checks', Activity.supplementalWater, 'Water source checks', PracticeUnit.each, (5, 9), Frequency.monthly),
  // S02-22 AC4: TPWD's Appendix N timing, by the owner's decision (Q34).
  ('food_plots_warm_season', Activity.supplementalFood, 'Warm-season food plots', PracticeUnit.acres, (4, 5), Frequency.once),
  ('food_plots_cool_season', Activity.supplementalFood, 'Cool-season food plots', PracticeUnit.acres, (9, 10), Frequency.once),
  ('feeders_and_minerals', Activity.supplementalFood, 'Feeders and mineral supplements', PracticeUnit.each, (1, 12), Frequency.weekly),
  ('tame_pasture_old_fields_cropland', Activity.supplementalFood, 'Managing tame pasture, old fields and cropland', PracticeUnit.acres, (1, 12), Frequency.ongoing),
  ('forage_grazing_burning_reseeding', Activity.supplementalFood, 'Grazing, burning or reseeding for forage', PracticeUnit.acres, (1, 12), Frequency.once),
  ('nest_boxes', Activity.supplementalShelter, 'Nest box setup and cleaning', PracticeUnit.each, (1, 2), Frequency.once),
  ('brush_piles_slash', Activity.supplementalShelter, 'Brush piles and slash', PracticeUnit.each, (1, 12), Frequency.once),
  ('fence_line_management', Activity.supplementalShelter, 'Fence-line management', PracticeUnit.miles, (1, 12), Frequency.once),
  ('hay_meadow_pasture_cover', Activity.supplementalShelter, 'Managing hay meadows and pasture for cover', PracticeUnit.acres, (1, 12), Frequency.ongoing),
  ('half_cutting', Activity.supplementalShelter, 'Half-cutting trees or shrubs', PracticeUnit.acres, (1, 12), Frequency.once),
  ('woody_cover_planting', Activity.supplementalShelter, 'Planting woody cover', PracticeUnit.acres, (1, 12), Frequency.once),
  ('snags', Activity.supplementalShelter, 'Keeping snags', PracticeUnit.each, (1, 12), Frequency.ongoing),
  ('spotlight_counts', Activity.census, 'Spotlight counts', PracticeUnit.each, (8, 10), Frequency.times(3)),
  ('incidental_observations', Activity.census, 'Incidental observations', PracticeUnit.each, (1, 12), Frequency.ongoing),
  // S02-3: PWD-885's "5 one hour counts per stand required".
  ('stand_counts', Activity.census, 'Stand counts', PracticeUnit.each, (1, 12), Frequency.times(5)),
  ('aerial_counts', Activity.census, 'Aerial counts', PracticeUnit.each, (1, 12), Frequency.once),
  ('track_scent_stations', Activity.census, 'Track counts and scent stations', PracticeUnit.each, (1, 12), Frequency.once),
  // S02-3: transects "run at least 3 times" in every TPWD guideline.
  ('daylight_herd_composition', Activity.census, 'Daylight herd composition counts', PracticeUnit.each, (1, 12), Frequency.times(3)),
  ('harvest_records', Activity.census, 'Harvest records', PracticeUnit.head, (11, 1), Frequency.ongoing),
  // S02-3: "Annually (normally during the winter)" in every TPWD guideline.
  ('browse_surveys', Activity.census, 'Browse surveys', PracticeUnit.each, (12, 2), Frequency.once),
  ('nongame_species_surveys', Activity.census, 'Nongame and protected species surveys', PracticeUnit.each, (1, 12), Frequency.once),
  ('camera_survey', Activity.census, 'Game-camera survey', PracticeUnit.each, (8, 9), Frequency.once),
  // S06-16 AC1: version 5 adds the form's two practices, at the end.
  ('fence_modification', Activity.habitatControl, 'Fence modification', PracticeUnit.miles, (1, 12), Frequency.once),
  ('tame_grass_transition', Activity.supplementalFood, 'Transition management of tame grass monocultures', PracticeUnit.acres, (1, 12), Frequency.once),
  // S17-4: version 10 adds it at the end.
  ('nest_box_checks', Activity.census, 'Nest box checks', PracticeUnit.each, (2, 7), Frequency.ongoing),
];
// dart format on

/// The 11 practices with windows from the requirements' seasonal calendar.
final calendarWindows = <String, TimingWindow>{
  'prescribed_burning': TimingWindow(12, 3),
  'brush_management': TimingWindow(8, 2),
  'predator_control_pre_fawning': TimingWindow(2, 5),
  'feral_hog_control': TimingWindow(1, 12),
  'water_source_checks': TimingWindow(5, 9),
  // S02-22 AC4: Apr-May, TPWD's Appendix N timing (the owner's Q34 answer).
  'food_plots_warm_season': TimingWindow(4, 5),
  'food_plots_cool_season': TimingWindow(9, 10),
  'nest_boxes': TimingWindow(1, 2),
  'spotlight_counts': TimingWindow(8, 10),
  'camera_survey': TimingWindow(8, 9),
  'harvest_records': TimingWindow(11, 1),
};

Catalog loadBundledCatalog() =>
    parseCatalog(File('assets/catalog/practices.json').readAsStringSync());

/// A valid one-practice catalog document; [edit] changes the practice.
String catalogJson({
  void Function(Map<String, Object?> practice)? edit,
  List<Map<String, Object?>>? extra,
}) {
  final practice = <String, Object?>{
    'key': 'prescribed_burning',
    'activity': 'habitatControl',
    'name': 'Prescribed burning',
    'defaultUnit': 'acres',
    'defaultWindow': {'startMonth': 12, 'endMonth': 3},
    'defaultFrequency': {'kind': 'once'},
  };
  edit?.call(practice);
  return jsonEncode({
    'format': 1,
    'version': 1,
    'updated': '2026-11-28',
    'source': 'Test catalog',
    'practices': [practice, ...?extra],
  });
}

Matcher formatExceptionMentioning(String text) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  late Catalog catalog;

  setUpAll(() {
    catalog = loadBundledCatalog();
  });

  // S02-3 AC4 and AC6: version 2, checked against TPWD on 2026-11-30.
  // S02-22 AC4: version 3 changes warm-season food plots' window.
  // S03-32 AC3: version 4 changes only `source`, on 2026-12-02.
  // S06-16 AC1: version 5 adds two practices (51), on 2026-12-10.
  // S08-9: version 6 adds what `each` practices count, on 2026-12-21.
  // S11-4: version 7 adds the amount's help, on 2026-12-23.
  // S12-1: version 8 adds what a practice picks on the map, the same day.
  // S13-2: version 9 adds bat houses and raptor poles to it, the same day.
  // S17-4: version 10 adds "Nest box checks" (52), on 2026-12-29.
  test('S01-3 AC1: the bundled file parses to 52 practices with metadata', () {
    expect(catalog.practices, hasLength(52));
    expect(catalog.version, 10);
    expect(catalog.updated, '2026-12-29');
    expect(catalog.source.trim(), isNotEmpty);
  });

  test('S01-3 AC2: each activity has the number of practices in the table', () {
    final counts = {
      for (final activity in Activity.values)
        activity: catalog.forActivity(activity).length,
    };
    expect(counts, {
      // S06-16 AC1: fence modification and tame grass transition.
      Activity.habitatControl: 10,
      Activity.erosionControl: 6,
      Activity.predatorControl: 6,
      Activity.supplementalWater: 6,
      Activity.supplementalFood: 6,
      Activity.supplementalShelter: 7,
      // S17-4: nest box checks.
      Activity.census: 11,
    });
  });

  test('S01-3 AC3: every key is unique and matches ^[a-z][a-z0-9_]*\$', () {
    final keys = catalog.practices.map((p) => p.key).toList();
    expect(keys.toSet(), hasLength(keys.length));
    final pattern = RegExp(r'^[a-z][a-z0-9_]*$');
    for (final key in keys) {
      expect(pattern.hasMatch(key), isTrue, reason: key);
    }
  });

  test(
    'S06-4 (design 6.6, Q228): no catalog key in practices.json has a '
    "dot, so an item_for answer's third segment is the whole catalog key",
    () {
      // Read from the file itself, not through the parser, so a looser parser
      // couldn't hide one.
      final json = jsonDecode(
        File('assets/catalog/practices.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final keys = [
        for (final practice
            in (json['practices']! as List<Object?>)
                .cast<Map<String, Object?>>())
          practice['key']! as String,
      ];
      expect(keys, hasLength(catalog.practices.length));
      for (final key in keys) {
        expect(key, isNot(contains('.')), reason: key);
      }
    },
  );

  test('S01-3 AC4: the 11 seasonal calendar practices have their windows', () {
    expect(calendarWindows, hasLength(11));
    calendarWindows.forEach((key, window) {
      final practice = catalog.byKey(key);
      expect(practice, isNotNull, reason: key);
      expect(practice!.defaultWindow, window, reason: key);
    });
    expect(catalog.byKey('prescribed_burning')!.defaultWindow.label, 'Dec–Mar');
    expect(catalog.byKey('harvest_records')!.defaultWindow.label, 'Nov–Jan');
  });

  // S02-3 AC2: a window outside the calendar changes only where TPWD states
  // one statewide: cowbird trapping (Mar-May) and browse surveys (Dec-Feb).
  test('S01-3 AC5: practices not in the calendar default to Jan-Dec, except TPWD\'s statewide windows', () {
    expect(
      catalog.byKey('grazing_management')!.defaultWindow,
      TimingWindow(1, 12),
    );
    expect(
      catalog.byKey('fire_ant_control')!.defaultWindow,
      TimingWindow(1, 12),
    );
    final others = catalog.practices.where(
      (p) => !calendarWindows.containsKey(p.key),
    );
    // S06-16 AC1: version 5's two practices are year-round (40). S17-4:
    // nest box checks have the app's own starter window, February to July.
    expect(others, hasLength(41));
    const tpwdWindows = {
      'cowbird_control',
      'browse_surveys',
      'nest_box_checks',
    };
    expect(catalog.byKey('cowbird_control')!.defaultWindow, TimingWindow(3, 5));
    expect(catalog.byKey('browse_surveys')!.defaultWindow, TimingWindow(12, 2));
    for (final practice in others.where((p) => !tpwdWindows.contains(p.key))) {
      expect(practice.defaultWindow, TimingWindow(1, 12), reason: practice.key);
      expect(practice.defaultWindow.label, 'Year-round', reason: practice.key);
    }
  });

  test('S01-3 AC6: spot-checked default units and frequencies', () {
    void check(
      String key,
      PracticeUnit unit,
      Frequency frequency,
      String label,
    ) {
      final practice = catalog.byKey(key)!;
      expect(practice.defaultUnit, unit, reason: key);
      expect(practice.defaultFrequency, frequency, reason: key);
      expect(practice.defaultFrequency.label, label, reason: key);
    }

    check('prescribed_burning', PracticeUnit.acres, Frequency.once, 'Once');
    check(
      'feeders_and_minerals',
      PracticeUnit.each,
      Frequency.weekly,
      'Weekly',
    );
    check(
      'spotlight_counts',
      PracticeUnit.each,
      Frequency.times(3),
      '3 times a year',
    );
    check('fence_line_management', PracticeUnit.miles, Frequency.once, 'Once');
    check('harvest_records', PracticeUnit.head, Frequency.ongoing, 'Ongoing');
  });

  test(
    'S01-3 AC6: every practice matches the catalog table, in file order',
    () {
      expect(expectedRows, hasLength(52));
      expect(
        catalog.practices.map((p) => p.key).toList(),
        expectedRows.map((r) => r.$1).toList(),
      );
      for (final (key, activity, name, unit, (start, end), frequency)
          in expectedRows) {
        final practice = catalog.byKey(key)!;
        expect(practice.activity, activity, reason: key);
        expect(practice.name, name, reason: key);
        expect(practice.defaultUnit, unit, reason: key);
        expect(practice.defaultWindow, TimingWindow(start, end), reason: key);
        expect(practice.defaultFrequency, frequency, reason: key);
        expect(practice.guidance, isNull, reason: key);
      }
    },
  );

  group('malformed practices', () {
    test('S01-3 AC7: unknown activity', () {
      expect(
        () => parseCatalog(catalogJson(edit: (p) => p['activity'] = 'water')),
        formatExceptionMentioning('prescribed_burning'),
      );
    });

    test('S01-3 AC7: unknown unit', () {
      expect(
        () =>
            parseCatalog(catalogJson(edit: (p) => p['defaultUnit'] = 'pounds')),
        formatExceptionMentioning('prescribed_burning'),
      );
    });

    test('S01-3 AC7: a month of 13', () {
      expect(
        () => parseCatalog(
          catalogJson(
            edit: (p) => p['defaultWindow'] = {'startMonth': 13, 'endMonth': 3},
          ),
        ),
        formatExceptionMentioning('prescribed_burning'),
      );
      expect(
        () => parseCatalog(
          catalogJson(
            edit: (p) => p['defaultWindow'] = {'startMonth': 1, 'endMonth': 13},
          ),
        ),
        formatExceptionMentioning('prescribed_burning'),
      );
    });

    test('S01-3 AC7: a duplicate key', () {
      final second = <String, Object?>{
        'key': 'brush_management',
        'activity': 'habitatControl',
        'name': 'Brush management',
        'defaultUnit': 'acres',
        'defaultWindow': {'startMonth': 8, 'endMonth': 2},
        'defaultFrequency': {'kind': 'once'},
      };
      final duplicate = {...second, 'name': 'Brush management again'};
      expect(
        () => parseCatalog(catalogJson(extra: [second, duplicate])),
        formatExceptionMentioning('brush_management'),
      );
    });

    test('S01-3 AC7: a missing name', () {
      expect(
        () => parseCatalog(catalogJson(edit: (p) => p.remove('name'))),
        formatExceptionMentioning('prescribed_burning'),
      );
      expect(
        () => parseCatalog(catalogJson(edit: (p) => p['name'] = '')),
        formatExceptionMentioning('prescribed_burning'),
      );
    });

    test('S01-3 AC7: a missing key names the index', () {
      final second = <String, Object?>{
        'activity': 'census',
        'name': 'No key',
        'defaultUnit': 'each',
        'defaultWindow': {'startMonth': 1, 'endMonth': 12},
        'defaultFrequency': {'kind': 'once'},
      };
      expect(
        () => parseCatalog(catalogJson(extra: [second])),
        formatExceptionMentioning('index 1'),
      );
    });

    test('S01-3 AC7: an unknown frequency or bad key pattern', () {
      expect(
        () => parseCatalog(
          catalogJson(edit: (p) => p['defaultFrequency'] = {'kind': 'daily'}),
        ),
        formatExceptionMentioning('prescribed_burning'),
      );
      expect(
        () => parseCatalog(
          catalogJson(edit: (p) => p['key'] = 'Prescribed-Burning'),
        ),
        formatExceptionMentioning('Prescribed-Burning'),
      );
    });

    test('S01-3 AC7: the valid template itself parses', () {
      expect(
        parseCatalog(catalogJson()).practices.single.key,
        'prescribed_burning',
      );
    });
  });

  test('catalog metadata and top-level shape are validated', () {
    expect(() => parseCatalog('not json'), throwsFormatException);
    expect(() => parseCatalog('[]'), throwsFormatException);
    expect(
      () => parseCatalog(
        jsonEncode({
          'format': 1,
          'version': 1,
          'updated': '2026-11-28',
          'source': '',
          'practices': <Object?>[],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseCatalog(
        jsonEncode({
          'format': 1,
          'version': 1,
          'updated': 'Nov 28',
          'source': 'x',
          'practices': <Object?>[],
        }),
      ),
      throwsFormatException,
    );
  });

  test('S01-3 AC8: forActivity(census) returns only census practices in file order', () {
    final census = catalog.forActivity(Activity.census);
    expect(census.every((p) => p.activity == Activity.census), isTrue);
    expect(census.map((p) => p.key).toList(), [
      'spotlight_counts',
      'incidental_observations',
      'stand_counts',
      'aerial_counts',
      'track_scent_stations',
      'daylight_herd_composition',
      'harvest_records',
      'browse_surveys',
      'nongame_species_surveys',
      'camera_survey',
      'nest_box_checks',
    ]);
    final fileOrder = catalog.practices
        .where((p) => p.activity == Activity.census)
        .toList();
    expect(census, fileOrder);
  });

  group('S08-9: what an `each` practice counts (countWord, Q283)', () {
    test('S08-9: every bundled `each` practice says what it counts, and no '
        'other practice has a word', () {
      for (final p in catalog.practices) {
        if (p.defaultUnit == PracticeUnit.each) {
          expect(p.countWord, isNotNull, reason: p.key);
        } else {
          expect(p.countWord, isNull, reason: p.key);
        }
      }
      expect(
        catalog.countWordOf('nest_boxes'),
        const CountWord(one: 'box', other: 'boxes'),
      );
      expect(
        catalog.countWordOf('troughs_and_drinkers'),
        const CountWord(one: 'trough', other: 'troughs'),
      );
      expect(
        catalog.countWordOf('spotlight_counts'),
        const CountWord(one: 'count', other: 'counts'),
      );
      expect(catalog.countWordOf(null), isNull);
      expect(catalog.countWordOf('no_such_practice'), isNull);
    });

    // S11-4 (2026-12-23): version 7 adds `amountHelp` to version 6's words.
    // S12-1 (2026-12-23): the bundled file is version 8, which adds
    // `places`; S13-2's version 9 changes those alone. S17-4's version 10
    // adds one practice at the end.
    test('S08-9, S11-4, S12-1, S13-2, S17-4: version 10 is version 5 with the '
        "words, the amount's help, the places and nest box checks added: "
        'nothing else changes', () {
      List<Map<String, Object?>> practicesIn(String path) =>
          ((jsonDecode(File(path).readAsStringSync())
                      as Map<String, Object?>)['practices']!
                  as List<Object?>)
              .cast<Map<String, Object?>>();
      final v5 = practicesIn('test/core/catalog/fixtures/practices_v5.json');
      final v10 = practicesIn('assets/catalog/practices.json');
      expect(
        [for (final p in v10.skip(v5.length)) p['key']],
        ['nest_box_checks'],
      );
      for (final (i, before) in v5.indexed) {
        final after = {...v10[i]}
          ..remove('countWord')
          ..remove('amountHelp')
          ..remove('places');
        expect(after, before, reason: '${before['key']}');
      }
    });

    test('S08-9: the field is optional; a word that is missing, empty, '
        'padded or not an object reads as absent and the file still loads', () {
      CountWord? read(Object? value) =>
          parseCatalog(catalogJson(edit: (p) => p['countWord'] = value))
              .practices
              .single
              .countWord;
      expect(parseCatalog(catalogJson()).practices.single.countWord, isNull);
      expect(
        read({'one': 'box', 'other': 'boxes'}),
        const CountWord(one: 'box', other: 'boxes'),
      );
      for (final bad in <Object?>[
        null,
        'boxes',
        <String, Object?>{'one': 'box'},
        <String, Object?>{'one': '', 'other': 'boxes'},
        <String, Object?>{'one': ' box', 'other': 'boxes'},
        <String, Object?>{'one': 'box', 'other': 2},
      ]) {
        expect(read(bad), isNull, reason: '$bad');
      }
    });
  });

  group("S11-4: the amount's help (amountHelp, O91)", () {
    /// The practices counted in "each" or "head" whose label alone says
    /// what to count, each with why. None today.
    const needNone = <String, String>{};

    test('S11-4: every amount counted in "each" or "head" has help, or is '
        'named as needing none', () {
      expect({
        for (final p in catalog.practices)
          if (p.amountHelp == null &&
              (p.defaultUnit == PracticeUnit.each ||
                  p.defaultUnit == PracticeUnit.head))
            p.key,
      }, needNone.keys.toSet());
    });

    test('S11-4: it is found by the catalog key and in the unit it speaks '
        'of only', () {
      const boxes = 'How many boxes you put up, cleaned or fixed.';
      expect(catalog.amountHelpOf('nest_boxes', PracticeUnit.each), boxes);
      expect(catalog.amountHelpOf('nest_boxes', PracticeUnit.acres), isNull);
      expect(catalog.amountHelpOf('nest_boxes', null), isNull);
      expect(
        catalog.amountHelpOf('brush_management', PracticeUnit.acres),
        isNull,
      );
      expect(catalog.amountHelpOf(null, PracticeUnit.each), isNull);
      expect(catalog.amountHelpOf(null, null), isNull);
      expect(catalog.amountHelpOf('no_such', PracticeUnit.each), isNull);
    });

    test('S11-4: the field is optional; anything but clean text reads as '
        'absent and the file still loads', () {
      String? read(Object? value) =>
          parseCatalog(catalogJson(edit: (p) => p['amountHelp'] = value))
              .practices
              .single
              .amountHelp;
      expect(parseCatalog(catalogJson()).practices.single.amountHelp, isNull);
      expect(read('How many acres burned.'), 'How many acres burned.');
      for (final bad in <Object?>[
        null,
        '',
        ' padded',
        3,
        <String, Object?>{'text': 'x'},
      ]) {
        expect(read(bad), isNull, reason: '$bad');
      }
    });
  });
}
