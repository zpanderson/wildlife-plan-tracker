/// What the app says about reading an attached plan (S14-4; the sprint
/// file's Texts, O95): what it is for, how well each kind of file works,
/// what became of each file, and where an answer is on the form.
library;

import '../text_input.dart';
import 'plan_answers.dart';
import 'plan_form.dart';
import 'plan_reading.dart';

/// The card on the Attach step.
const readingCardTitle = 'What the app can read';
const readingCardText =
    "If your plan is on TPWD's form (PWD 885), the app can read it and fill "
    'in a draft for you to check. A Word file works best.';
const readingFillsHeading = 'Fills in for you';
const readingFillsText =
    'Your county, acres, target species, activities and practices. Nothing is '
    "used until you've checked it.";
const readingEnterHeading = 'You still enter';
const readingEnterText =
    'Wildlife acres, how often you do each practice, and most targets. The '
    "form doesn't ask for them.";
const readingKindsHeading = 'How well each kind of file works';

/// A kind of plan file, as the card tells how well it works, and what else
/// there is to know before using it.
typedef ReadingKind = ({String file, String line, String? note});

/// The card's rows, best first. A PDF's and a scan's say what reading them
/// is worth only once the app has a reader for them ([readsPdf],
/// [readsScan]); until then they say they can't be read, as the line under
/// such a file does.
List<ReadingKind> readingKinds({
  required bool readsPdf,
  required bool readsScan,
}) => [
  (
    file: 'Word file (.doc or .docx)',
    line: 'Works best. Answers typed into the form are read exactly.',
    note: null,
  ),
  (
    file: 'PDF saved from the Word file',
    line: readsPdf
        ? 'Works for most answers. Check each one; some may be left out.'
        : _notYet,
    note: null,
  ),
  (
    file: 'Scan or photo of a typed form',
    line: readsScan
        ? 'Basic. Short typed answers mostly come out right, long ones often '
              "don't. Every answer starts unticked, for you to check."
        : _notYet,
    note: readsScan ? scanNotice : null,
  ),
  (file: 'Handwriting', line: 'Not tested. Plan to type it in.', note: null),
  (
    file: 'Any other plan',
    line: 'Kept with your plan but not read. You type it in.',
    note: null,
  ),
];

const _notYet = "Can't be read yet. Kept with your plan, and you type it in.";

const _recognizer =
    "It uses Google's text recognition, which sends Google usage statistics "
    'but never your plan.';

/// On the card, and over every button that reads a scan, so that nobody has
/// one read without having seen it (D98, D14-4).
const scanNotice = 'Reading happens on your phone. $_recognizer';

/// The same in About, where nothing before it says what is read (D98).
const scanReadingParagraph =
    'Reading a scan of your plan happens on your phone. $_recognizer';

/// The line under a file while it is read.
const readingFileText = 'Reading this file…';

/// The button under a scan, which is only read when it is tapped, the line
/// while it is, and the button that stops it.
const readScanLabel = 'Read this scan';
String readOtherPagesLabel(int left) =>
    left == 1 ? 'Read the other page' : 'Read the other $left pages';
String pagesWaitingText(int left) =>
    left == 1 ? "1 page isn't read yet." : "$left pages aren't read yet.";
const stopReadingLabel = 'Stop';
String readingPageText(int page, int of) => 'Reading page $page of $of…';

/// The same for a plan's page photos, [total] of them, which are read
/// together: before any is read, when some are not, and while they are.
String pagePhotosText(int total) => total == 1
    ? 'A page photo'
    : '$total page photos. The app reads them together, in any order.';
String photosWaitingText(int waiting) => waiting == 1
    ? "1 photo isn't read yet."
    : "$waiting photos aren't read yet.";
String readPhotosLabel(int waiting, int total) => total == 1
    ? 'Read this photo'
    : waiting == total
    ? 'Read these $total photos'
    : 'Read $waiting more ${waiting == 1 ? 'photo' : 'photos'}';
