/// The report screen's review of the year's form and its answers (S06-8,
/// S06-9; RPT-9, RPT-10; reports design 6.1, 6.6, 7; "Texts and labels" in
/// `docs/backlog/sprint-06.md`): the texts the screen and the item editor
/// show, and the small rules they read (which items show open, where a
/// value came from, the package's estimate, the page to sign). Pure: it
/// reads only the year's report (S06-5), the form worked out (S06-6) and
/// the form's pages (S06-10).
library;

import 'dart:math' as math;

import '../entry_rules.dart';
import '../formatting.dart';
import '../plan_rules.dart';
import 'attached_pdfs.dart';
import 'form_definition.dart';
import 'form_layout.dart';
import 'fill_rules.dart' show amountsText;
import 'form_values.dart';
import 'missing_details.dart';
import 'setup_lines.dart';
import 'year_report.dart';

// ------------------------------------------------------- the screen's parts

/// The report screen's parts, top to bottom (design 6.1).
const beforeYouBuildTitle = 'Before you build';
const theFormTitle = 'The form';
const thePackageTitle = 'The package';

// ---------------------------------------------------------------- the form

/// The link beside each Part I line (S06-8 AC2).
const editInPropertyDetailsLabel = 'Edit in Property details';

/// Part V's line in place of the certification's fields (S06-8 AC2;
/// design 7, O64).
const signInInkText =
    'The signature and date are left blank, for you to sign in ink.';

/// The page to sign (S06-8 AC8): "Sign and date: page 9".
String signPageText(int page) => 'Sign and date: page $page';

/// An activity's closed group of items with no work and no answer (S06-8
/// AC2): "Not done this year (12)".
String notDoneThisYearLabel(int count) => 'Not done this year ($count)';

/// A candidate item for a practice with several (S06-8 AC4).
String mayBelongHereText(String practice) =>
    'Your plan\'s "$practice" may belong here.';

/// Puts the practice in a candidate item: `yes` (S06-9 AC7).
const putItHereLabel = 'Put it here';

/// Takes the practice out of an item it was put in: `no` (S06-9 AC7).
const takeItOutLabel = 'Take it out';

/// The line on a past year (S06-8 AC5; design 6.6).
String pastYearLineText(int year) =>
    "Owner and property details are today's. Change a line here if it was "
    'different in $year.';

/// A value's sources (S06-8 AC3; design 6.1).
const fromYourLogText = 'From your log';
const fromTheMapText = 'From the map';
const fromPropertyDetailsText = 'From property details';
const youWroteThisText = 'You wrote this';

/// A copied answer's line (S06-8 AC3, S06-9 AC4): "Copied from 2025".
String copiedFromText(int year) => 'Copied from $year';

/// Clears a copied answer's mark (S06-9 AC4).
const keepLabel = 'Keep';

/// Where [field]'s value comes from, as the screen says it; null when the
/// screen names no source: the report's own values (its year, Part V's
/// attachments), for which design 6.1 gives no words, and a field with no
/// value.
String? valueSourceText(FilledField field) => switch (field.source) {
  FormValueSource.log => fromYourLogText,
  FormValueSource.map => fromTheMapText,
  FormValueSource.propertyDetails => fromPropertyDetailsText,
  FormValueSource.answer => switch (field.copiedFromYear) {
    final year? => copiedFromText(year),
    null => youWroteThisText,
  },
  FormValueSource.report || FormValueSource.none => null,
};

/// Whether the review lists [item]: every item but the certification's,
/// whose signature and date are left for ink (S06-8 AC2, S06-9 AC9).
bool isReviewed(FormItem item) => item.key != certificationItemKey;

/// The line under a closed part of the form review (S08-11 A4): "4 of 9
/// filled" for a part of fields (a box counts when checked, a blank or a
/// choice when it has a value); for the part of the seven activities'
/// boxes (Part II), "5 activities" checked; for an activity of Part IV,
/// "2 of 10 filled", its items that show open ([showsOpen]). Null for a
/// part with nothing to review (Part IV's own heading).
String? partStatusText(FilledPart part, FilledForm filled) {
  final items = [
    for (final item in part.items)
      if (isReviewed(item.item)) item,
  ];
  if (items.isEmpty) return null;
  if (part.part.activity != null) {
    final open = items.where(showsOpen).length;
    return '$open of ${items.length} filled';
  }
  final fields = <FilledField>[];
  void walk(List<FormFieldDef> defs) {
    for (final def in defs) {
      if (filled[def.fullKey] case final field?
          when def.kind != FormFieldKind.unknown) {
        fields.add(field);
      }
      walk(def.fields);
    }
  }

  for (final item in items) {
    walk(item.item.fields);
  }
  if (fields.isEmpty) return null;
  final boxes = {for (final box in filled.partTwo) box.field.key};
  if (fields.every((field) => boxes.contains(field.key))) {
    final checked = fields.where((field) => field.isChecked).length;
    return '$checked ${checked == 1 ? 'activity' : 'activities'}';
  }
  final done = fields.where(isFilledIn).length;
  return '$done of ${fields.length} filled';
}

