import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/about_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

import '../../support/test_app.dart' show diskCatalog;

void main() {
  test('S03-20 AC2: the "Important" paragraphs, with the imagery limit formatted from the constant', () {
    expect(importantParagraphs(maxImageryBytes: 500 * 1000 * 1000), [
      "Wildlife Plan Tracker isn't affiliated with or endorsed by the Texas "
          'Parks and Wildlife Department (TPWD).',
      "Using it doesn't guarantee that your appraisal district will approve "
          'your wildlife management plan, annual report or wildlife '
          'valuation.',
      'You are responsible for what you submit to your appraisal district. '
          "Check it against your plan, TPWD's guidelines and your "
          "district's requirements.",
      "The app doesn't give tax or legal advice.",
      'Showing or saving map imagery tells the imagery provider, the USGS '
          'National Map, roughly which area the map shows. Nothing else is '
          'sent.',
      // "view or save" since S04-29 AC3 (2026-12-04).
      'Map imagery you view or save is kept on this phone, up to 500 MB, '
          'until you clear it in Property details.',
      // S04-3 AC7: the address lookup's paragraph.
      'When you type an address with signal, it is sent to Google through '
          "this phone's address lookup, to suggest matching addresses. "
          'Nothing else is sent.',
      // S14-8 (O96, D98): what reading a scan sends comes last.
      'Reading a scan of your plan happens on your phone. It uses '
          "Google's text recognition, which sends Google usage statistics "
          'but never your plan.',
    ]);
    expect(
      importantParagraphs(maxImageryBytes: 1250 * 1000 * 1000)[5],
      contains('up to 1,250 MB,'),
    );
  });

  test('S06-12 AC3: RPT-11\'s three sentences, which the report\'s cover '
      'prints, are "Important"\'s first three, from one list', () {
    expect(disclaimerParagraphs(), hasLength(3));
    for (final bytes in [1, 500 * 1000 * 1000]) {
      expect(
        importantParagraphs(maxImageryBytes: bytes).take(3),
        disclaimerParagraphs(),
      );
    }
  });

  test('S03-20 AC2: storage limits read in whole megabytes', () {
    expect(formatStorageLimit(500 * 1000 * 1000), '500 MB');
    expect(formatStorageLimit(2500000), '2.5 MB');
  });

  test('S03-20 AC3: "Retrieved Nov 30, 2026"', () {
    expect(
      retrievedLabel(DateTime.utc(2026, 11, 30)),
      'Retrieved Nov 30, 2026',
    );
  });

  test('S03-20 AC3: the bundled catalog\'s source gives its three TPWD links and its retrieval date', () {
    final catalog = diskCatalog();
    expect(sourceLinks(catalog.source), [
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
    expect(
      sourceRetrievedOn(catalog.source, catalog.updated),
      DateTime.utc(2026, 11, 30),
    );
  });

  test(
    'S03-20 AC3: links in prose lose a closing full stop and repeat once',
    () {
      expect(
        sourceLinks(
          'See https://a.example/x. Also (https://a.example/x), and '
          'https://b.example/y',
        ),
        [Uri.parse('https://a.example/x'), Uri.parse('https://b.example/y')],
      );
      expect(sourceLinks('No links here.'), isEmpty);
    },
  );

  test('S03-20 AC3: with no "retrieved" date in the source, the file\'s updated date is used', () {
    expect(
      sourceRetrievedOn('Checked by hand', '2026-11-28'),
      DateTime.utc(2026, 11, 28),
    );
    expect(sourceRetrievedOn('retrieved 2026-02-30', 'soon'), isNull);
  });

  group('S06-2 AC8: the annual report form\'s row, from the form\'s file', () {
    final bundled = parseFormDefinition(
      File('assets/forms/pwd_888.json').readAsStringSync(),
    );

    test('S06-2 AC8: the bundled form: its name with "and TPWD\'s logo as the '
        'form prints it", TPWD\'s name and both credit lines, the wording\'s '
        'first', () {
      final row = formSourceRow(bundled);
      expect(
        row.name,
        'Wildlife Management Annual Report (PWD-888, 07/08) and TPWD\'s logo '
        'as the form prints it',
      );
      expect(row.publisher, 'Texas Parks and Wildlife Department');
      expect(row.credits, [
        'Information courtesy Texas Parks and Wildlife Department © 2008',
        'Artwork courtesy Texas Parks and Wildlife Department © 2008',
      ]);
    });

    test('S06-2 AC8: built from the file: a form with no logo entry names no '
        'logo and has the wording\'s credit alone; other words in the file '
        'show as the file has them', () {
      final source = bundled.source;
      final noLogo = FormDefinition(
        format: 1,
        version: 2,
        form: 'pwd888',
        number: 'PWD 888-W7000',
        revision: '09/27',
        source: FormSource(
          name: source.name,
          publisher: 'Fixture publisher',
          title: 'Fixture report',
          code: 'FIX-9',
          url: source.url,
          sha256: source.sha256,
          retrieved: source.retrieved,
          credit: 'Information courtesy Fixture © 2027',
          terms: source.terms,
        ),
        logo: null,
        catalogNotOnForm: const [],
        parts: const [],
      );
      final row = formSourceRow(noLogo);
      expect(row.name, 'Fixture report (FIX-9, 09/27)');
      expect(row.publisher, 'Fixture publisher');
      expect(row.credits, ['Information courtesy Fixture © 2027']);
    });

    test('S06-2 AC8: the failed row\'s message', () {
      expect(
        annualReportFormFailedMessage,
        "The annual report form couldn't be loaded.",
      );
    });
  });
}
