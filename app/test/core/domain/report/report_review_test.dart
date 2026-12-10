// S06-8 and S06-9: the review's texts and small rules
// (core/domain/report/report_review.dart; reports design 6.1, 6.6, 7;
// "Texts and labels").
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/report_fixtures.dart';

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

void main() {
  final brush = planPractice(
    'brush',
    Activity.habitatControl,
    catalogKey: 'brush_management',
    target: 60,
  );
  final riparian = planPractice(
    'riparian',
    Activity.habitatControl,
    catalogKey: 'riparian_wetland_management',
  );

  group('S06-8 AC3: where a value comes from', () {
    test("S06-8 AC3: the five sources' words; none for the report's own "
        'values or no value', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        features: [mapFeature('f1', MapFeatureType.feeder, 1)],
        answers: {
          'pwd888.part3.member': 'yes',
          'pwd888.part3.association_name': 'Llano Co-op',
        },
        copiedFrom: {'pwd888.part3.association_name': 2025},
      );
      final filled = report.filledForm;
      String? sourceOf(String key) => valueSourceText(filled['pwd888.$key']!);
      expect(sourceOf('habitat.brush_management.acres'), 'From your log');
      expect(sourceOf('food.feeders_minerals.feeders'), 'From the map');
      expect(sourceOf('part1.owner_name'), 'From property details');
      expect(sourceOf('part3.member'), 'You wrote this');
      expect(sourceOf('part3.association_name'), 'Copied from 2025');
      // The year and Part V's attachments are the report's own: no words.
      expect(sourceOf('part1.year'), isNull);
      expect(sourceOf('part5.attachments'), isNull);
      // No value.
      expect(sourceOf('habitat.grazing_management.checked'), isNull);
    });
  });

  group('S06-8 AC2: which items show open', () {
    test('S06-8 AC2: an item with work, an answer, a value or a candidate '
        'shows open; one with none is under "Not done this year (n)"', () {
      final report = reportOf(
        practices: [brush, riparian],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        answers: {'pwd888.erosion.dike_levee.reshaping': answerYes},
      );
      final filled = report.filledForm;
      FilledItem item(String key) =>
          filled.items.firstWhere((item) => item.item.key == key);
      expect(showsOpen(item('habitat.brush_management')), isTrue);
      expect(showsOpen(item('erosion.dike_levee')), isTrue);
      expect(showsOpen(item('habitat.riparian_management')), isTrue);
      expect(showsOpen(item('habitat.wetland_enhancement')), isTrue);
      expect(showsOpen(item('habitat.grazing_management')), isFalse);
      // Predator control's "Additional Information" sums the activity.
      expect(showsOpen(item('predator.general')), isFalse);
      expect(notDoneThisYearLabel(12), 'Not done this year (12)');
      // The certification is never reviewed (design 7).
      expect(isReviewed(item('certification').item), isFalse);
      expect(isReviewed(item('part5').item), isTrue);
    });

    test('S06-8 AC2: a field shows in Part IV when it prints something or '
        'has an answer, a blank answered on purpose included', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        answers: {
          'pwd888.habitat.brush_management.acres': '',
          'pwd888.habitat.brush_management.mechanical': answerNo,
        },
      );
      final filled = report.filledForm;
      bool shows(String key) =>
          showsField(filled['pwd888.habitat.brush_management.$key']!);
      expect(shows('checked'), isTrue);
      // Blank on purpose over the app's 12.5.
      expect(shows('acres'), isTrue);
      expect(shows('mechanical'), isTrue);
      expect(shows('chemical'), isFalse);
    });

    test('S06-8 AC2: a field\'s words: its label, else the label of the '
        "field it belongs to, else the item's title; a choice's option", () {
      final form = pwd888;
      final item = form.allItems.firstWhere(
        (item) => item.key == 'food.food_plots',
      );
      final box = item.fields.firstWhere((f) => f.key == 'checked');
      final cool = item.fields.firstWhere((f) => f.key == 'cool_season');
      final crops = cool.fields.single;
      final fenced = item.fields.firstWhere((f) => f.key == 'fenced');
      expect(fieldLabel(box, item), 'Food plots');
      expect(fieldLabel(cool, item), 'Cool season annual crops:');
      expect(
        fieldLabel(crops, item, parentLabel: cool.label),
        'Cool season annual crops:',
      );
      expect(choiceText(fenced, 'yes'), 'Yes');
      expect(choiceText(fenced, 'no'), 'No');
      expect(choiceText(fenced, ''), isNull);
    });
  });

  group('S06-8 AC4: candidates and lines of their own', () {
    test('S06-8 AC4: "Your plan\'s "…" may belong here."', () {
      expect(
        mayBelongHereText('Riparian and wetland management'),
        'Your plan\'s "Riparian and wetland management" may belong here.',
      );
      expect(putItHereLabel, 'Put it here');
      expect(takeItOutLabel, 'Take it out');
    });
  });

  group('S06-8 AC5: a past year', () {
    test('S06-8 AC5: the line names the year', () {
      expect(
        pastYearLineText(2024),
        "Owner and property details are today's. Change a line here if it "
        'was different in 2024.',
      );
    });
  });

  group('S06-8 AC6: the package', () {
    ReportPhoto photo(String id) => ReportPhoto(
      id: id,
      entryId: 'b1',
      position: 1,
      origin: null,
      includeInReport: true,
      addedOn: _d(3, 1),
      isOnPhone: true,
    );

    test('S06-8 AC6: the sections, the counts and the estimate', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        photos: [for (var i = 0; i < 31; i++) photo('p$i')],
      );
      expect(
        packageSectionsText(report.sections),
        'Sections: Form, Cover and index, Summary, Work by activity, Photos',
      );
      expect(
        packageSectionsText(ReportSection.values),
        'Sections: Form, Cover and index, Summary, Work by activity, '
        'Photos, Supporting documents',
      );
      // 150 KB and 250 KB a photo.
      expect(estimatedPdfBytes(report), 150000 + 31 * 250000);
      expect(aboutSizeText(estimatedPdfBytes(report)), 'About 8 MB');
      expect(
        packageCountsText(photos: 31, documents: 4),
        '31 photos, 4 '
        'documents',
      );
      expect(packageCountsText(photos: 1, documents: 1), '1 photo, 1 document');
      expect(
        packageCountsText(photos: 0, documents: 0),
        '0 photos, 0 '
        'documents',
      );
    });

    test('S06-8 AC6: "About 12 MB" in whole megabytes, at least 1', () {
      expect(aboutSizeText(12000000), 'About 12 MB');
      expect(aboutSizeText(12499999), 'About 12 MB');
      expect(aboutSizeText(12500000), 'About 13 MB');
      expect(aboutSizeText(150000), 'About 1 MB');
      expect(aboutSizeText(1234000000), 'About 1,234 MB');
    });
  });

  group('S06-8 AC8: the page to sign and the long answers', () {
    final fonts = bundledFormFonts();
    final form = bundledForm();

    test('S06-8 AC8: the blank form is signed on page 9 of 9', () {
      final pages = layoutForm(form, const {}, fonts);
      expect(pages.pageCount, 9);
      expect(signPage(pages, form), 9);
      expect(longAnswerCount(pages), 0);
      expect(signPageText(9), 'Sign and date: page 9');
    });

    test("S06-8 AC8: answers that leave only TPWD's notice on page 10: the "
        'page to sign is 9, not the last', () {
      final pages = layoutForm(form, {
        'pwd888.part5.attachments': List.filled(20, 'line').join('\n'),
      }, fonts);
      expect(pages.pageCount, 10);
      expect(signPage(pages, form), 9);
      expect(longAnswerCount(pages), 1);
    });

    test('S06-8 AC8: each answer that made a row grow counts once', () {
      final long = List.filled(8, 'line').join('\n');
      final pages = layoutForm(form, {
        'pwd888.habitat.brush_management.additional': long,
        'pwd888.census.miscellaneous.additional': long,
        'pwd888.part5.attachments': long,
      }, fonts);
      expect(longAnswerCount(pages), 2);
      expect(
        {for (final row in pages.grown) ...row.fields},
        {
          'pwd888.habitat.brush_management.additional',
          'pwd888.census.miscellaneous.additional',
        },
      );
    });
  });

  group('S06-9 AC4: starting from last year', () {
    test('S06-9 AC4: the year has answers only when a row reads as one', () {
      expect(yearHasAnswers(reportOf()), isFalse);
      expect(
        yearHasAnswers(reportOf(answers: {'pwd888.part3.member': null})),
        isFalse,
      );
      expect(
        yearHasAnswers(reportOf(answers: {'pwd888.no.such.field': 'yes'})),
        isFalse,
      );
      expect(
        yearHasAnswers(reportOf(answers: {'pwd888.part3.member': 'no'})),
        isTrue,
      );
    });

    test('S06-9 AC4: the offer, the menu and the messages', () {
      expect(startFromYearLabel(2025), "Start from 2025's answers");
      expect(
        startFromYearLine,
        'Copies what usually stays the same: Part III, practice details and '
        'Additional Information.',
      );
      expect(copyAnswersFromLabel(2025), 'Copy answers from 2025');
      expect(
        copiedAnswersMessage(copied: 37, fromYear: 2025),
        'Copied 37 answers from 2025.',
      );
      expect(
        copiedAnswersMessage(copied: 1, fromYear: 2025),
        'Copied 1 answer from 2025.',
      );
      expect(
        copiedAnswersMessage(copied: 0, fromYear: 2025),
        'No answers to copy from 2025.',
      );
      expect(answersSaveFailedMessage, "The answers couldn't be saved.");
    });
  });
}