/// The line under Part IV's closed row (S08-11 round 2): how many of its
/// [activities] have work or answers, "3 activities with work", "1
/// activity with work", "No activity with work yet".
String partFourStatusText(List<FilledPart> activities) {
  final withWork = activities
      .where(
        (part) =>
            part.ownLines.isNotEmpty ||
            part.items.any((item) => isReviewed(item.item) && showsOpen(item)),
      )
      .length;
  return switch (withWork) {
    0 => 'No activity with work yet',
    1 => '1 activity with work',
    _ => '$withWork activities with work',
  };
}

/// Whether [field] prints something (S08-11): a box checked, a blank or a
/// choice with a value.
bool isFilledIn(FilledField field) => field.isFilledIn;

/// The mark of an empty line of Part I (S08-11 A3), and of a line of Part
/// IV that logged work leaves blank (S10-6).
const missingLabel = 'Missing';

/// The words of [line] of [item]: the form's own label or heading, else what
/// is asked.
String missingLineLabel(MissingLine line, FormItem item) {
  if (line.root case final root?) {
    return fieldLabel(root, item, parentLabel: labelOver(root, item.fields));
  }
  return line.group ?? line.words ?? item.title;
}

/// The nearest label above [field] among [fields]; null for none.
String? labelOver(FormFieldDef field, List<FormFieldDef> fields) {
  String? found;
  bool walk(List<FormFieldDef> fields, String? label) => fields.any((def) {
    if (def.fullKey == field.fullKey) {
      found = label;
      return true;
    }
    return walk(def.fields, def.label ?? label);
  });
  walk(fields, null);
  return found;
}

/// How many lines the year's logged work leaves blank (S10-6).
int missingLineCount(FilledForm filled) =>
    filled.items.fold(0, (count, item) => count + item.missing.length);

/// How many of an item's setup [lines] have an answer or a value from the
/// log (S11-1), of how many: the others are what the review marks
/// [missingLabel] once there is work.
({int answered, int total}) setupCount(
  FilledForm filled,
  List<SetupLine> lines,
) => (
  answered: lines
      .where(
        (line) => line.fields.any((def) {
          final field = filled[def.fullKey];
          return field != null && (field.isFilledIn || field.isAnswered);
        }),
      )
      .length,
  total: lines.length,
);

/// Opens Property details, where the imagery is saved, from the advice
/// about the map page (S13-3; D20).
const saveImageryLabel = 'Save imagery';

/// Opens [missingDetailsTitle] from the advice (S10-6).
const addDetailsLabel = 'Add details';

/// The page of what is missing (S10-6; log details design 6.8): the entries
/// to finish, then the setup lines by item.
const missingDetailsTitle = 'Missing details';

/// The page's two lists, each with a line saying what a tap does.
const entriesToFinishTitle = 'Work you logged';
const entriesToFinishLine = 'Open an entry to say more about the work.';
const setupLinesTitle = 'Your setup';
const setupLinesLine = 'These are once a year. Open one to fill it in.';

/// The page once nothing is missing.
const nothingMissingText = 'Nothing is missing.';

/// "Apr 12 · Warm-season food plots · 2 acres" (log details design 6.8);
/// "Apr 12 to Apr 14" for work of several days.
String entryToFinishText(EntryToFinish item) =>
    entryText(item.entry, item.practice);

/// The same for [entry] of [practice] (S13-5).
String entryText(EntryInfo entry, PlannedPracticeInfo practice) {
  final first = formatMonthDay(entry.startDate);
  final last = formatMonthDay(entry.endDate);
  final unit = entry.unit ?? practice.unit;
  final amount = amountsText({
    unit: ?entry.amount,
  }, countWord: practice.countWord);
  return [
    first == last ? first : '$first to $last',
    practice.description,
    if (amount.isNotEmpty) amount,
  ].join(' · ');
}

/// What is still to answer: "What did you plant?", "Seed mix · How was it
/// seeded?".
String questionsToAnswerText(EntryToFinish item) =>
    [for (final question in item.questions) question.label].join(' · ');

