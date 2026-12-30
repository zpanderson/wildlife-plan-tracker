// S02-3: the bundled catalog after the check against TPWD (version 2), its
// TPWD references, and its agreement with docs/catalog/practices-review.md.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

final catalog = parseCatalog(
  File('assets/catalog/practices.json').readAsStringSync(),
);

/// The review's practice table: key to (unit, window label, frequency
/// label, finding).
Map<String, (String, String, String, String)> reviewRows() {
  final rows = <String, (String, String, String, String)>{};
  for (final line in File(
    '../docs/catalog/practices-review.md',
  ).readAsLinesSync()) {
    final cells = line.split(' | ');
    if (cells.length != 7 || !line.startsWith('| `')) continue;
    final key = cells[0].replaceAll(RegExp(r'^\| `|`$'), '');
    rows[key] = (cells[2], cells[3], cells[4], cells[6]);
  }
  return rows;
}

String windowLabel(TimingWindow window) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[window.startMonth - 1]}–${months[window.endMonth - 1]}';
}

void main() {
  // S02-22 AC4 made it version 3 on the same day. S03-32 AC3 made it
  // version 4 on 2026-12-02, and moved the yearly re-check from `source`
  // to the review. S06-16 made it version 5 on 2026-12-10, with the same
  // source, and S08-9 version 6 on 2026-12-21, still the same source.
  // S11-4 made it version 7 on 2026-12-23, with the same source, and
  // S12-1 version 8 and S13-2 version 9 the same day. S17-4 made it
  // version 10 on 2026-12-29, with the same source.
  test('S02-3 AC4: version 2, dated the day of the check, with a source naming TPWD\'s documents, their retrieval date and a yearly re-check', () {
    expect(catalog.version, 10);
    expect(catalog.updated, '2026-12-29');
    expect(catalog.source, contains('https://tpwd.texas.gov/'));
    expect(catalog.source, contains('PWD-885'));
    expect(catalog.source, contains('retrieved 2026-11-30'));
    expect(
      File('../docs/catalog/practices-review.md').readAsStringSync(),
      contains('Check again against TPWD yearly'),
    );
  });

  test('S02-3 AC4: every practice has a tpwdRef', () {
    for (final practice in catalog.practices) {
      final ref = practice.tpwdRef;
      expect(ref, isNotNull, reason: practice.key);
      expect(ref!.trim(), ref, reason: practice.key);
      expect(ref, isNotEmpty, reason: practice.key);
    }
  });

  test('S02-3 AC4: the changed values are the review\'s four changes', () {
    expect(catalog.byKey('cowbird_control')!.defaultWindow, TimingWindow(3, 5));
    expect(catalog.byKey('browse_surveys')!.defaultWindow, TimingWindow(12, 2));
    expect(catalog.byKey('stand_counts')!.defaultFrequency, Frequency.times(5));
    expect(
      catalog.byKey('daylight_herd_composition')!.defaultFrequency,
      Frequency.times(3),
    );
  });

  test('S02-3 AC1 AC4: the review has one row per practice, and its unit, window and frequency match the file', () {
    final rows = reviewRows();
    expect(rows.keys.toSet(), {for (final p in catalog.practices) p.key});
    for (final practice in catalog.practices) {
      final (unit, window, frequency, finding) = rows[practice.key]!;
      expect(unit, practice.defaultUnit.name, reason: practice.key);
      expect(
        window,
        practice.defaultWindow == TimingWindow.yearRound
            ? 'Jan–Dec'
            : windowLabel(practice.defaultWindow),
        reason: practice.key,
      );
      expect(frequency, practice.defaultFrequency.label, reason: practice.key);
      expect(
        finding,
        matches(RegExp(r'^(Matches|Changed: .+|No TPWD default: .+)')),
        reason: practice.key,
      );
    }
    final changed = [
      for (final MapEntry(:key, :value) in rows.entries)
        if (value.$4.startsWith('Changed')) key,
    ];
    expect(changed.toSet(), {
      'cowbird_control',
      'browse_surveys',
      'stand_counts',
      'daylight_herd_composition',
      // S02-22 AC6: the owner's Q34 decision, in version 3.
      'food_plots_warm_season',
    });
  });

  test(
    'S02-3 AC3: the 11 calendar practices keep the requirements\' windows',
    () {
      const calendar = {
        'prescribed_burning': (12, 3),
        'brush_management': (8, 2),
        'predator_control_pre_fawning': (2, 5),
        'feral_hog_control': (1, 12),
        'water_source_checks': (5, 9),
        'food_plots_warm_season': (4, 5), // S02-22 AC4 (Q34)
        'food_plots_cool_season': (9, 10),
        'nest_boxes': (1, 2),
        'spotlight_counts': (8, 10),
        'camera_survey': (8, 9),
        'harvest_records': (11, 1),
      };
      for (final MapEntry(:key, value: (start, end)) in calendar.entries) {
        expect(
          catalog.byKey(key)!.defaultWindow,
          TimingWindow(start, end),
          reason: key,
        );
      }
    },
  );

  test('S02-3 AC8: every practice has one to three TPWD links with titles of at most 100 characters and no repeated URL', () {
    for (final practice in catalog.practices) {
      final references = practice.references;
      expect(references.length, inInclusiveRange(1, 3), reason: practice.key);
      final urls = <String>{};
      for (final reference in references) {
        expect(reference.title.trim(), reference.title, reason: practice.key);
        expect(reference.title, isNotEmpty, reason: practice.key);
        expect(
          reference.title.runes.length,
          lessThanOrEqualTo(maxReferenceTitleLength),
          reason: practice.key,
        );
        expect(reference.url, startsWith(tpwdOrigin), reason: practice.key);
        expect(reference.url, isNot(contains(' ')), reason: practice.key);
        expect(urls.add(reference.url), isTrue, reason: practice.key);
      }
    }
  });

  test('S02-3 AC8: a practice\'s first link is TPWD material about that practice, not only the guidelines index', () {
    for (final practice in catalog.practices) {
      expect(
        practice.references.first.url,
        isNot(
          'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
        ),
        reason: practice.key,
      );
    }
    expect(
      catalog.byKey('feral_hog_control')!.references.map((r) => r.title),
      contains('Wild Pigs'),
    );
    expect(
      catalog.byKey('spotlight_counts')!.references.map((r) => r.url),
      contains(contains('Spotlight%20Surveys')),
    );
  });
}
