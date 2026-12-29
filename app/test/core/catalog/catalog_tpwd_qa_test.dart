// QA probes for S02-3 (round 6b): the version 2 catalog against version 1,
// docs/catalog/practices-review.md and what QA read on TPWD's site on
// 2026-11-30 (its own downloads, outside the repository).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';

final catalog = parseCatalog(
  File('assets/catalog/practices.json').readAsStringSync(),
);

final reviewLines = File('../docs/catalog/practices-review.md')
    .readAsLinesSync();

/// The review's practice table: key to its seven cells.
Map<String, List<String>> reviewRows() => {
  for (final line in reviewLines)
    if (line.startsWith('| `') && line.split(' | ').length == 7)
      line.split(' | ')[0].replaceAll(RegExp(r'^\| `|`$'), ''): line.split(
        ' | ',
      ),
};

/// The lines of the review section headed [heading], up to the next `## `.
List<String> section(String heading) {
  final start = reviewLines.indexOf('## $heading');
  expect(start, isNot(-1), reason: heading);
  return [
    for (final line
        in reviewLines.skip(start + 1).takeWhile((l) => !l.startsWith('## ')))
      line,
  ];
}

String frequencyCode(Frequency f) =>
    f.kind == FrequencyKind.times ? 'times:${f.count}' : f.kind.name;