/// An item's setup lines to fill in: "Fenced, Irrigated".
String setupLinesText(FilledItem item) => [
  for (final line in item.missing)
    if (line.isSetup) bareLabel(missingLineLabel(line, item.item)),
].join(' · ');

/// [label] without its closing ":" or ".".
String bareLabel(String label) =>
    label.trim().replaceAll(RegExp(r'[:.\s]+$'), '');

/// Whether [item] shows open in its activity (S06-8 AC2): it has work this
/// year (a practice filled into it, or a value worked out from the log or
/// the map), an answer, a practice that may belong in it, or a line that
/// logged work leaves blank (S10-6). The rest are under "Not done this
/// year (n)".
bool showsOpen(FilledItem item) =>
    item.hasWork ||
    item.hasAnswer ||
    item.candidates.isNotEmpty ||
    item.missing.isNotEmpty ||
    item.fields.any((field) => field.value.isNotEmpty);

/// Whether the review shows [field] of an item in Part IV: it prints
/// something, or it has the year's answer (an empty one is "blank on
/// purpose").
bool showsField(FilledField field) =>
    field.field.kind != FormFieldKind.unknown &&
    (field.value.isNotEmpty || field.isAnswered);

/// The words beside [field] on the screen and in the editor: its own label,
/// else the label of the field it belongs to ([parentLabel]), else the
/// item's title (an item's own box has no label: the title says what it
/// is).
String fieldLabel(FormFieldDef field, FormItem item, {String? parentLabel}) =>
    field.label ?? parentLabel ?? item.title;

/// A `choice` field's [value] as its option's label; null for neither.
String? choiceText(FormFieldDef field, String value) {
  for (final option in field.options) {
    if (option.key == value) return option.label;
  }
  return null;
}

/// The page to sign (S06-8 AC8; design 7): the page [pages] draws the
/// certification's date's blank on, not the form's last page. Null when
/// the form has no such field.
int? signPage(FormPages pages, FormDefinition form) =>
    pages.pageOfField[certificationDateKey(form)];

/// How many answers are longer than their blanks (S06-10 AC13): the fields
/// whose answers made a row grow, each once.
int longAnswerCount(FormPages pages) =>
    {for (final row in pages.grown) ...row.fields}.length;

// ------------------------------------------------------------- the package

/// The PDF's size before a build (S06-8's notes): [photoBytesEstimate] a
/// photo and [baseBytesEstimate] for the rest; the analyst's assumption,
/// one place to correct after S06-12 AC7's device check.
const photoBytesEstimate = 250 * 1000;
const baseBytesEstimate = 150 * 1000;

/// The map page's imagery (S13-3): about 30 tiles of 20 KB, which go in as
/// they are.
const mapBytesEstimate = 600 * 1000;

/// The same for each close-up page (S13-4). Past the imagery's own detail
/// it takes fewer tiles, and maps that share a tile share its picture.
const closeUpBytesEstimate = 300 * 1000;

/// The PDF's estimated size for [report], in bytes: "The package"'s
/// "About N MB" and the advice's size before a build, both from here
/// (S06-25 AC5).
///
/// [baseBytesEstimate], [mapBytesEstimate] when there is a map page,
/// [closeUpBytesEstimate] for each of its close-ups,
/// [photoBytesEstimate] for each photo and each image
/// document on this phone (it prints as a page, copied as a photo is,
/// S06-12 AC6), and, when [pdfsGoIn] (`pdfsGoInProvider`, S06-15 AC8),
/// the stored size of each attached PDF whose pages a build tries to put
/// in (`attachablePdfs`). A PDF adds nothing when its stored size isn't
/// known or is over [attachedPdfSizeLimit] (it is listed, never opened,
/// S06-15 AC3). Reads no file (design 6.8): a PDF that turns out damaged
/// or locked is counted, so the estimate errs high.
int estimatedPdfBytes(YearReport report, {required bool pdfsGoIn}) {
  final imageDocuments = report.documents
      .where((item) => item.mark == ReportDocumentMark.page)
      .length;
  var bytes =
      baseBytesEstimate +
      (report.map == null ? 0 : mapBytesEstimate) +
      closeUpBytesEstimate * (report.map?.closeUps.length ?? 0) +
      photoBytesEstimate * (report.photos.length + imageDocuments);
  if (pdfsGoIn) {
    for (final pdf in attachablePdfs(report)) {
      if (pdf.sizeBytes case final size?
          when size >= 0 && size <= attachedPdfSizeLimit) {
        bytes += size;
      }
    }
  }
  return bytes;
}