String readingPhotoText(int photo, int of, int total) =>
    total == 1 ? 'Reading this page…' : 'Reading photo $photo of $of…';

/// The line under one of several photos: only what is to be done about it.
const photoNotReadYetText = 'Not read yet';
String photoProblemText(PlanPageProblem problem) => switch (problem) {
  PlanPageProblem.unclear =>
    'Too unclear to read. Replace it with a new photo.',
  PlanPageProblem.turned =>
    "Couldn't be read. If it's a page of the form, turn it the right way up "
        'and add it again.',
  PlanPageProblem.notTheForm => "Not a page of TPWD's plan form",
  PlanPageProblem.unsure || PlanPageProblem.failed => "Couldn't be read",
};

/// The button under a plan form that was read.
const reviewReadingLabel = 'Review them';

/// The Attach step's main button while a file has [count] answers that
/// nobody has looked at (S14-4).
String reviewAnswersLabel(int count) =>
    count == 1 ? 'Review 1 answer' : 'Review $count answers';

/// The line under an attached file: [reading], or null when no reader takes
/// its kind; with a scan's pages that weren't read.
String readingLine(PlanReading? reading) => [
  ?_outcomeLine(reading),
  if (reading != null &&
      (reading.outcome == PlanReadOutcome.read ||
          reading.outcome == PlanReadOutcome.unclear))
    ...pagesNotReadTexts(reading.pagesNotRead),
].join('\n');

/// A scan's pages that weren't read: which, and what to do.
List<String> pagesNotReadTexts(List<PlanPageNotRead> pages) {
  String? about(
    PlanPageProblem problem,
    String Function(String pages, bool one) text,
  ) {
    final these = [
      for (final page in pages)
        if (page.problem == problem) page,
    ];
    if (these.isEmpty) return null;
    final one = these.length == 1;
    return text(
      these.first.of == 1
          ? 'This page'
          : these.first.photo != null
          ? joinWithAnd([for (final page in these) '"${page.photo}"'])
          : '${one ? 'Page' : 'Pages'} '
                '${joinWithAnd([for (final page in these) '${page.page}'])}',
      one,
    );
  }

  return [
    ?about(
      PlanPageProblem.unclear,
      (pages, one) =>
          '$pages ${one ? 'is' : 'are'} too unclear to read. Retake '
          '${one ? 'it' : 'them'} flat, in good light, filling the frame.',
    ),
    ?about(
      PlanPageProblem.turned,
      (pages, one) =>
          // A map in the plan has words both ways too, and isn't turned
          // (D14-8).
          "$pages couldn't be read. If ${one ? "it's a page" : "they're pages"} "
          "of TPWD's plan form, turn ${one ? 'it' : 'them'} the right way up "
          'and add ${one ? 'it' : 'them'} again.',
    ),
    ?about(
      PlanPageProblem.notTheForm,
      (pages, one) =>
          "$pages ${one ? "doesn't" : "don't"} look like TPWD's plan form, so "
          "${one ? "it wasn't" : "they weren't"} read.",
    ),
    ?about(
      PlanPageProblem.unsure,
      (pages, one) =>
          "$pages couldn't be read. If ${one ? "it's a page" : "they're pages"} "
          "of TPWD's plan form, retake ${one ? 'it' : 'them'} flat, in good "
          'light, filling the frame.',
    ),
    ?about(PlanPageProblem.failed, (pages, one) => "$pages couldn't be read."),
  ];
}

