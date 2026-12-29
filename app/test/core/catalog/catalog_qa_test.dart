// QA probes for S01-3: the bundled file's shape, the seasonal-calendar labels
// and periods, and how parseCatalog reports malformed practices.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/date_range.dart';

const catalogPath = 'assets/catalog/practices.json';

String bundledText() => File(catalogPath).readAsStringSync();

/// The bundled file as mutable JSON, so a test can break one practice.
Map<String, Object?> bundledJson() =>
    jsonDecode(bundledText()) as Map<String, Object?>;

List<Map<String, Object?>> practicesOf(Map<String, Object?> doc) =>
    (doc['practices']! as List<Object?>).cast<Map<String, Object?>>();

/// A valid one-practice document whose practice [edit] may change.
String onePractice(void Function(Map<String, Object?> p) edit) {
  final p = <String, Object?>{
    'key': 'prescribed_burning',
    'activity': 'habitatControl',
    'name': 'Prescribed burning',
    'defaultUnit': 'acres',
    'defaultWindow': {'startMonth': 12, 'endMonth': 3},
    'defaultFrequency': {'kind': 'once'},
  };
  edit(p);
  return jsonEncode({
    'format': 1,
    'version': 1,
    'updated': '2026-11-28',
    'source': 'QA',
    'practices': [p],
  });
}

/// Throws a [FormatException] whose message contains every one of [parts].
Matcher formatErrorWith(List<String> parts) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf([for (final part in parts) contains(part)]),
  ),
);

/// The message of the [FormatException] that parsing [json] throws.
String errorOf(String json) {
  try {
    parseCatalog(json);
  } on FormatException catch (e) {
    return e.message;
  }
  fail('parseCatalog did not throw');
}

DateRange r(int y, int m1, int d1, int m2, int d2) =>
    DateRange(DateTime.utc(y, m1, d1), DateTime.utc(y, m2, d2));