/// A section's name in "The package" (S06-8 AC6; S07-13: "Census"); null
/// for the section no report has yet (expenses).
String? packageSectionName(ReportSection section) => switch (section) {
  ReportSection.form => 'Form',
  ReportSection.cover => 'Cover and index',
  ReportSection.summary => 'Summary',
  ReportSection.work => 'Work by activity',
  ReportSection.photos => 'Photos',
  ReportSection.documents => 'Supporting documents',
  ReportSection.census => 'Census',
  ReportSection.nestBoxes => 'Nest boxes',
  ReportSection.map => 'Map',
  ReportSection.expenses => null,
};

/// "Sections: Form, Cover and index, Summary, Work by activity, Photos,
/// Supporting documents".
String packageSectionsText(Iterable<ReportSection> sections) =>
    'Sections: ${[for (final s in sections) ?packageSectionName(s)].join(', ')}';

/// "31 photos, 4 documents"; "1 photo, 1 document".
String packageCountsText({required int photos, required int documents}) =>
    '${formatNumber(photos)} ${photos == 1 ? 'photo' : 'photos'}, '
    '${formatNumber(documents)} ${documents == 1 ? 'document' : 'documents'}';

/// What the report leaves out of the map places' photos (S12-4, D93): "8
/// photos of map places are not included". Null with none.
String? leftOutPhotosText(YearReport report) {
  final count = report.leftOutPlacePhotos.fold(
    0,
    (sum, place) => sum + place.photos.length,
  );
  return switch (count) {
    0 => null,
    1 => '1 photo of a map place is not included',
    _ => '${formatNumber(count)} photos of map places are not included',
  };
}

/// Under [leftOutPhotosText]'s list: how to put one in.
const leftOutPhotosHelp =
    'Open a photo and turn on "Include in report" to add it.';

/// A place in that list, under its name: "2 photos".
String placePhotosText(int count) =>
    count == 1 ? '1 photo' : '${formatNumber(count)} photos';

/// What it leaves out of the property's own documents: "2 property
/// documents are not included". With all of them in, it says that, so the
/// list can still take one out. Null when the property has none.
String? leftOutDocumentsText(YearReport report) {
  if (report.propertyDocuments.isEmpty) return null;
  return switch (report.leftOutDocuments.length) {
    0 => 'All property documents are included',
    1 => '1 property document is not included',
    final count => '${formatNumber(count)} property documents are not included',
  };
}

/// Under [leftOutDocumentsText]'s list.
const leftOutDocumentsHelp = 'Check a document to include it.';

/// For a plan with files of its own (S12-4).
const planFilesLeftOutText = "The plan's own files are never included.";

/// "About 12 MB": [bytes] in whole megabytes (1,000,000 bytes, as the
/// advice rounds them), at least 1.
String aboutSizeText(int bytes) =>
    'About ${formatNumber(math.max(1, (bytes / 1000000).round()))} MB';

// ------------------------------------------------------------- the answers

/// The item editor's button on a field with an answer (S06-9 AC3).
const useAppValueLabel = "Use the app's value";

/// Above the item's lines that the questions file doesn't put first
/// (S11-1).
const allOfTheLinesTitle = "All of TPWD's lines";

/// The editor's offer while the year has no answer for the item and an
/// earlier year has (S11-1): "Use 2025's answers", with its line.
String useAnswersFromYearLabel(int year) => "Use $year's answers";
const useAnswersFromYearLine =
    'Fills in the lines below. Nothing is saved until you tap Save.';

/// The editor's Save.
const saveAnswersLabel = 'Save';

/// The offer while an earlier year has an answer this year lacks (S06-9
/// AC4, S10-6): "Start from 2025's answers".
String startFromYearLabel(int year) => "Start from $year's answers";

/// The offer's line.
const startFromYearLine =
    'Copies what usually stays the same: Part III, your setup and Additional '
    'Information. It never changes an answer you already have.';

/// The screen's menu (S06-9 AC4): "Copy answers from 2025".
String copyAnswersFromLabel(int year) => 'Copy answers from $year';

/// After copying (S06-9 AC4): "Copied 37 answers from 2025.", "Copied 1
/// answer from 2025.", "No answers to copy from 2025.".
String copiedAnswersMessage({required int copied, required int fromYear}) =>
    switch (copied) {
      0 => 'No answers to copy from $fromYear.',
      1 => 'Copied 1 answer from $fromYear.',
      _ => 'Copied ${formatNumber(copied)} answers from $fromYear.',
    };

/// A refused or failed save, copy, "Keep", "Put it here" or "Take it out"
/// (S06-9 AC5).
const answersSaveFailedMessage = "The answers couldn't be saved.";