String? _outcomeLine(PlanReading? reading) => switch (reading?.outcome) {
  PlanReadOutcome.read => switch (reading!.answered) {
    0 when reading.unplaced.isNotEmpty =>
      "TPWD's plan form: its answers couldn't be read. It's kept with your "
          'plan.',
    0 => "TPWD's plan form: no answers found. It's kept with your plan.",
    1 => "TPWD's plan form: 1 answer found",
    final count => "TPWD's plan form: $count answers found",
  },
  PlanReadOutcome.otherForm =>
    "This isn't TPWD's plan form, so the app can't read it. It's kept with "
        'your plan.',
  PlanReadOutcome.unreadable =>
    "This file couldn't be read. It may be damaged or need a password. It's "
        'kept with your plan.',
  PlanReadOutcome.scan => 'A scan',
  // Its pages say it.
  PlanReadOutcome.unclear => null,
  PlanReadOutcome.otherKind ||
  null => "This kind of file can't be read yet. It's kept with your plan.",
};

/// The screen that lists what a plan says.
const readFromPlanTitle = 'From your plan';
const readFromPlanText =
    'Check each answer against your plan. Nothing is saved until you tap '
    '"Use these", and only what is ticked is used.';
const usePlanLabel = 'Use these';
const nothingFoundText =
    'The app found nothing it can use on this form. Type your plan in.';
const propertyDetailsHeading = 'Property details';
const propertyDetailsText =
    "Kept with the property, for its forms. The steps don't ask for them.";
const practicesReadText =
    "Months and how often come from the app's catalog, not your plan. Check "
    'them in the Practices step.';
const unplacedHeading = "Couldn't be read";
const unplacedText =
    "The app couldn't tell where these belong. Check that part of your plan "
    'and enter them yourself.';
const alsoWrittenHeading = 'Also written on your plan';
const alsoWrittenText = "The app has no place for these, so they aren't used.";
const noneOfTheseLabel = 'None of these';
const planUseFailedMessage =
    "Your plan's answers couldn't be saved. Try again.";

/// A value the plan's words gave none for.
const enterItYourself = 'enter it yourself';

/// The name of the app's field [field], as its form has it.
String planFieldLabel(PlanField field) => switch (field) {
  PlanField.planStartYear => 'Plan start year',
  PlanField.planEndYear => 'Plan end year',
  PlanField.planTargetSpecies => 'Target species',
  PlanField.planPreparer => 'Prepared by',
  PlanField.planActivities => 'Activity',
  PlanField.propertyName => 'Property name',
  PlanField.propertyCounty => 'County',
  PlanField.propertyAdditionalCounties => 'Additional county',
  PlanField.propertyTotalAcres => 'Total acres',
  PlanField.propertyEcoregion => 'Ecoregion',
  PlanField.propertyLocationDescription => 'Location',
  PlanField.propertyLegalDescription => 'Legal description',
  PlanField.propertyHighFence => 'High fence',
  PlanField.propertyHighFenceNote => 'High fence note',
  PlanField.accountNumber => 'Appraisal account number',
  PlanField.ownerName => 'Owner',
  PlanField.ownerMailingStreet => "Owner's mailing address",
  PlanField.ownerMailingCity => "Owner's city",
  PlanField.ownerMailingState => "Owner's state",
  PlanField.ownerMailingZip => "Owner's ZIP",
  PlanField.ownerPhone => "Owner's phone",
  PlanField.practiceCatalogKey => 'Practice',
  PlanField.practiceTargetAmount => 'Target',
};

/// The fields the wizard's Property step asks for; the plan's other values,
/// but its activities, are the property's details.
const propertyStepPlanFields = {
  PlanField.propertyCounty,
  PlanField.propertyTotalAcres,
  PlanField.propertyEcoregion,
  PlanField.planStartYear,
  PlanField.planEndYear,
  PlanField.planTargetSpecies,
  PlanField.planPreparer,
};

/// The mark on a field that is still what the plan says.
const fromYourPlanLabel = 'From your plan';

/// Above the plan's own words in the practice editor.
const yourPlanSaysLabel = 'Your plan says';

/// Asked before practices are saved under activities that aren't chosen.
String addActivitiesQuestion(int count) =>
    count == 1 ? 'Add this activity too?' : 'Add these activities too?';