/// Version 1 of practices.json (commit df3983a, `updated` 2026-11-28), as
/// QA read it: key, activity, name, unit, window and frequency.
const version1 = [
  (
    'grazing_management',
    'habitatControl',
    'Grazing management',
    'acres',
    1,
    12,
    'ongoing',
  ),
  (
    'prescribed_burning',
    'habitatControl',
    'Prescribed burning',
    'acres',
    12,
    3,
    'once',
  ),
  (
    'range_reseeding',
    'habitatControl',
    'Range reseeding',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'brush_management',
    'habitatControl',
    'Brush management',
    'acres',
    8,
    2,
    'once',
  ),
  (
    'forest_management',
    'habitatControl',
    'Forest management',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'riparian_wetland_management',
    'habitatControl',
    'Riparian and wetland management',
    'acres',
    1,
    12,
    'ongoing',
  ),
  (
    'species_of_concern_habitat',
    'habitatControl',
    'Protecting habitat for species of concern',
    'acres',
    1,
    12,
    'ongoing',
  ),
  (
    'exotic_invasive_control',
    'habitatControl',
    'Controlling exotic or invasive species',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'wildlife_restoration',
    'habitatControl',
    'Wildlife restoration',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'pond_construction',
    'erosionControl',
    'Pond construction',
    'each',
    1,
    12,
    'once',
  ),
  ('gully_shaping', 'erosionControl', 'Gully shaping', 'acres', 1, 12, 'once'),
  (
    'bank_revegetation',
    'erosionControl',
    'Revegetating stream, pond or wetland banks',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'critical_area_planting',
    'erosionControl',
    'Planting critical areas',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'dike_levee_management',
    'erosionControl',
    'Dike or levee management',
    'each',
    1,
    12,
    'once',
  ),
  (
    'water_diversion',
    'erosionControl',
    'Water diversion',
    'each',
    1,
    12,
    'once',
  ),
  (
    'predator_management',
    'predatorControl',
    'Coyote and other predator management',
    'head',
    1,
    12,
    'ongoing',
  ),
  (
    'predator_control_pre_fawning',
    'predatorControl',
    'Predator control, pre-fawning',
    'head',
    2,
    5,
    'ongoing',
  ),
  (
    'feral_hog_control',
    'predatorControl',
    'Feral hog control',
    'head',
    1,
    12,
    'ongoing',
  ),
  (
    'fire_ant_control',
    'predatorControl',
    'Fire ant control',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'cowbird_control',
    'predatorControl',
    'Cowbird control',
    'head',
    1,
    12,
    'ongoing',
  ),
  (
    'grackle_starling_sparrow_control',
    'predatorControl',
    'Grackle, starling and house sparrow control',
    'head',
    1,
    12,
    'ongoing',
  ),
  (
    'troughs_and_drinkers',
    'supplementalWater',
    'Wildlife troughs and drinkers',
    'each',
    1,
    12,
    'once',
  ),
  (
    'well_windmill_overflow',
    'supplementalWater',
    'Well or windmill overflow',
    'each',
    1,
    12,
    'ongoing',
  ),
  (
    'marsh_wetland_development',
    'supplementalWater',
    'Marsh or wetland development',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'spring_development',
    'supplementalWater',
    'Spring development',
    'each',
    1,
    12,
    'once',
  ),
  (
    'pond_tank_improvements',
    'supplementalWater',
    'Pond and tank improvements',
    'each',
    1,
    12,
    'once',
  ),
  (
    'water_source_checks',
    'supplementalWater',
    'Water source checks',
    'each',
    5,
    9,
    'monthly',
  ),
  (
    'food_plots_warm_season',
    'supplementalFood',
    'Warm-season food plots',
    'acres',
    3,
    5,
    'once',
  ),
  (
    'food_plots_cool_season',
    'supplementalFood',
    'Cool-season food plots',
    'acres',
    9,
    10,
    'once',
  ),
  (
    'feeders_and_minerals',
    'supplementalFood',
    'Feeders and mineral supplements',
    'each',
    1,
    12,
    'weekly',
  ),
  (
    'tame_pasture_old_fields_cropland',
    'supplementalFood',
    'Managing tame pasture, old fields and cropland',
    'acres',
    1,
    12,
    'ongoing',
  ),
  (
    'forage_grazing_burning_reseeding',
    'supplementalFood',
    'Grazing, burning or reseeding for forage',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'nest_boxes',
    'supplementalShelter',
    'Nest box setup and cleaning',
    'each',
    1,
    2,
    'once',
  ),
  (
    'brush_piles_slash',
    'supplementalShelter',
    'Brush piles and slash',
    'each',
    1,
    12,
    'once',
  ),
  (
    'fence_line_management',
    'supplementalShelter',
    'Fence-line management',
    'miles',
    1,
    12,
    'once',
  ),
  (
    'hay_meadow_pasture_cover',
    'supplementalShelter',
    'Managing hay meadows and pasture for cover',
    'acres',
    1,
    12,
    'ongoing',
  ),
  (
    'half_cutting',
    'supplementalShelter',
    'Half-cutting trees or shrubs',
    'acres',
    1,
    12,
    'once',
  ),
  (
    'woody_cover_planting',
    'supplementalShelter',
    'Planting woody cover',
    'acres',
    1,
    12,
    'once',
  ),
  ('snags', 'supplementalShelter', 'Keeping snags', 'each', 1, 12, 'ongoing'),
  ('spotlight_counts', 'census', 'Spotlight counts', 'each', 8, 10, 'times:3'),
  (
    'incidental_observations',
    'census',
    'Incidental observations',
    'each',
    1,
    12,
    'ongoing',
  ),
  ('stand_counts', 'census', 'Stand counts', 'each', 1, 12, 'once'),
  ('aerial_counts', 'census', 'Aerial counts', 'each', 1, 12, 'once'),
  (
    'track_scent_stations',
    'census',
    'Track counts and scent stations',
    'each',
    1,
    12,
    'once',
  ),
  (
    'daylight_herd_composition',
    'census',
    'Daylight herd composition counts',
    'each',
    1,
    12,
    'once',
  ),
  ('harvest_records', 'census', 'Harvest records', 'head', 11, 1, 'ongoing'),
  ('browse_surveys', 'census', 'Browse surveys', 'each', 1, 12, 'once'),
  (
    'nongame_species_surveys',
    'census',
    'Nongame and protected species surveys',
    'each',
    1,
    12,
    'once',
  ),
  ('camera_survey', 'census', 'Game-camera survey', 'each', 8, 9, 'once'),
];

/// The four version 2 changes QA checked against TPWD's text on
/// 2026-11-30: field, version 1, version 2.
const changes = {
  'cowbird_control': ('window', '1–12', '3–5'),
  'browse_surveys': ('window', '1–12', '12–2'),
  'stand_counts': ('frequency', 'once', 'times:5'),
  'daylight_herd_composition': ('frequency', 'once', 'times:3'),
};

