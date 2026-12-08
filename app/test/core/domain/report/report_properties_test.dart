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
}