String addActivitiesText(List<String> activities) =>
    'You chose practices under ${joinWithAnd(activities)}, which '
    '${activities.length == 1 ? "isn't one of" : "aren't among"} the '
    "plan's "
    'activities you chose. The app keeps practices only under chosen '
    'activities.';

/// The parts nothing was read from. In a scan it is the picture that didn't
/// allow it, not the part's wording.
String partsNotReadText(List<PlanFormPart> parts, {bool inScan = false}) {
  final names = joinWithAnd([for (final part in parts) _title(part)]);
  final one = parts.length == 1;
  if (inScan) {
    return "$names couldn't be read in this scan. Enter what "
        '${one ? 'it says' : 'they say'} yourself.';
  }
  return "$names ${one ? "doesn't" : "don't"} match TPWD's form in this "
      "file, so ${one ? "it wasn't" : "they weren't"} read. Enter what "
      '${one ? 'it says' : 'they say'} yourself.';
}

/// The parts only some of whose fields were read.
String partsPartlyReadText(List<PlanFormPart> parts) {
  final names = joinWithAnd([for (final part in parts) _title(part)]);
  final one = parts.length == 1;
  return 'Only some of $names could be read in this file. Check '
      '${one ? 'that part' : 'those parts'} of your plan and enter what is '
      'missing yourself.';
}

/// Where [words] are on the form, as far as is known.
String unplacedPart(ReadWords words) => switch (words.part) {
  final part? => 'In ${_title(part)}',
  null => "The app can't tell which part of the form.",
};

/// Activities with practices ticked that Part V leaves out.
String mismatchText(List<String> activities) =>
    'Part VIII of your plan has practices under ${joinWithAnd(activities)}, '
    "but Part V doesn't tick ${activities.length == 1 ? 'it' : 'them'}.";

/// A part's heading as printed. One that is a whole sentence is cut to its
/// first words.
String _title(PlanFormPart part) {
  final title = _bare(part.title);
  final words = title.split(' ');
  final short = title.length > 70 ? '${words.take(6).join(' ')}…' : title;
  return '"$short"${part.key.startsWith('part8.') ? ' (Part VIII)' : ''}';
}

final _partNumber = RegExp(r'^(?:Part )?([IVX]+)\.');

/// "Part II" for a field of it, "Part VIII" for a practice's, and the page
/// for a part the form doesn't number.
String partOnForm(PlanForm form, PlanFormField field) {
  if (field.item != null) return 'Part VIII';
  final title = form.parts
      .where((part) => part.key == field.part)
      .firstOrNull
      ?.title;
  final number = title == null ? null : _partNumber.firstMatch(title)?[1];
  return number == null ? 'page ${field.anchor?.page}' : 'Part $number';
}

/// The form's wording for a field, without its colon.
String labelOnForm(PlanFormField field) {
  final group = field.group;
  final label = _bare(field.label);
  return group == null ? label : '${_bare(group)}: $label';
}

String _bare(String text) => text.replaceAll(RegExp(r'[\s:.]+$'), '');

/// The plan's words and where they are: `Your plan says "500" at "Total
/// Acreage" (Part II).`
String writtenOnForm(PlanForm form, PlanFormField field, String asWritten) =>
    'Your plan ${field.kind == PlanFormFieldKind.box ? 'has' : 'says'} '
    '"$asWritten" at "${labelOnForm(field)}" (${partOnForm(form, field)}).';

/// Other words of the plan, under what they answer: `Location: north
/// pasture`; a ticked box's own wording; or only the words.
String otherWords(ReadWords words) {
  final field = words.field;
  final label = field == null ? words.label : labelOnForm(field);
  if (label == null || label.isEmpty) return words.text;
  return words.ticked ? label : '${_bare(label)}: ${words.text}';
}

/// An item's title as printed, without its colon.
String titleOnForm(PlanFormItem item) => _bare(item.title);
