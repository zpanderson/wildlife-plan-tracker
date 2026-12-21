// S06-16 AC1 to AC3: practices.json version 5 adds the two practices the
// annual report form (PWD-888) has lines for and the catalog lacked: fence
// modification (habitat control) and transition management of tame grass
// monocultures (supplemental food), each with a new permanent key (D6), and
// the form's file names them in its two items' catalogKeys. Every version 4
// key and entry is unchanged, and `format` is unchanged (D13).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/report_fixtures.dart';

// S08-9 (2026-12-21): the bundled file is version 6 (catalog_test's S08-9
// group); version 5 is kept as a fixture, byte for byte the file it was.
final v5Text = File('test/core/catalog/fixtures/practices_v5.json')
    .readAsStringSync();
final v5 = jsonDecode(v5Text) as Map<String, Object?>;
final v4 = jsonDecode(
  File('test/core/catalog/fixtures/practices_v4.json').readAsStringSync(),
) as Map<String, Object?>;

List<Map<String, Object?>> practicesOf(Map<String, Object?> doc) =>
    (doc['practices']! as List<Object?>).cast<Map<String, Object?>>();

/// The two practices version 5 adds, by key: the form's item each fills.
const added = {
  'fence_modification': 'habitat.fence_modification',
  'tame_grass_transition': 'food.transition_management',
};

