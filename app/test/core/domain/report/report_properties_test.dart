// S06-11 AC6: the PDF's properties, as values (design 6.8, "The PDF's
// properties"; "Texts and labels"). The built PDF's own are read back in
// test/core/report/pdf/.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_properties.dart';

import '../../../support/forms/form_fonts.dart';

void main() {
  group('S06-11 AC6: the PDF\'s properties', () {
    final form = bundledForm();

    test('S06-11 AC6: the title, the creator and producer (the app and its '
        'version without the build number) and the subject are design '
        '6.8\'s', () {
      final properties = reportProperties(
        year: 2026,
        propertyName: 'Home Ranch',
        form: form,
        appVersion: '0.6.0+7',
      );
      expect(
        properties.title,
        '2026 Wildlife Management Annual Report - Home Ranch',
      );
      expect(properties.creator, 'Wildlife Plan Tracker 0.6.0');
      expect(properties.producer, 'Wildlife Plan Tracker 0.6.0');
      expect(
        properties.subject,
        'TPWD form PWD 888-W7000 (07/08), filled in and printed by Wildlife '
        'Plan Tracker, with supporting records. Not a TPWD publication.',
      );
    });

    test('S06-11 AC6: the form\'s number and revision come from the form\'s '
        'file, and the year and the property\'s name (trimmed) from the '
        'report', () {
      final properties = reportProperties(
        year: 2031,
        propertyName: '  Dos Arroyos  ',
        form: form,
        appVersion: '1.2.3',
      );
      expect(
        properties.title,
        '2031 Wildlife Management Annual Report - Dos Arroyos',
      );
      expect(properties.creator, 'Wildlife Plan Tracker 1.2.3');
      expect(properties.subject, startsWith('TPWD form ${form.number} '));
      expect(properties.subject, contains('(${form.revision})'));
    });

    test('S06-11 AC6: the version is shown without its build number', () {
      expect(appVersionName('0.6.0+7'), '0.6.0');
      expect(appVersionName('0.6.0'), '0.6.0');
      expect(appVersionName('1.0.0+'), '1.0.0');
    });

    test('S06-11 AC6: nothing but the year, the property\'s name and the '
        'form goes into the properties: no owner\'s name, address or '
        'account number', () {
      final properties = reportProperties(
        year: 2026,
        propertyName: 'Home Ranch',
        form: form,
        appVersion: '0.6.0+7',
      );
      final text = [
        properties.title,
        properties.creator,
        properties.producer,
        properties.subject,
      ].join('\n');
      // Every word of the four is the design's, the year, the property's
      // name or the form's number and revision.
      final allowed = {
        ...'2026 Wildlife Management Annual Report - Home Ranch'.split(' '),
        ...'Wildlife Plan Tracker 0.6.0'.split(' '),
        ...'TPWD form PWD 888-W7000 (07/08), filled in and printed by '
                'Wildlife Plan Tracker, with supporting records. Not a TPWD '
                'publication.'
            .split(' '),
      };
      for (final word in text.split(RegExp(r'\s+'))) {
        expect(allowed, contains(word));
      }
    });
  });

  // O71 (Q235): the properties leave out emoji and tidy their spaces. Each
  // emoji is written by its code points, so no file encoding or editor can
  // change it.
  group('S06-11 AC6: propertyText (O71)', () {
    final form = bundledForm();
    const deer = '\u{1F98C}';
    String title(String name) => reportProperties(
      year: 2026,
      propertyName: name,
      form: form,
      appVersion: '0.6.0+7',
    ).title;

    test('S06-11 AC6: "Oak Hollow" and a deer gives "Oak Hollow", and the '
        'title ends in it', () {
      expect(propertyText('Oak Hollow $deer'), 'Oak Hollow');
      expect(
        title('Oak Hollow $deer'),
        '2026 Wildlife Management Annual Report - Oak Hollow',
      );
    });

    test('S06-11 AC6: an emoji between words leaves a space (Q237): '
        '"Deer", a deer, "Ranch", with and without spaces, gives "Deer '
        'Ranch"', () {
      expect(propertyText('Deer${deer}Ranch'), 'Deer Ranch');
      expect(propertyText('Deer $deer Ranch'), 'Deer Ranch');
    });

    test('S06-11 AC6: two spaces, "Home", two no-break spaces, "Ranch" and '
        'a tab give "Home Ranch"', () {
      expect(propertyText('  Home\u00A0\u00A0Ranch\t'), 'Home Ranch');
    });

    test('S06-11 AC6: every character RegExp \\s matches becomes a space, '
        'a run becomes one and the ends are trimmed', () {
      expect(
        propertyText(
          '\u3000Home\u2007\u202F\n\r\u2028Ranch\uFEFF No.\u00A07\u3000',
        ),
        'Home Ranch No. 7',
      );
      // Not white space to RegExp: kept.
      expect(propertyText('Home\u200BRanch'), 'Home\u200BRanch');
    });

    test('S06-11 AC6: a red heart with U+FE0F, the US flag, a family, a '
        'thumbs-up with a skin tone and keycap 1 lose their emoji whole, '
        'with its selector, joiners, skin tone, flag pair or keycap mark, '
        'leaving nothing behind', () {
      const heart = '\u2764\uFE0F';
      const flag = '\u{1F1FA}\u{1F1F8}';
      const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}';
      const thumb = '\u{1F44D}\u{1F3FD}';
      const keycap = '1\uFE0F\u20E3';
      expect(propertyText('Oak $heart Hollow'), 'Oak Hollow');
      expect(propertyText('Lazy $flag Ranch'), 'Lazy Ranch');
      expect(propertyText('$family Ranch'), 'Ranch');
      expect(propertyText('$thumb Ranch'), 'Ranch');
      expect(propertyText('Ranch $keycap'), 'Ranch');
    });

    test('S06-11 AC6: the rule\'s other emoji go: (a) a face, a watch, a '
        'lone regional indicator, a skin tone alone; (b) a pictograph past '
        'U+FFFF, even one Unicode has only reserved; (c) a text-style '
        'pictograph with U+FE0F, a joiner or a skin tone; (d) a keycap '
        'without U+FE0F; and a tag sequence\'s flag', () {
      for (final emoji in [
        '\u{1F600}',
        '\u231A',
        '\u{1F1FA}',
        '\u{1F3FD}',
        '\u{1FC00}',
        '\u{1FFFD}',
        '\u2714\uFE0F',
        '\u2122\uFE0F',
        '\u263A\uFE0F',
        '\u{1F3F3}\uFE0F\u200D\u{1F308}',
        '\u26F9\u{1F3FD}',
        '#\uFE0F\u20E3',
        '*\u20E3',
        '7\u20E3',
        '\u{1F3F4}\u{E0067}\u{E0062}\u{E0073}\u{E0063}\u{E0074}\u{E007F}',
      ]) {
        expect(propertyText('Ranch $emoji Road'), 'Ranch Road', reason: emoji);
        expect(propertyText(emoji), isEmpty, reason: emoji);
      }
    });

    test('S06-11 AC6: text-style characters stay (Q239): "Smith Ranch\u2122", '
        '"Ranch \u00A9", "Ranch No. 7", "O\u2019Brien Ranch", "\u00D1and\u00FA Ranch", and \u00AE, \u2665, '
        '\u263A, \u2714, \u2194, "#" and "*" outside a keycap', () {
      for (final text in [
        'Smith Ranch\u2122',
        'Ranch \u00A9',
        'Ranch No. 7',
        'O\u2019Brien Ranch',
        '\u00D1and\u00FA Ranch',
        'Ranch\u00AE \u2665 \u263A \u2714 \u2194 #1 *',
      ]) {
        expect(propertyText(text), text);
      }
    });

    test(
      'S06-11 AC6: a kept character keeps none of an emoji\'s marks: "\u2122" '
      'then U+FE0E gives "\u2122"; "a" then a skin tone gives "a"',
      () {
        expect(propertyText('\u2122\uFE0E'), '\u2122');
        expect(propertyText('a\u{1F3FD}'), 'a');
        expect(propertyText('#\uFE0F Ranch'), '# Ranch');
        expect(propertyText('1\uFE0E\u20E3 Ranch'), '1 Ranch');
        expect(propertyText('a\u{E0067}b'), 'ab');
      },
    );

    test('S06-11 AC6: a watch or a deer with U+FE0E is text and stays, with '
        'its U+FE0E, so that propertyText run again keeps it (reading: '
        'without it the text run again would lose them)', () {
      expect(propertyText('Ranch \u231A\uFE0E'), 'Ranch \u231A\uFE0E');
      expect(propertyText('Ranch $deer\uFE0E'), 'Ranch $deer\uFE0E');
      expect(
        propertyText(propertyText('Ranch $deer\uFE0E')),
        'Ranch $deer\uFE0E',
      );
      // A skin tone makes it an emoji again, by (c).
      expect(propertyText('Ranch $deer\uFE0E\u{1F3FD}'), 'Ranch');
    });

    test('S06-11 AC6: a joiner after a kept character stays, as do other '
        'invisible characters', () {
      const conjunct = '\u0915\u094D\u200D\u0937';
      expect(propertyText(conjunct), conjunct);
      expect(propertyText('Ranch\u200D'), 'Ranch\u200D');
      expect(propertyText('Ranch\u2060'), 'Ranch\u2060');
    });

    test('S06-11 AC6: a name of emoji and spaces only gives the title with '
        'no dash (Q238)', () {
      expect(propertyText('$deer $deer'), isEmpty);
      expect(title('$deer $deer'), '2026 Wildlife Management Annual Report');
      expect(title('  '), '2026 Wildlife Management Annual Report');
    });

    test('S06-11 AC6: the subject runs through propertyText and is '
        'unchanged by it, as are the creator and producer', () {
      final properties = reportProperties(
        year: 2026,
        propertyName: 'Home Ranch',
        form: form,
        appVersion: '0.6.0+7',
      );
      expect(
        properties.subject,
        'TPWD form PWD 888-W7000 (07/08), filled in and printed by Wildlife '
        'Plan Tracker, with supporting records. Not a TPWD publication.',
      );
      expect(propertyText(properties.subject), properties.subject);
      expect(propertyText(properties.creator), properties.creator);
      expect(propertyText(properties.producer), properties.producer);
    });

    test('S06-11 AC6: propertyText run twice gives the same text', () {
      for (final text in [
        'Oak Hollow $deer',
        'Deer${deer}Ranch',
        '  Home\u00A0\u00A0Ranch\t',
        'Oak \u2764\uFE0F Hollow',
        '\u{1F468}\u200D\u{1F469}\u200D\u{1F467} Ranch',
        '\u2122\uFE0E',
        '\uFE0F\u200D\u2764 Ranch',
        'a\u200D$deer b',
        '\u00A9\uFE0E\u200D$deer',
        '1\uFE0E\u20E3 Ranch',
        'Ranch \u{1F3FD}\u{1F3FD}',
        '\uD83E Ranch',
        'Smith Ranch\u2122 \u00A9',
        'Ranch \u231A\uFE0E',
        'Ranch $deer\uFE0E Road',
        '$deer\uFE0E\uFE0E',
      ]) {
        final once = propertyText(text);
        expect(propertyText(once), once, reason: text);
      }
    });
  });
}