/// S02-22 AC4's one version 3 change (the owner's Q34 answer): field,
/// version 1 and 2, version 3.
const version3Changes = {'food_plots_warm_season': ('window', '3–5', '4–5')};

/// Every distinct reference address (without `#…`) QA's own run of
/// tool/catalog/check_links.dart found answering 200 without a redirect on
/// 2026-11-30, with TPWD's own link text or page title for it.
const checkedLinks = {
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/':
      'Agriculture Property Tax Conversion for Wildlife Management',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_habitat_control.pdf':
      'Appendix A: Habitat Control',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_erosion_control.pdf':
      'Appendix A: Erosion Control',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_predator_control.pdf':
      'Appendix A: Predator Control',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_supplemental_water.pdf':
      'Appendix A: Supplemental Water',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_supplemental_food.pdf':
      'Appendix A: Supplemental Food',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_supplemental_shelter.pdf':
      'Appendix A: Supplemental Shelter',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_census.pdf':
      'Appendix A: Census',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/pwood2010/Appendix%20A%20Habitat%20Control.pdf':
      'Appendix A Habitat Control',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/Appendix%20L%20Conducting%20White-tailed%20Deer%20Spotlight%20Surveys%20in%20Central%20Texas.pdf': 'Appendix L Conducting White-tailed Deer Spotlight Surveys in Central Texas',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/Appendix%20N%20Food%20Plots%20for%20White-tailed%20Deer%20in%20Central%20Texas.pdf':
      'Appendix N Food Plots for White-tailed Deer in Central Texas',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/Appendix%20O%20Wildlife%20Watering%20Facilities.pdf':
      'Appendix O Wildlife Watering Facilities',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/Appendix%20P%20Managing%20Red%20Imported%20Fire%20Ants%20in%20Wildlife%20Areas.pdf':
      'Appendix P Managing Red Imported Fire Ants in Wildlife Areas',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/Appendix%20Q%20Trapping%20Brown-headed%20Cowbirds%20to%20Control%20Songbird%20Nest%20Parasitism.pdf': 'Appendix Q Trapping Brown-headed Cowbirds to Control Songbird Nest Parasitism',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/Appendix%20S%20The%20Value%20of%20Dead%20and%20Down%20Wood.pdf':
      'Appendix S The Value of Dead and Down Wood',
  'https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf':
      'Wildlife Management Plan for agricultural tax valuation (PWD-885)',
  'https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0788.pdf':
      'Edwards Plateau and Cross Timbers & Prairies (complete)',
  'https://tpwd.texas.gov/huntwild/wild/nuisance/feral_hogs/': 'Wild Pigs',
};

/// S06-16's one new address, checked with tool/catalog/check_links.dart
/// on 2026-12-10 (200, no redirect), with TPWD's link text on the
/// Trans-Pecos guidelines' page.
const s0616Links = {
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/tp2010/Appendix%20A%20Habitat%20Control.pdf':
      'Appendix A Habitat Control',
};

/// The practices version 5 adds at the end (S06-16 AC1).
const version5Keys = ['fence_modification', 'tame_grass_transition'];

/// The practice version 10 adds at the end (S17-4).
const version10Keys = ['nest_box_checks'];