void main() {
  group('S06-16 AC1: version 5', () {
    test('S06-16 AC1: version 5, updated 2026-12-10, format 1, the same '
        'top-level fields and source as version 4', () {
      expect(v4['version'], 4);
      expect(v5['version'], 5);
      expect(v5['updated'], '2026-12-10');
      expect(v5['format'], 1);
      expect(v5['format'], v4['format']);
      expect(v5.keys.toList(), v4.keys.toList());
      expect(v5['source'], v4['source']);
      final catalog = parseCatalog(v5Text);
      expect(catalog.version, 5);
      expect(catalog.format, 1);
    });

    test('S06-16 AC1: against version 4, every key and entry is unchanged, '
        'field by field and in order, and exactly two are added at the end, '
        'with keys version 4 never had', () {
      final before = practicesOf(v4);
      final after = practicesOf(v5);
      expect(before, hasLength(49));
      expect(after, hasLength(51));
      for (final (i, practice) in before.indexed) {
        expect(
          jsonEncode(after[i]),
          jsonEncode(practice),
          reason: '${practice['key']}',
        );
      }
      final newKeys = [for (final p in after.skip(49)) p['key']];
      expect(newKeys, added.keys.toList());
      final oldKeys = {for (final p in before) p['key']};
      for (final key in newKeys) {
        expect(oldKeys, isNot(contains(key)));
        expect(key, matches(RegExp(r'^[a-z][a-z0-9_]*$')));
      }
    });

    test('S06-16 AC1: fence modification is habitat control, in miles, '
        'year-round, once a year, citing the Trans-Pecos Appendix A', () {
      final p = parseCatalog(v5Text).byKey('fence_modification')!;
      expect(p.activity, Activity.habitatControl);
      expect(p.name, 'Fence modification');
      expect(p.defaultUnit, PracticeUnit.miles);
      expect(p.defaultWindow, TimingWindow.yearRound);
      expect(p.defaultFrequency, Frequency.once);
      expect(
        p.tpwdRef,
        'Trans-Pecos guidelines, Appendix A: Habitat Control, p. 4 '
        '("Fence Modification")',
      );
      expect(p.references.map((r) => r.url), [
        'https://tpwd.texas.gov/landwater/land/private/agricultural_land/'
            'tp2010/Appendix%20A%20Habitat%20Control.pdf#page=4',
        'https://tpwd.texas.gov/publications/pwdforms/media/'
            'pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf'
            '#page=3',
        'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
      ]);
    });

    test('S06-16 AC1: tame grass transition is supplemental food, in acres, '
        'year-round, once a year, citing the EP/XT Appendix A', () {
      final p = parseCatalog(v5Text).byKey('tame_grass_transition')!;
      expect(p.activity, Activity.supplementalFood);
      expect(p.name, 'Transition management of tame grass monocultures');
      expect(p.defaultUnit, PracticeUnit.acres);
      expect(p.defaultWindow, TimingWindow.yearRound);
      expect(p.defaultFrequency, Frequency.once);
      expect(
        p.tpwdRef,
        'Edwards Plateau and Cross Timbers & Prairies guidelines, Appendix '
        'A: Supplemental Food, p. 3 ("Transition Management of Tame Grass '
        'Monocultures")',
      );
      expect(p.references.map((r) => r.url), [
        'https://tpwd.texas.gov/landwater/land/private/agricultural_land/'
            'epxt2010/app_a_supplemental_food.pdf#page=3',
        'https://tpwd.texas.gov/publications/pwdforms/media/'
            'pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf'
            '#page=7',
        'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
      ]);
    });
  });

  group("S06-16 AC2: the catalog's checks", () {
    test('S06-16 AC2: the parser, with the data files\' checks, reads '
        'version 5 without an error, and each new practice\'s references '
        "are TPWD's, titled within the limit, none repeated", () {
      final catalog = parseCatalog(v5Text);
      for (final key in added.keys) {
        final p = catalog.byKey(key)!;
        expect(p.references, hasLength(3), reason: key);
        expect(p.references.map((r) => r.url).toSet(), hasLength(3));
        for (final r in p.references) {
          expect(r.url, startsWith(tpwdOrigin), reason: key);
          expect(
            r.title.runes.length,
            lessThanOrEqualTo(maxReferenceTitleLength),
          );
        }
      }
    });
  });

  group("S06-16 AC3: the form's file names them", () {
    test('S06-16 AC3: habitat.fence_modification and '
        'food.transition_management name the new keys, each in that one '
        'item only; the form still lists forest_management and '
        'pond_tank_improvements as not on it', () {
      for (final MapEntry(key: catalogKey, value: itemKey) in added.entries) {
        final item = pwd888.allItems.singleWhere((i) => i.key == itemKey);
        expect(item.catalogKeys, [catalogKey]);
        expect(
          [
            for (final i in pwd888.allItems)
              if (i.catalogKeys.contains(catalogKey)) i.key,
          ],
          [itemKey],
        );
      }
      expect(pwd888.catalogNotOnForm, [
        'forest_management',
        'pond_tank_improvements',
      ]);
    });

    for (final MapEntry(key: catalogKey, value: itemKey) in added.entries) {
      test('S06-16 AC3: a plan practice with $catalogKey and work logged '
          'fills $itemKey: its box checked, its Additional Information the '
          'work summary, no candidate and no line of its own', () {
        final catalog = parseCatalog(v5Text);
        final entry = catalog.byKey(catalogKey)!;
        final practice = planPractice(
          'p',
          entry.activity,
          catalogKey: catalogKey,
          description: entry.name,
          unit: entry.defaultUnit,
        );
        final report = reportOf(
          practices: [practice],
          entries: [
            workEntry(
              'e',
              DateTime.utc(2026, 4, 4),
              practice: practice,
              amount: 3,
            ),
          ],
        );
        final form = report.filledForm;
        final filled = form.items.singleWhere((i) => i.item.key == itemKey);
        expect(filled.practices, [practice]);
        expect(filled.hasWork, isTrue);
        expect(filled.box!.isChecked, isTrue);
        expect(form['pwd888.$itemKey.checked']!.value, isNotEmpty);
        expect(
          form['pwd888.$itemKey.additional']!.value,
          '1 entry, 3 ${entry.defaultUnit.label}, Apr 4, 2026. See Work by '
          'activity.',
        );
        expect([
          for (final i in form.items)
            if (i.candidates.isNotEmpty) i.item.key,
        ], isEmpty);
        expect(form.ownLines, isEmpty);
      });
    }
  });

  // QA Sprint 6 round 7 (2026-12-11): the catalog's checks applied to the
  // two new entries (each break refused), the new keys against every key
  // the app has known, and a plan that has fence modification in its own
  // words beside the catalog's (the handoff's reading 6).
  group('QA S06-16 (round 7)', () {
    /// Version 5 with [change] made to its practice [key].
    String broken(String key, void Function(Map<String, Object?>) change) {
      final doc = jsonDecode(v5Text) as Map<String, Object?>;
      change(practicesOf(doc).singleWhere((p) => p['key'] == key));
      return jsonEncode(doc);
    }

    List<Map<String, Object?>> refs(Map<String, Object?> p) =>
        (p['references']! as List<Object?>).cast<Map<String, Object?>>();

    for (final key in added.keys) {
      test('QA S06-16 AC2 (round 7): $key, broken, is refused by the '
          "parser's checks: an address not TPWD's, a title over 100 "
          'characters, an address repeated, no links, a duplicate key', () {
        expect(() => parseCatalog(v5Text), returnsNormally);
        expect(
          () => parseCatalog(
            broken(key, (p) => refs(p).first['url'] = 'https://example.com/'),
          ),
          throwsFormatException,
        );
        expect(
          () => parseCatalog(
            broken(key, (p) => refs(p).first['title'] = 'x' * 101),
          ),
          throwsFormatException,
        );
        expect(
          () => parseCatalog(
            broken(key, (p) => refs(p).first['title'] = 'x' * 100),
          ),
          returnsNormally,
        );
        expect(
          () => parseCatalog(
            broken(key, (p) => refs(p).last['url'] = refs(p).first['url']),
          ),
          throwsFormatException,
        );
        expect(
          () => parseCatalog(broken(key, (p) => p['references'] = <Object?>[])),
          throwsFormatException,
        );
        final doc = jsonDecode(v5Text) as Map<String, Object?>;
        final list = doc['practices']! as List<Object?>;
        list.add({
          ...practicesOf(doc).singleWhere((p) => p['key'] == key),
          'name': 'Copy',
        });
        expect(() => parseCatalog(jsonEncode(doc)), throwsFormatException);
      });
    }

    test('QA S06-16 AC1 (round 7): the new keys are in no earlier version '
        '(3 or 4), name no form item, and their names differ from every '
        "other practice's, the nearest (fence-line management, tame "
        'pasture) included', () {
      final v3 = jsonDecode(
        File('test/core/catalog/fixtures/practices_v3.json').readAsStringSync(),
      ) as Map<String, Object?>;
      for (final doc in [v3, v4]) {
        final keys = {for (final p in practicesOf(doc)) p['key']};
        for (final key in added.keys) {
          expect(keys, isNot(contains(key)));
        }
      }
      final itemKeys = {for (final i in pwd888.allItems) i.key};
      for (final key in added.keys) {
        expect(itemKeys, isNot(contains(key)));
      }
      final catalog = parseCatalog(v5Text);
      final names = [
        for (final p in catalog.practices) p.name.toLowerCase().trim(),
      ];
      expect(names.toSet(), hasLength(names.length));
      expect(
        catalog.byKey('fence_line_management')!.name,
        isNot(catalog.byKey('fence_modification')!.name),
      );
      // Every catalog key is on one form item or listed as not on it.
      final onForm = {for (final i in pwd888.allItems) ...i.catalogKeys};
      for (final p in catalog.practices) {
        expect(
          onForm.contains(p.key) || pwd888.catalogNotOnForm.contains(p.key),
          isTrue,
          reason: p.key,
        );
      }
    });

    test('QA S06-16 AC3 (round 7): a plan with fence modification in its '
        "own words and the catalog's: the catalog's fills the item, the "
        'own words stay a line of their own (nothing migrates); with no '
        'work, the item lists the practice and its box is clear', () {
      final catalog = parseCatalog(v5Text);
      final entry = catalog.byKey('fence_modification')!;
      final fromCatalog = planPractice(
        'c',
        entry.activity,
        catalogKey: 'fence_modification',
        description: entry.name,
        unit: entry.defaultUnit,
      );
      final ownWords = planPractice(
        'o',
        Activity.habitatControl,
        description: 'Fence modification',
        unit: PracticeUnit.miles,
        order: 1,
      );
      final idle = reportOf(practices: [fromCatalog, ownWords]).filledForm;
      final item = idle.items.singleWhere(
        (i) => i.item.key == 'habitat.fence_modification',
      );
      expect(item.practices, [fromCatalog]);
      expect(item.hasWork, isFalse);
      expect(item.box!.isChecked, isFalse);
      expect(idle.ownLines.map((l) => l.practice), [ownWords]);
      expect(idle.ownLines.single.reason, OwnLineReason.ownWords);
    });
  });
}