void main() {
  late Catalog catalog;
  setUpAll(() => catalog = parseCatalog(bundledText()));

  // S02-3 AC4 and AC8: version 2 adds each practice's tpwdRef and
  // references; still no guidance.
  test('QA S01-3 AC1: the file has only the four top-level fields (and S02-22\'s format) and six fields per practice (no guidance)', () {
    final doc = bundledJson();
    // S02-22 AC1 and AC4: `format` comes first, and the data is version 3.
    expect(doc.keys.toSet(), {
      'format',
      'version',
      'updated',
      'source',
      'practices',
    });
    // S03-32 AC3: version 4, which changes only `source`.
    // S06-16 AC1: version 5 adds two practices, on 2026-12-10.
    // S08-9 (2026-12-21): version 6 adds `countWord` to every practice
    // counted `each`, and to no other.
    // S11-4 (2026-12-23): version 7 adds `amountHelp` to every practice
    // counted `each` or `head`, and to the two counted in miles of fence.
    // S12-1 (2026-12-23): version 8 adds `places` to every practice but
    // the five with nothing of their own on the map.
    // S13-2: version 9 adds two map types to `places`, the same day.
    // S17-4: version 10 adds one practice, on 2026-12-29.
    expect(doc['version'], 10);
    expect(doc['updated'], '2026-12-29');
    for (final p in practicesOf(doc)) {
      expect(p.keys.toSet(), {
        'key',
        'activity',
        'name',
        'defaultUnit',
        if (p['defaultUnit'] == 'each') 'countWord',
        if (p['defaultUnit'] case 'each' || 'head' || 'miles') 'amountHelp',
        if (!const {
          'aerial_counts',
          'track_scent_stations',
          'harvest_records',
          'browse_surveys',
          'nongame_species_surveys',
        }.contains(p['key']))
          'places',
        'defaultWindow',
        'defaultFrequency',
        'tpwdRef',
        'references',
      }, reason: '${p['key']}');
    }
  });

  test('QA S01-3 AC4: calendar windows show the labels from the requirements calendar', () {
    const labels = {
      'prescribed_burning': 'Dec–Mar',
      'brush_management': 'Aug–Feb',
      'predator_control_pre_fawning': 'Feb–May',
      'feral_hog_control': 'Year-round',
      'water_source_checks': 'May–Sep',
      'food_plots_warm_season': 'Apr–May', // S02-22 AC4 (Q34)
      'food_plots_cool_season': 'Sep–Oct',
      'nest_boxes': 'Jan–Feb',
      'spotlight_counts': 'Aug–Oct',
      'camera_survey': 'Aug–Sep',
      'harvest_records': 'Nov–Jan',
    };
    labels.forEach((key, label) {
      expect(catalog.byKey(key)!.defaultWindow.label, label, reason: key);
    });
  });

  test(
    'QA S01-3 AC4: the three wrapping calendar windows split at the year end',
    () {
      final wrapping = [
        for (final p in catalog.practices)
          if (p.defaultWindow.wraps) p.key,
      ];
      // S02-3: browse surveys get TPWD's winter window (Dec-Feb), the one
      // wrapping window outside the calendar.
      expect(wrapping, [
        'prescribed_burning',
        'brush_management',
        'harvest_records',
        'browse_surveys',
      ]);
      expect(
        catalog.byKey('prescribed_burning')!.defaultWindow.periodsInYear(2028),
        [r(2028, 1, 1, 3, 31), r(2028, 12, 1, 12, 31)],
      );
      expect(
        catalog.byKey('brush_management')!.defaultWindow.periodsInYear(2027),
        [r(2027, 1, 1, 2, 28), r(2027, 8, 1, 12, 31)],
      );
      expect(
        catalog.byKey('harvest_records')!.defaultWindow.periodsInYear(2027),
        [r(2027, 1, 1, 1, 31), r(2027, 11, 1, 12, 31)],
      );
    },
  );

  group('QA S01-3 AC7: errors name the offending practice', () {
    test('QA S01-3 AC7: a month of 13 deep in the bundled file names that key and index', () {
      final doc = bundledJson();
      final practices = practicesOf(doc);
      expect(practices[45]['key'], 'harvest_records');
      practices[45]['defaultWindow'] = {'startMonth': 13, 'endMonth': 1};
      expect(
        () => parseCatalog(jsonEncode(doc)),
        formatErrorWith(['harvest_records', 'index 45', 'defaultWindow']),
      );
    });

    test('QA S01-3 AC7: unknown activity and unit mid-file name that key, not the first', () {
      var doc = bundledJson();
      practicesOf(doc)[20]['activity'] = 'predators';
      expect(
        () => parseCatalog(jsonEncode(doc)),
        formatErrorWith(['grackle_starling_sparrow_control', 'activity']),
      );
      expect(errorOf(jsonEncode(doc)), isNot(contains('grazing_management')));
      doc = bundledJson();
      practicesOf(doc)[34]['defaultUnit'] = 'pounds';
      expect(
        () => parseCatalog(jsonEncode(doc)),
        formatErrorWith(['fence_line_management', 'defaultUnit']),
      );
    });

    test(
      'QA S01-3 AC7: a missing or non-string key mid-file names the index',
      () {
        var doc = bundledJson();
        practicesOf(doc)[10].remove('key');
        expect(
          () => parseCatalog(jsonEncode(doc)),
          formatErrorWith(['index 10']),
        );
        doc = bundledJson();
        practicesOf(doc)[10]['key'] = 42;
        expect(
          () => parseCatalog(jsonEncode(doc)),
          formatErrorWith(['index 10']),
        );
        doc = bundledJson();
        practicesOf(doc)[10]['key'] = '';
        expect(
          () => parseCatalog(jsonEncode(doc)),
          formatErrorWith(['index 10']),
        );
      },
    );

    test('QA S01-3 AC7: a copy of the first practice appended at the end is a duplicate', () {
      final doc = bundledJson();
      final practices = doc['practices']! as List<Object?>;
      practices.add({...practicesOf(doc).first, 'name': 'Copy'});
      expect(
        () => parseCatalog(jsonEncode(doc)),
        // S17-4: 52 practices from version 10, so the copy is index 52.
        formatErrorWith(['grazing_management', 'index 52', 'duplicate']),
      );
    });

    test('QA S01-3 AC7: each required field, when missing, names the key and field', () {
      for (final field in [
        'activity',
        'name',
        'defaultUnit',
        'defaultWindow',
        'defaultFrequency',
      ]) {
        expect(
          () => parseCatalog(onePractice((p) => p.remove(field))),
          formatErrorWith(['prescribed_burning', field]),
          reason: field,
        );
      }
    });

    test('QA S01-3 AC7: wrong types and bad values throw FormatException, never TypeError', () {
      final edits = <String, void Function(Map<String, Object?>)>{
        'activity is a number': (p) => p['activity'] = 3,
        'activity is the label': (p) => p['activity'] = 'Habitat control',
        'unit is null': (p) => p['defaultUnit'] = null,
        'unit is singular': (p) => p['defaultUnit'] = 'acre',
        'window is a list': (p) => p['defaultWindow'] = [12, 3],
        'window month 0': (p) =>
            p['defaultWindow'] = {'startMonth': 0, 'endMonth': 3},
        'window month -1': (p) =>
            p['defaultWindow'] = {'startMonth': 12, 'endMonth': -1},
        'window month is a double': (p) =>
            p['defaultWindow'] = {'startMonth': 12.5, 'endMonth': 3},
        'window month is a string': (p) =>
            p['defaultWindow'] = {'startMonth': 'Dec', 'endMonth': 'Mar'},
        'frequency is a string': (p) => p['defaultFrequency'] = 'once',
        'frequency times without count': (p) =>
            p['defaultFrequency'] = {'kind': 'times'},
        'frequency times 1': (p) =>
            p['defaultFrequency'] = {'kind': 'times', 'count': 1},
        'frequency count on once': (p) =>
            p['defaultFrequency'] = {'kind': 'once', 'count': 2},
        'name is a number': (p) => p['name'] = 7,
        'name is only spaces': (p) => p['name'] = '   ',
        'name has a leading space': (p) => p['name'] = ' Prescribed burning',
        'name has a trailing space': (p) => p['name'] = 'Prescribed burning ',
        'guidance is a number': (p) => p['guidance'] = 5,
        'guidance is empty': (p) => p['guidance'] = '',
      };
      edits.forEach((label, edit) {
        expect(
          () => parseCatalog(onePractice(edit)),
          formatErrorWith(['prescribed_burning']),
          reason: label,
        );
      });
    });

    test(
      'QA S01-3 AC3: keys outside ^[a-z][a-z0-9_]*\$ are rejected by name',
      () {
        for (final bad in [
          'Prescribed_burning',
          '1st_burn',
          '_burn',
          'prescribed-burning',
          'prescribed burning',
          'burné',
        ]) {
          expect(
            () => parseCatalog(onePractice((p) => p['key'] = bad)),
            formatErrorWith([bad]),
            reason: bad,
          );
        }
        for (final ok in ['a', 'a1', 'burn_2_x']) {
          expect(
            parseCatalog(onePractice((p) => p['key'] = ok))
                .practices
                .single
                .key,
            ok,
          );
        }
      },
    );
  });

  test('QA S01-3: a very long or non-ASCII name is kept as written', () {
    final long = 'Brush management ${'and more ' * 100}'.trim();
    expect(
      parseCatalog(onePractice((p) => p['name'] = long)).practices.single.name,
      long,
    );
    const accented = 'Señal – brush piles';
    expect(
      parseCatalog(onePractice((p) => p['name'] = accented))
          .practices
          .single
          .name,
      accented,
    );
  });

  test('QA S01-3: optional guidance, when present, is kept', () {
    final parsed = parseCatalog(
      onePractice((p) => p['guidance'] = 'Burn when wind is under 15 mph.'),
    );
    expect(parsed.practices.single.guidance, 'Burn when wind is under 15 mph.');
  });

  test('QA S01-3: top-level metadata errors are FormatExceptions', () {
    String doc(Map<String, Object?> overrides) => jsonEncode({
      'format': 1,
      'version': 1,
      'updated': '2026-11-28',
      'source': 'QA',
      'practices': <Object?>[],
      ...overrides,
    });
    for (final bad in <Map<String, Object?>>[
      {'version': 0},
      {'version': -1},
      {'version': '1'},
      {'version': 1.5},
      {'version': null},
      {'updated': 20261128},
      {'updated': '28/11/2026'},
      {'source': '   '},
      {'source': null},
      {'practices': null},
      {'practices': <String, Object?>{}},
    ]) {
      expect(
        () => parseCatalog(doc(bad)),
        throwsFormatException,
        reason: '$bad',
      );
    }
    expect(
      () => parseCatalog(jsonEncode({'format': 1, 'version': 1})),
      throwsFormatException,
    );
    expect(() => parseCatalog(''), throwsFormatException);
    expect(() => parseCatalog('null'), throwsFormatException);
    expect(
      () => parseCatalog(
        jsonEncode({
          'format': 1,
          'version': 1,
          'updated': '2026-11-28',
          'source': 'QA',
          'practices': [null],
        }),
      ),
      formatErrorWith(['index 0']),
    );
  });

  test('QA S01-3 AC8: forActivity partitions the catalog in file order for every activity', () {
    final rebuilt = <String>[];
    for (final activity in Activity.values) {
      final list = catalog.forActivity(activity);
      expect(list, isNotEmpty, reason: activity.name);
      expect(
        list.every((p) => p.activity == activity),
        isTrue,
        reason: activity.name,
      );
      final indexes = [for (final p in list) catalog.practices.indexOf(p)];
      expect(indexes, [...indexes]..sort(), reason: activity.name);
      rebuilt.addAll(list.map((p) => p.key));
    }
    expect(rebuilt.toSet(), catalog.practices.map((p) => p.key).toSet());
    // S17-4: 52 practices from version 10.
    expect(rebuilt, hasLength(52));
  });

  test('QA S01-3: the parsed catalog cannot be changed by callers', () {
    expect(() => catalog.practices.removeLast(), throwsUnsupportedError);
    catalog.forActivity(Activity.census).clear();
    expect(catalog.forActivity(Activity.census), hasLength(11));
    expect(catalog.byKey('no_such_practice'), isNull);
  });
}