void main() {
  test('QA S02-3 AC2: against version 1, no key is removed, renamed or moved, no name, activity or unit changes, and only the four reviewed values differ (with the S02-22 version 3 window)', () {
    // S06-16 AC1: version 5 adds two practices after version 1's.
    expect(catalog.practices.map((p) => p.key), [
      for (final row in version1) row.$1,
      ...version5Keys,
      ...version10Keys,
    ]);
    final changed = <String, String>{};
    for (final (key, activity, name, unit, start, end, frequency) in version1) {
      final p = catalog.byKey(key)!;
      expect(p.activity.name, activity, reason: key);
      expect(p.name, name, reason: key);
      expect(p.defaultUnit.name, unit, reason: key);
      final window =
          '${p.defaultWindow.startMonth}–${p.defaultWindow.endMonth}';
      if (window != '$start–$end') {
        changed[key] = 'window $start–$end -> $window';
      }
      final f = frequencyCode(p.defaultFrequency);
      if (f != frequency) changed[key] = 'frequency $frequency -> $f';
    }
    expect(changed, {
      for (final MapEntry(:key, value: (field, from, to)) in {
        ...changes,
        ...version3Changes,
      }.entries)
        key: '$field $from -> $to',
    });
  });

  test('QA S02-3 AC1 AC4: the review\'s rows give the file\'s names, and its "Changes in version 2" table lists exactly the four changes, with version 1 and 2 values that match', () {
    final rows = reviewRows();
    expect(rows.keys.toList(), [for (final p in catalog.practices) p.key]);
    for (final p in catalog.practices) {
      expect(rows[p.key]![1], p.name, reason: p.key);
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    String label(String value, String field) {
      if (field == 'window') {
        final [s, e] = value.split('–').map(int.parse).toList();
        return '${months[s - 1]}–${months[e - 1]}';
      }
      return value == 'once' ? 'Once' : '${value.split(':')[1]} times a year';
    }

    final table = {
      for (final line in section('Changes in version 2'))
        if (line.startsWith('| `'))
          line.split(' | ')[0].replaceAll(RegExp(r'^\| `|`$'), ''): line.split(
            ' | ',
          ),
    };
    expect(table.keys.toSet(), changes.keys.toSet());
    for (final MapEntry(:key, value: (field, from, to)) in changes.entries) {
      final cells = table[key]!;
      expect(cells[1], field, reason: key);
      expect(cells[2], label(from, field), reason: key);
      expect(cells[3], label(to, field), reason: key);
      expect(rows[key]![6], startsWith('Changed: $field '), reason: key);
    }
  });

  test('QA S02-3 AC4: every tpwdRef names a section that one of the practice\'s links opens at, and the review cites the same heading', () {
    final rows = reviewRows();
    for (final p in catalog.practices) {
      final ref = p.tpwdRef!;
      final urls = [for (final r in p.references) r.url];
      final appendix = RegExp(r'Appendix A: ([A-Za-z ]+), p\. (\d+) ')
          .firstMatch(ref);
      final pwd885 = RegExp(r'^PWD-885, p\. (\d+) ').firstMatch(ref);
      final complete = RegExp(
        r'^Edwards Plateau and Cross Timbers & Prairies guidelines, p\. (\d+) ',
      ).firstMatch(ref);
      final Iterable<String> expected;
      if (appendix != null) {
        final activity = appendix[1]!;
        final page = appendix[2]!;
        // S06-16: fence modification cites the Trans-Pecos edition.
        final edition = ref.startsWith('Pineywoods guidelines')
            ? 'pwood2010'
            : ref.startsWith('Trans-Pecos guidelines')
            ? 'tp2010'
            : null;
        expected = edition != null
            ? [
                '$edition/Appendix%20A%20'
                    '${activity.replaceAll(' ', '%20')}.pdf#page=$page',
              ]
            : [
                'epxt2010/app_a_'
                    '${activity.toLowerCase().replaceAll(' ', '_')}.pdf'
                    '#page=$page',
              ];
      } else if (pwd885 != null) {
        expected = ['wildlife_mgmt_plan.pdf#page=${pwd885[1]}'];
      } else if (complete != null) {
        expected = ['pwd_bk_w7000_0788.pdf#page=${complete[1]}'];
      } else {
        fail('${p.key}: tpwdRef "$ref" has no document and page');
      }
      expect(
        urls.any((u) => expected.any(u.endsWith)),
        isTrue,
        reason: '${p.key}: $ref',
      );
      // The heading in the tpwdRef is the one the review row cites.
      final heading = RegExp(r'\("(.+)"\)$').firstMatch(ref)![1]!;
      final source = rows[p.key]![5];
      final cited =
          source.contains(heading) ||
          (source.contains('"... ') &&
              heading.endsWith(source.split('"... ')[1].split('"').first));
      expect(cited, isTrue, reason: '${p.key}: $source');
    }
  });

  test('QA S02-3 AC8 AC9: every link is one of the 18 addresses QA found answering 200 without a redirect (and S06-16\'s one), titled with TPWD\'s own link text (plus the edition for an Appendix A section)', () {
    final checked = {...checkedLinks, ...s0616Links};
    final seen = <String>{};
    for (final p in catalog.practices) {
      for (final r in p.references) {
        final base = r.url.split('#').first;
        seen.add(base);
        final tpwd = checked[base];
        expect(tpwd, isNotNull, reason: '${p.key}: ${r.url}');
        final edition = base.contains('/pwood2010/')
            ? ' (Pineywoods)'
            : base.contains('/tp2010/')
            ? ' (Trans-Pecos)'
            : base.contains('/epxt2010/app_a_')
            ? ' (Edwards Plateau and Cross Timbers & Prairies)'
            : '';
        expect(r.title, '$tpwd$edition', reason: '${p.key}: ${r.url}');
        // A fragment, when there is one, is a PDF page.
        if (r.url.contains('#')) {
          expect(base, endsWith('.pdf'), reason: r.url);
          expect(r.url.split('#').last, matches(RegExp(r'^page=[1-9]\d*$')));
        }
      }
    }
    expect(seen, checked.keys.toSet());
  });

  test('QA S02-3 AC3: the review lists the calendar practices TPWD differs on, and accounts for every one of the 11', () {
    final calendarNames = {
      for (final key in [
        'prescribed_burning',
        'brush_management',
        'predator_control_pre_fawning',
        'feral_hog_control',
        'water_source_checks',
        'food_plots_warm_season',
        'food_plots_cool_season',
        'nest_boxes',
        'spotlight_counts',
        'camera_survey',
        'harvest_records',
      ])
        key: catalog.byKey(key)!.name,
    };
    final differences = section(
      "Differences from the requirements' seasonal calendar",
    );
    final listed = {
      for (final line in differences)
        if (line.startsWith('| ') &&
            !line.startsWith('| Practice') &&
            !line.startsWith('| ---'))
          line.split(' | ').first.substring(2),
    };
    expect(listed, {
      'Prescribed burning',
      'Warm-season food plots',
      'Spotlight counts',
      'Game-camera survey',
    });
    final text = differences.join('\n').toLowerCase();
    for (final MapEntry(:key, value: name) in calendarNames.entries) {
      final word = switch (key) {
        'predator_control_pre_fawning' => 'pre-fawning predator control',
        'nest_boxes' => 'nest boxes',
        _ => name.toLowerCase(),
      };
      expect(text, contains(word), reason: key);
    }
    // A calendar practice keeps its version 1 window, whatever TPWD says,
    // except warm-season food plots, which the owner moved to TPWD's
    // Apr-May (S02-22 AC4, Q34).
    for (final key in calendarNames.keys) {
      final v1 = version1.singleWhere((r) => r.$1 == key);
      final w = catalog.byKey(key)!.defaultWindow;
      expect(
        (w.startMonth, w.endMonth),
        key == 'food_plots_warm_season' ? (4, 5) : (v1.$5, v1.$6),
        reason: key,
      );
    }
    expect(section('Candidates to add'), isNotEmpty);
  });

  test('QA S02-3 AC1 (D02-30): the review\'s citations match TPWD\'s text: the fire ant "during spring-fall" is on EP/XT PDF p. 121, and the High Plains and Rolling Plains guidelines give no "100 observations" option', () {
    final review = reviewLines.join('\n');
    // QA found "during spring-fall" on PDF page 121 of
    // pwd_bk_w7000_0788.pdf (Appendix J), not on page 157.
    expect(review, contains('"during spring-fall" (EP/XT p. 121'));
    expect(review, isNot(contains('EP/XT p. 157')));
    // HPRP's Daylight Deer Herd text stops at "run at least 3 times."; the
    // other six guidelines add "at least 100 observations".
    final rows = reviewRows();
    expect(
      rows['daylight_herd_composition']![6],
      isNot(
        contains(
          'All seven guidelines: transects "run at least 3 '
          'times" (or 100 observations)',
        ),
      ),
    );
    final change = reviewLines.singleWhere(
      (l) => l.startsWith('| `daylight_herd_composition` | frequency'),
    );
    expect(
      change,
      isNot(
        contains(
          'All seven guidelines, Appendix A: '
          'Census: transects "run at least 3 times", or other methods '
          'reaching "at least 100 observations"',
        ),
      ),
    );
  });
}
