// S03-32 AC3: practices.json version 4 changes only `source`, to the TPWD
// documents with their addresses and retrieval date (a data revision, D13).
// S06-16 made the bundled file version 5; version 4 is kept as a fixture,
// as version 3 was, and these tests read it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/about_texts.dart';

/// The notes' `source`, as one line.
const v4Source =
    'Texas Parks and Wildlife Department: Comprehensive Wildlife Management '
    'Planning Guidelines for each ecoregion '
    '(https://tpwd.texas.gov/landwater/land/private/agricultural_land/), '
    'Appendix A of the Edwards Plateau and Cross Timbers & Prairies edition '
    '(https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/) '
    'and form PWD-885 '
    '(https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf), '
    'retrieved 2026-11-30.';

final v4Text = File('test/core/catalog/fixtures/practices_v4.json')
    .readAsStringSync();
final v4 = jsonDecode(v4Text) as Map<String, Object?>;
final v3Text = File('test/core/catalog/fixtures/practices_v3.json')
    .readAsStringSync();
final v3 = jsonDecode(v3Text) as Map<String, Object?>;

void main() {
  test('S03-32 AC3: version 4, updated on the day of the change, with '
      "exactly the notes' source", () {
    expect(v4['version'], 4);
    expect(v4['updated'], '2026-12-02');
    expect(v4['source'], v4Source);
    final catalog = parseCatalog(v4Text);
    expect(catalog.version, 4);
    expect(catalog.source, v4Source);
  });

  test('S03-32 AC3: the source has nothing meant for the team', () {
    final source = v4['source']! as String;
    for (final team in [
      'docs/',
      '.md',
      'Check again',
      'yearly',
      'decision',
      'tpwdRef',
      'review',
      'Starter catalog',
    ]) {
      expect(source, isNot(contains(team)), reason: team);
    }
    // One line, single spaces.
    expect(source, isNot(contains('\n')));
    expect(source, isNot(contains('  ')));
  });

  test('S03-32 AC3: against version 3, field by field, only version, '
      'updated and source differ; format stays 1 and no top-level field is '
      'added or removed', () {
    expect(v3['version'], 3);
    expect(v4.keys.toList(), v3.keys.toList());
    expect(v4['format'], 1);
    expect(v3['format'], 1);
    final differing = [
      for (final key in v3.keys)
        if (jsonEncode(v4[key]) != jsonEncode(v3[key])) key,
    ];
    expect(differing, ['version', 'updated', 'source']);
    // Every practice, field by field, is the same.
    expect(jsonEncode(v4['practices']), jsonEncode(v3['practices']));
  });

  test('S03-32 AC3: sourceRetrievedOn gives 2026-11-30, and sourceLinks the '
      "same 3 addresses as version 3's, in order, with no trailing ')' or "
      "'.'", () {
    final source = v4['source']! as String;
    expect(
      sourceRetrievedOn(source, v4['updated']! as String),
      DateTime.utc(2026, 11, 30),
    );
    final links = sourceLinks(source);
    expect(links, sourceLinks(v3['source']! as String));
    expect(links, [
      Uri.parse(
        'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
      ),
      Uri.parse(
        'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/',
      ),
      Uri.parse(
        'https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf',
      ),
    ]);
    for (final link in links) {
      expect('$link', isNot(endsWith(')')));
      expect('$link', isNot(endsWith('.')));
    }
  });

  test('S03-32 AC3: the sentences version 4 drops are kept in the '
      'review', () {
    final review = File('../docs/catalog/practices-review.md')
        .readAsStringSync();
    expect(review, contains('## Notes kept out of practices.json'));
    for (final sentence in [
      'Check again against TPWD yearly',
      "Each practice's `tpwdRef` and `references` give its section.",
      'Most plantings should be made after April 15th',
      "by the owner's decision of\n  2026-11-30",
      'starter catalog following TPWD\'s seven activities',
    ]) {
      expect(review, contains(sentence), reason: sentence);
    }
  });
}
