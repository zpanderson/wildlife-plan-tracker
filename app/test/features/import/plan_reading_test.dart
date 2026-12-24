// S14-4: reading a landowner's plan on screen (plan-reading design 6.1;
// D94, D96; O95): the Attach step's card and file lines, "Read from your
// plan", "Use these", and the wizard's "From your plan". Every answer is
// invented.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/plan_reading_providers.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form_rows.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_scan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/word_fields.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/page_text_recognizer.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/reading/pdf_plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/scan_reader.dart';
import 'package:wildlife_plan_tracker/features/import/plan_reading_screen.dart';

import '../../support/page_text_fakes.dart';
import '../../support/plan_answer_fixtures.dart'
    show planForm, planLists, readWord;
import '../../support/plan_pages/plan_page_layout.dart';
import '../../support/plan_pages/plan_page_pdf.dart';
import '../../support/plan_word_files.dart';
import '../../support/test_app.dart';

const _useThese = 'Use these';
const _notYet =
    "This kind of file can't be read yet. It's kept with your plan.";

/// Every PDF needs a password.
final class _LockedPdf implements PdfText {
  const _LockedPdf();

  @override
  Future<PdfTextRead> read(String path, {required int maxPages}) async =>
      const PdfTextNotRead(PdfNotReadReason.password);
}

/// Every PDF is pictures. The real reader finds that out in an isolate,
/// which a widget test doesn't run.
final class _ScannedPdfReader implements PlanReader {
  const _ScannedPdfReader();

  @override
  bool reads(PlanSourceFile file) => file.name.endsWith('.pdf');

  @override
  Future<PlanReading> read(PlanSourceFile file) async =>
      const PlanReading.notRead(PlanReadOutcome.scan);
}

/// Gives what the app's own reader said of each PDF: its isolate never
/// finishes under a widget test's clock.
final class _GivenPdfReader implements PlanReader {
  const _GivenPdfReader(this.readings);

  final Map<String, PlanReading> readings;

  @override
  bool reads(PlanSourceFile file) => readings.containsKey(file.name);

  @override
  Future<PlanReading> read(PlanSourceFile file) async => readings[file.name]!;
}

final class _PagesPdf implements PdfPages {
  const _PagesPdf(this.pages);

  final int pages;

  @override
  Future<PdfPageCount> count(String path) async => PdfPagesCounted(pages);

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Gives each page's text only when [answer] says so.
class _WaitingRecognizer implements PageTextRecognizer {
  var asked = 0;
  Completer<PageTextResult>? _waiting;

  @override
  Future<PageTextResult> recognize(PagePicture picture) {
    asked++;
    return (_waiting = Completer()).future;
  }

  void answer([PageTextResult result = const PageTextRead([])]) =>
      _waiting!.complete(result);
}

void _tall(WidgetTester tester, {double height = 5200}) {
  tester.view.physicalSize = Size(800, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// "Home Ranch" as [fields] give it, with an empty draft and [files]
/// attached, at the Attach step.
Future<({TestApp app, Property property, PlanVersion draft})> _start({
  PropertyFields fields = const PropertyFields(name: 'Home Ranch'),
  List<OwnerFields> owners = const [],
  List<String> files = const ['Plan.docx'],
  PlanVersionsCompanion? draft,
  List<PracticeFields> practices = const [],
}) async {
  final app = TestApp();
  final property = await app.propertyService.save(
    fields: fields,
    owners: owners,
  );
  await app.setLastProperty(property.id);
  final version = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    version.id,
    draft ?? const PlanVersionsCompanion(importStep: Value(1)),
  );
  for (final practice in practices) {
    await app.plans.addPractice(version.id, practice);
  }
  if (files.isNotEmpty) {
    await app.importService.attachFiles(version.id, [
      for (final name in files) pickedFile(name),
    ]);
  }
  return (app: app, property: property, draft: version);
}

Future<void> _openWizard(
  WidgetTester tester,
  TestApp app,
  List<Override> overrides,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...app.overrides, ...overrides],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text('Continue'));
}

Future<void> _openReading(
  WidgetTester tester,
  TestApp app, [
  Map<String, String> filled = ranchPlan,
]) async {
  await _openWizard(tester, app, readsWordAs(filledPlanDocx(filled)));
  await tapVisible(tester, find.text('Review them'));
}

/// The tick of the row titled [title].
Finder _tick(String title) => find.widgetWithText(CheckboxListTile, title);

bool _ticked(WidgetTester tester, String title) =>
    tester.widget<CheckboxListTile>(_tick(title)).value!;

String? _helper(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: field(label), matching: find.byType(TextField)),
    )
    .decoration
    ?.helperText;

PracticeFields _burning({double? amount}) => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Prescribed burning',
  unit: PracticeUnit.acres,
  targetAmount: amount,
  catalogKey: 'prescribed_burning',
);

void main() {
  group('S14-4: the Attach step', () {
    testWidgets('S14-4: the card says what reading is for above the buttons, '
        'and on a tap what works', (tester) async {
      _tall(tester, height: 1600);
      final (:app, property: _, draft: _) = await _start(files: const []);
      await _openWizard(tester, app, const []);
      expect(find.text('What the app can read'), findsOneWidget);
      expect(
        find.text(
          "If your plan is on TPWD's form (PWD 885), the app can read it and "
          'fill in a draft for you to check. A Word file works best.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('reading-card-more')), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('reading-card'))).dy,
        lessThan(tester.getTopLeft(find.text('Choose documents')).dy),
      );

      await tapVisible(
        tester,
        find.byKey(const ValueKey('reading-card-toggle')),
      );
      expect(
        find.text(
          'Your county, acres, target species, activities and practices. '
          "Nothing is used until you've checked it.",
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Works best.'), findsOneWidget);
      expect(find.textContaining('Works for most answers.'), findsOneWidget);
      // S14-8: what a scan is worth, and what its reader sends (D98).
      expect(find.textContaining("Can't be read yet."), findsNothing);
      expect(
        find.text(
          'Basic. Short typed answers mostly come out right, long ones often '
          "don't. Every answer starts unticked, for you to check.",
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "Reading happens on your phone. It uses Google's text recognition, "
          'which sends Google usage statistics but never your plan.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S14-4: each file has its line; none stops Next', (
      tester,
    ) async {
      _tall(tester, height: 1600);
      final (:app, property: _, draft: _) = await _start(
        files: const ['Plan.docx', 'Plan.pdf', 'Page 1.jpg', 'Old.rtf'],
      );
      await _openWizard(tester, app, [
        ...readsWordAs(filledPlanDocx({'part2.total_acreage': '500'})),
        pdfTextProvider.overrideWithValue(const _LockedPdf()),
      ]);
      expect(find.text("TPWD's plan form: 1 answer found"), findsOneWidget);
      expect(
        find.textContaining('It may be damaged or need a password.'),
        findsOneWidget,
      );
      expect(find.text(_notYet), findsOneWidget);
      expect(find.text('A page photo'), findsOneWidget);
      expect(find.text('Review them'), findsOneWidget);
      await tapVisible(tester, find.text('Next'));
      expect(field('Plan start year'), findsOneWidget);
    });

    for (final (reason, line) in [
      (
        WordNotReadReason.password,
        "This file couldn't be read. It may be damaged or need a password. "
            "It's kept with your plan.",
      ),
      (WordNotReadReason.notWord, _notYet),
    ]) {
      testWidgets('S14-4: a file that can\'t be read (${reason.name}) says '
          'so, and Next works', (tester) async {
        _tall(tester, height: 1600);
        final (:app, property: _, draft: _) = await _start();
        await _openWizard(tester, app, [
          wordFieldsReaderProvider.overrideWithValue(
            (_) async => WordNotRead(reason),
          ),
        ]);
        expect(find.text(line), findsOneWidget);
        expect(find.text('Review them'), findsNothing);
        await tapVisible(tester, find.text('Next'));
        expect(field('Plan start year'), findsOneWidget);
        expect(find.textContaining('From your plan'), findsNothing);
      });
    }

    testWidgets('S14-4: while a file is still being read, Next works', (
      tester,
    ) async {
      _tall(tester, height: 1600);
      final (:app, property: _, draft: _) = await _start();
      await _openWizard(tester, app, [
        planFileReadingProvider.overrideWith(
          (ref, file) => Future.any(const []),
        ),
      ]);
      expect(find.text('Reading this file…'), findsOneWidget);
      await tapVisible(tester, find.text('Next'));
      expect(field('Plan start year'), findsOneWidget);
    });
  });

  group('S14-8: a scan', () {
    const readThis = 'Read this scan';
    const readPhoto = 'Read this photo';
    late TestApp opened;
    late PlanVersion draft;

    /// The Attach step with [files] and a scan reader that gives [answers],
    /// each page placed as [placed] says.
    Future<_WaitingRecognizer> open(
      WidgetTester tester,
      Future<ScannedPlanPage> Function(int page) placed, {
      List<String> files = const ['Page 1.jpg'],
    }) async {
      _tall(tester, height: 1600);
      final (:app, property: _, draft: version) = await _start(files: files);
      (opened, draft) = (app, version);
      final recognizer = _WaitingRecognizer();
      final pictures = FakePagePictures();
      await _openWizard(tester, app, [
        planReadersProvider.overrideWithValue(const [
          _ScannedPdfReader(),
          PhotoPlanReader(),
        ]),
        pdfPagesProvider.overrideWithValue(const _PagesPdf(3)),
        pdfPagePicturesProvider.overrideWithValue(pictures),
        photoPagePicturesProvider.overrideWithValue(pictures),
        pageTextRecognizerProvider.overrideWithValue(recognizer),
        scannedPagePlacerProvider.overrideWithValue(
          (_, _, _) => placed(recognizer.asked),
        ),
      ]);
      return recognizer;
    }

    final read = ScannedPlanPage(
      fields: {
        planForm.fieldByKey('part2.total_acreage')!.number: '500',
        planForm.fieldByKey('part2.high_fence.yes')!.number: 'X',
      },
      rows: (first: 0, last: 20),
    );
    const unclear = ScannedPlanPage(problem: PlanPageProblem.unclear);

    /// Answers for the next [count] pages.
    Future<void> give(
      WidgetTester tester,
      _WaitingRecognizer recognizer,
      int count,
    ) async {
      for (var i = 0; i < count; i++) {
        recognizer.answer();
        await tester.pumpAndSettle();
      }
    }

    List<String> named(int count) => [
      for (var n = 1; n <= count; n++) 'IMG_$n.jpg',
    ];

    /// Photo [n] of an invented plan: one row of the form each, the first
    /// three with an answer.
    ScannedPlanPage pageOf(int n) {
      if (n > 3) return ScannedPlanPage(rows: (first: 60 + n, last: 60 + n));
      final (key, answer) = const [
        ('part1.owner_name', 'Pat Example'),
        ('part2.total_acreage', '500'),
        ('part2.high_fence.yes', 'X'),
      ][n - 1];
      final field = planForm.fieldByKey(key)!;
      final row = planFormRows(planForm)
          .indexWhere((row) => row.fields.contains(field));
      return ScannedPlanPage(
        fields: {field.number: answer},
        rows: (first: row, last: row),
      );
    }

    testWidgets('S14-8: nothing reads it until the tap; then its answers '
        'start unticked', (tester) async {
      final recognizer = await open(tester, (_) async => read);
      expect(find.text('A page photo'), findsOneWidget);
      expect(recognizer.asked, 0);
      expect(find.text('Review them'), findsNothing);

      await tapVisible(tester, find.text(readPhoto));
      expect(recognizer.asked, 1);
      expect(find.text('Reading this page…'), findsOneWidget);
      recognizer.answer();
      await tester.pumpAndSettle();
      expect(find.text("TPWD's plan form: 2 answers found"), findsOneWidget);
      expect(find.text(readPhoto), findsNothing);

      await tapVisible(tester, find.text('Review them'));
      final ticks = tester.widgetList<CheckboxListTile>(
        find.byType(CheckboxListTile),
      );
      expect(ticks, isNotEmpty);
      expect(ticks.every((tick) => tick.value == false), isTrue);
      expect(
        find.textContaining('Read from a picture.'),
        findsAtLeastNWidgets(1),
      );
    });

    testWidgets('S14-8: a PDF of pictures shows its page, and Stop before '
        'one is read leaves it a scan', (tester) async {
      final recognizer = await open(
        tester,
        (_) async => read,
        files: const ['Plan.pdf'],
      );
      await tapVisible(tester, find.text(readThis));
      expect(find.text('Reading page 1 of 3…'), findsOneWidget);
      await tapVisible(tester, find.text('Stop'));
      recognizer.answer();
      await tester.pumpAndSettle();
      expect(find.text('A scan'), findsOneWidget);
      expect(recognizer.asked, 1);
      await tapVisible(tester, find.text(readThis));
      expect(find.text('Reading page 1 of 3…'), findsOneWidget);
      // Next works meanwhile.
      await tapVisible(tester, find.text('Next'));
      expect(field('Plan start year'), findsOneWidget);
    });

    testWidgets('S14-8: Stop on a PDF keeps the pages read, and only the '
        'others are read after it', (tester) async {
      final recognizer = await open(
        tester,
        (n) async => n == 1 ? unclear : pageOf(n > 2 ? n - 1 : n),
        files: const ['Plan.pdf'],
      );
      await tapVisible(tester, find.text(readThis));
      await give(tester, recognizer, 2);
      expect(find.text('Reading page 3 of 3…'), findsOneWidget);
      await tapVisible(tester, find.text('Stop'));
      recognizer.answer();
      await tester.pumpAndSettle();
      expect(recognizer.asked, 3);
      const stopped =
          "TPWD's plan form: 1 answer found\n"
          'Page 1 is too unclear to read. Retake it flat, in good light, '
          "filling the frame.\n1 page isn't read yet.";
      expect(find.text(stopped), findsOneWidget);
      await tapVisible(tester, find.text('Review 1 answer'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Next'), findsOneWidget);

      await tapVisible(tester, find.text('Read the other page'));
      expect(find.text('Reading page 3 of 3…'), findsOneWidget);
      await give(tester, recognizer, 1);
      expect(recognizer.asked, 4);
      expect(find.textContaining('read yet'), findsNothing);
      // The other page's answers are new.
      await tapVisible(tester, find.text('Review 2 answers'));
      expect(find.text('Total acres: 500'), findsOneWidget);
    });

    testWidgets('S14-8: the main button reads the scans and photos, one '
        'after the other, until they are stopped or gone on without', (
      tester,
    ) async {
      final recognizer = await open(
        tester,
        (n) async => pageOf(n),
        files: const ['Plan.pdf', 'IMG_1.jpg', 'IMG_2.jpg'],
      );
      Finder main(String label) => find.widgetWithText(FilledButton, label);
      expect(main(readThis), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Next'), findsOneWidget);
      expect(main('Next'), findsNothing);
      // The photos' own button is still there.
      expect(
        find.widgetWithText(TextButton, 'Read these 2 photos'),
        findsOneWidget,
      );
      await tapVisible(tester, main(readThis));
      await tapVisible(tester, find.text('Stop'));
      recognizer.answer();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, readThis), findsOneWidget);
      expect(main('Read these 2 photos'), findsOneWidget);

      await tapVisible(tester, find.widgetWithText(TextButton, 'Next'));
      await tapVisible(tester, find.text('Back'));
      expect(main('Next'), findsOneWidget);
      expect(
        find.widgetWithText(TextButton, 'Read these 2 photos'),
        findsOneWidget,
      );
      // One added since is asked about.
      await opened.importService.attachFiles(draft.id, [
        pickedFile('IMG_3.jpg'),
      ]);
      await tester.pumpAndSettle();
      expect(main('Read these 3 photos'), findsOneWidget);
    });

    testWidgets('S14-8: a page too unclear is named, on the step and in '
        '"From your plan"', (tester) async {
      final recognizer = await open(
        tester,
        (page) async => page == 3 ? unclear : read,
        files: const ['Plan.pdf'],
      );
      await tapVisible(tester, find.text(readThis));
      for (var page = 1; page <= 3; page++) {
        recognizer.answer();
        await tester.pumpAndSettle();
      }
      const text =
          'Page 3 is too unclear to read. Retake it flat, in good light, '
          'filling the frame.';
      expect(find.textContaining(text), findsOneWidget);
      await tapVisible(tester, find.text('Review them'));
      expect(find.text(text), findsOneWidget);
    });

    testWidgets('S14-8: a photo too unclear says so, and Next works', (
      tester,
    ) async {
      final recognizer = await open(tester, (_) async => unclear);
      await tapVisible(tester, find.text(readPhoto));
      recognizer.answer();
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This page is too unclear to read. Retake it flat, in good light, '
          'filling the frame.',
        ),
        findsOneWidget,
      );
      expect(find.text(readPhoto), findsNothing);
      await tapVisible(tester, find.text('Next'));
      expect(field('Plan start year'), findsOneWidget);
    });

    testWidgets('S14-8: ten photos are one tap, one line and one review', (
      tester,
    ) async {
      final recognizer = await open(
        tester,
        (n) async => pageOf(n),
        files: named(10),
      );
      expect(
        find.text('10 page photos. The app reads them together, in any order.'),
        findsOneWidget,
      );
      expect(find.text(readThis), findsNothing);
      expect(recognizer.asked, 0);

      await tapVisible(tester, find.text('Read these 10 photos'));
      expect(find.text('Reading photo 1 of 10…'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      await give(tester, recognizer, 9);
      expect(find.text('Reading photo 10 of 10…'), findsOneWidget);
      expect(find.text('Not read yet'), findsNothing);
      expect(find.textContaining('Review'), findsNothing);
      await give(tester, recognizer, 1);

      expect(find.text("TPWD's plan form: 3 answers found"), findsOneWidget);
      expect(find.text('Review them'), findsOneWidget);
      await tapVisible(tester, find.text('Review 3 answers'));
      expect(find.text('Owner: Pat Example'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Looked at once, for all of them.
      expect(find.text('Review 3 answers'), findsNothing);
      expect(recognizer.asked, 10);
    });

    testWidgets('S14-8: an unclear photo is named, and after a retake only '
        'the new one is read', (tester) async {
      final recognizer = await open(
        tester,
        (n) async => n == 2 ? unclear : pageOf(n == 4 ? 2 : n),
        files: named(3),
      );
      await tapVisible(tester, find.text('Read these 3 photos'));
      await give(tester, recognizer, 3);
      expect(
        find.textContaining(
          '"IMG_2.jpg" is too unclear to read. Retake it flat, in good '
          'light, filling the frame.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Too unclear to read. Replace it with a new photo.'),
        findsOneWidget,
      );
      expect(find.textContaining('more photo'), findsNothing);
      await tapVisible(tester, find.text('Review 2 answers'));
      await tester.pageBack();
      await tester.pumpAndSettle();

      final documents = await opened.planDocuments.documentsFor(draft.id);
      await opened.importService.replaceFile(
        draft.id,
        documents[1].id,
        pickedFile('IMG_4.jpg'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('too unclear'), findsNothing);
      expect(find.textContaining("1 photo isn't read yet."), findsOneWidget);
      expect(find.text('Not read yet'), findsOneWidget);
      await tapVisible(tester, find.text('Read 1 more photo'));
      expect(find.text('Reading photo 1 of 1…'), findsOneWidget);
      await give(tester, recognizer, 1);
      expect(recognizer.asked, 4);
      expect(find.text("TPWD's plan form: 3 answers found"), findsOneWidget);
      // There is something new to look at.
      expect(find.text('Review 3 answers'), findsOneWidget);
    });

    testWidgets('S14-8: stopping keeps the photos read so far, and a second '
        'photo joins the first', (tester) async {
      final recognizer = await open(
        tester,
        (n) async => pageOf(n > 2 ? n - 1 : n),
      );
      await tapVisible(tester, find.text(readPhoto));
      await give(tester, recognizer, 1);
      expect(find.text("TPWD's plan form: 1 answer found"), findsOneWidget);

      await opened.importService.attachFiles(draft.id, [
        pickedFile('IMG_2.jpg'),
        pickedFile('IMG_3.jpg'),
      ]);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Read 2 more photos'));
      await tapVisible(tester, find.text('Stop'));
      recognizer.answer();
      await tester.pumpAndSettle();
      expect(find.textContaining("2 photos aren't read yet."), findsOneWidget);
      expect(find.text('Review them'), findsOneWidget);

      await tapVisible(tester, find.text('Read 2 more photos'));
      await give(tester, recognizer, 2);
      expect(recognizer.asked, 4);
      expect(find.text("TPWD's plan form: 3 answers found"), findsOneWidget);
    });

    test('S14-8: a photo that can\'t be placed isn\'t read again', () {
      const photo = (name: 'IMG_1.jpg', key: null);
      List<PlanFileRef> waiting(PlanPageProblem problem) =>
          PhotoPages(pages: {photo: ScannedPlanPage(problem: problem)})
              .waiting([photo]);
      expect(waiting(PlanPageProblem.unsure), isEmpty);
      expect(waiting(PlanPageProblem.failed), [photo]);
    });

    testWidgets('S14-8: a PDF from a scanner offers to be read, however it '
        'stores its pages', (tester) async {
      final readings = await tester.runAsync(() async {
        final folder = Directory.systemTemp.createTempSync('scanned');
        final pages = layOutPlan(planForm, {
          'part1.owner_name': 'Pat Example',
        }, PlanPageFonts.fromFiles());
        final reader = PdfPlanReader(
          form: () async => planForm,
          lists: () async => planLists,
          today: () => DateTime(2026, 12, 24),
          text: PdfiumPdfPages(cacheFolder: () async => folder),
        );
        final readings = <String, PlanReading>{};
        for (final as in ScannedAs.values) {
          final name = '${as.name}.pdf';
          final file = File('${folder.path}/$name')
            ..writeAsBytesSync(await planPagesPdf(pages, scannedAs: as));
          readings[name] = await reader.read(
            PlanSourceFile(name: name, path: file.path),
          );
        }
        folder.deleteSync(recursive: true);
        return readings;
      });
      _tall(tester, height: 2400);
      final (:app, property: _, draft: _) = await _start(
        files: [...readings!.keys],
      );
      await _openWizard(tester, app, [
        planReadersProvider.overrideWithValue([_GivenPdfReader(readings)]),
      ]);
      expect(find.text('A scan'), findsNWidgets(ScannedAs.values.length));
      expect(find.text(readThis), findsNWidgets(ScannedAs.values.length));
    });

    testWidgets('S14-8: when the recognizer fails, it can be tried again', (
      tester,
    ) async {
      final recognizer = await open(tester, (_) async => read);
      await tapVisible(tester, find.text(readPhoto));
      recognizer.answer(const PageTextNotRead('busy'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining("This file couldn't be read."),
        findsOneWidget,
      );
      await tapVisible(tester, find.text(readPhoto));
      recognizer.answer();
      await tester.pumpAndSettle();
      expect(find.text("TPWD's plan form: 2 answers found"), findsOneWidget);
    });
  });

  group('S14-4: answers nobody has looked at', () {
    FilledButton filled(WidgetTester tester, String label) =>
        tester.widget(find.widgetWithText(FilledButton, label));
    final review = 'Review ${ranchPlan.length} answers';

    testWidgets('S14-4: the main button reviews them, with Next beside it; '
        'after a look it is Next again, and stays so', (tester) async {
      _tall(tester, height: 1600);
      final (:app, property: _, draft: _) = await _start();
      final overrides = readsWordAs(filledPlanDocx(ranchPlan));
      await _openWizard(tester, app, overrides);
      expect(filled(tester, review).onPressed, isNotNull);
      expect(find.widgetWithText(TextButton, 'Next'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Next'), findsNothing);

      await tapVisible(tester, find.text(review));
      expect(find.byType(PlanReadingScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text(review), findsNothing);
      expect(filled(tester, 'Next').onPressed, isNotNull);
      // The answers can still be looked at again.
      expect(find.text('Review them'), findsOneWidget);

      // And the next time the app is open.
      await tester.pumpWidget(const SizedBox());
      await _openWizard(tester, app, overrides);
      expect(find.text(review), findsNothing);
      expect(filled(tester, 'Next').onPressed, isNotNull);
    });

    testWidgets('S14-4: Next goes on without them', (tester) async {
      _tall(tester, height: 1600);
      final (:app, property: _, draft: _) = await _start();
      await _openWizard(tester, app, readsWordAs(filledPlanDocx(ranchPlan)));
      await tapVisible(tester, find.widgetWithText(TextButton, 'Next'));
      expect(field('Plan start year'), findsOneWidget);
    });

    testWidgets('S14-4: after "Use these" it is Next again', (tester) async {
      _tall(tester);
      final (:app, property: _, draft: _) = await _start();
      await _openWizard(tester, app, readsWordAs(filledPlanDocx(ranchPlan)));
      await tapVisible(tester, find.text(review));
      await tapVisible(tester, find.text(_useThese));
      await tapVisible(tester, find.text('Back'));
      expect(filled(tester, 'Next').onPressed, isNotNull);
      expect(find.text(review), findsNothing);
    });

    testWidgets('S14-4: with several files it is the first not looked at', (
      tester,
    ) async {
      _tall(tester, height: 1800);
      final (:app, property: _, draft: _) = await _start(
        files: const ['Blank.docx', 'One.docx', 'Photo.jpg', 'Two.docx'],
      );
      await _openWizard(tester, app, [
        planFileReadingProvider.overrideWith(
          (ref, file) async => switch (file.name) {
            'Blank.docx' => readWord(const {}),
            'One.docx' => readWord(const {'part2.total_acreage': '500'}),
            'Two.docx' => readWord(const {
              'part2.total_acreage': '600',
              'part5.census': 'X',
            }),
            _ => null,
          },
        ),
      ]);
      await tapVisible(tester, find.text('Review 1 answer'));
      expect(find.text('Total acres: 500'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Review 2 answers'));
      expect(find.text('Total acres: 600'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      // The photo between them comes after what is ready to look at.
      expect(filled(tester, 'Read this photo').onPressed, isNotNull);
    });

    testWidgets('S14-4: at 320 dp with 2.0x text both buttons are whole and '
        'at least 48 dp tall', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (:app, property: _, draft: _) = await _start();
      await _openWizard(tester, app, readsWordAs(filledPlanDocx(ranchPlan)));
      expect(tester.takeException(), isNull);
      for (final button in [
        find.widgetWithText(FilledButton, review),
        find.widgetWithText(TextButton, 'Next'),
      ]) {
        final place = tester.getRect(button);
        expect(place.left, greaterThanOrEqualTo(0));
        expect(place.right, lessThanOrEqualTo(320));
        expect(place.bottom, lessThanOrEqualTo(640));
        expect(place.height, greaterThanOrEqualTo(48));
      }
    });
  });

  group('S14-4: "From your plan", the screen', () {
    testWidgets('S14-4: every value has the plan\'s words and where they '
        'are; exact ones start ticked, the rest say why not', (tester) async {
      _tall(tester);
      final (:app, property: _, draft: _) = await _start();
      await _openReading(tester, app);

      for (final heading in [
        'Property',
        'Activities',
        'Practices',
        'Property details',
      ]) {
        expect(find.text(heading), findsOneWidget, reason: heading);
      }
      expect(_ticked(tester, 'Total acres: 500'), isTrue);
      expect(
        find.text('Your plan says "500" at "Total Acreage" (Part II).'),
        findsOneWidget,
      );
      expect(_ticked(tester, 'Prescribed burning'), isTrue);
      expect(_ticked(tester, 'Target: 40 acres'), isTrue);
      expect(find.textContaining('January, after a rain'), findsOneWidget);
      expect(find.textContaining('North pasture'), findsOneWidget);
      // "about 60" is shown with why it isn't used, and has no tick.
      expect(find.text('Target: enter it yourself'), findsOneWidget);
      expect(_tick('Target: enter it yourself'), findsNothing);
      expect(find.textContaining('says "about 60"'), findsOneWidget);
      expect(find.text("This isn't only a number."), findsOneWidget);
    });

    testWidgets('S14-4: nothing is saved before "Use these", and leaving '
        'saves nothing', (tester) async {
      _tall(tester);
      final (:app, :property, :draft) = await _start();
      await _openReading(tester, app);
      await tapVisible(tester, _tick('Total acres: 500'));
      await tapVisible(tester, _tick('Total acres: 500'));
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Review them'), findsOneWidget);
      expect((await app.properties.getById(property.id))!.totalAcres, isNull);
      final after = (await app.plans.getVersion(draft.id))!;
      expect(after.startYear, isNull);
      expect(after.activities, isEmpty);
      expect(await app.plans.getPractices(draft.id), isEmpty);
    });

    testWidgets('S14-4: a practice with choices asks, and is saved as the '
        'one picked', (tester) async {
      _tall(tester);
      final (:app, property: _, :draft) = await _start();
      await _openReading(tester, app);
      expect(find.text('Which practice is this?'), findsOneWidget);
      final radios = tester
          .widgetList<RadioListTile<String>>(find.byType(RadioListTile<String>))
          .toList();
      expect(radios, hasLength(3));
      final group = find.byType(RadioGroup<String>);
      expect(tester.widget<RadioGroup<String>>(group).groupValue, isNull);

      await tapVisible(tester, find.byWidget(radios.first));
      expect(
        tester.widget<RadioGroup<String>>(group).groupValue,
        radios.first.value,
      );
      await tapVisible(tester, find.text(_useThese));
      expect(
        [for (final p in await app.plans.getPractices(draft.id)) p.catalogKey],
        unorderedEquals([
          'prescribed_burning',
          'brush_management',
          'spotlight_counts',
          radios.first.value,
        ]),
      );
    });

    testWidgets('S14-4: practices whose activity isn\'t chosen ask for it '
        'before anything is saved', (tester) async {
      _tall(tester);
      final (:app, property: _, :draft) = await _start();
      await _openReading(tester, app);
      await tapVisible(tester, _tick(Activity.habitatControl.label));
      await tapVisible(tester, find.text(_useThese));

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining(Activity.habitatControl.label),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanReadingScreen), findsOneWidget);
      expect(await app.plans.getPractices(draft.id), isEmpty);

      await tapVisible(tester, find.text(_useThese));
      await tester.tap(find.text('Add and use'));
      await tester.pumpAndSettle();
      expect(await app.plans.getPractices(draft.id), hasLength(3));
      expect(
        (await app.plans.getVersion(draft.id))!.activities,
        contains(Activity.habitatControl),
      );
      // And they outlive the Activities step's own save.
      await tester.enterText(field('Wildlife acres'), '300');
      await tapVisible(tester, find.text('Next'));
      await tapVisible(tester, find.text('Next'));
      expect(await app.plans.getPractices(draft.id), hasLength(3));
    });

    testWidgets('S14-4: a value the steps would refuse is stopped here with '
        'their words, and nothing is saved', (tester) async {
      _tall(tester);
      final (:app, :property, :draft) = await _start(
        fields: const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 900,
          wildlifeAcres: 700,
        ),
      );
      await _openReading(tester, app);
      expect(find.textContaining('You have 900 acres.'), findsOneWidget);
      expect(_ticked(tester, 'Total acres: 500'), isFalse);
      await tapVisible(tester, _tick('Total acres: 500'));
      await tapVisible(tester, find.text(_useThese));
      expect(
        find.textContaining("Wildlife acres can't be more than total acres."),
        findsOneWidget,
      );
      expect((await app.properties.getById(property.id))!.totalAcres, 900);
      expect((await app.plans.getVersion(draft.id))!.startYear, isNull);

      await tapVisible(tester, _tick('Total acres: 500'));
      await tapVisible(tester, find.text(_useThese));
      expect(find.byType(PlanReadingScreen), findsNothing);
      expect((await app.properties.getById(property.id))!.totalAcres, 900);
    });

    testWidgets('S14-4: a half-finished draft read again keeps everything '
        'typed, and shows the difference', (tester) async {
      _tall(tester);
      final (:app, :property, :draft) = await _start(
        fields: const PropertyFields(
          name: 'Home Ranch',
          county: 'Burnet County',
          countyFips: '48053',
          totalAcres: 800,
          legalDescription: 'My own words',
        ),
        owners: const [OwnerFields(name: 'Jane Doe', phone: '555')],
        draft: const PlanVersionsCompanion(
          importStep: Value(1),
          startYear: Value(2026),
          targetSpecies: Value(['Quail']),
          activities: Value([Activity.habitatControl]),
        ),
        practices: [_burning(amount: 25)],
      );
      await _openReading(tester, app);
      expect(
        find.text(
          "You have My own words. Tick this to use the plan's instead.",
        ),
        findsOneWidget,
      );
      expect(find.textContaining('You have 25 acres.'), findsOneWidget);
      // Only what was empty is ticked.
      await tapVisible(tester, find.text(_useThese));

      final after = (await app.properties.getById(property.id))!;
      expect(
        (after.countyFips, after.totalAcres, after.legalDescription),
        ('48053', 800, 'My own words'),
      );
      expect(after.ecoregionKey, 'edwards_plateau');
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect((owner.name, owner.phone), ('Jane Doe', '555'));
      final version = (await app.plans.getVersion(draft.id))!;
      expect(version.startYear, 2026);
      expect(version.targetSpecies, ['Quail']);
      expect(version.activities, [Activity.habitatControl]);
      final practice = (await app.plans.getPractices(draft.id)).single;
      expect(practice.targetAmount, 25);
    });

    testWidgets('S14-4: a tick replaces what was typed, and only that', (
      tester,
    ) async {
      _tall(tester);
      final (:app, :property, :draft) = await _start(
        fields: const PropertyFields(name: 'Home Ranch', totalAcres: 800),
        draft: const PlanVersionsCompanion(
          importStep: Value(1),
          activities: Value([Activity.habitatControl]),
        ),
        practices: [_burning(amount: 25)],
      );
      await _openReading(tester, app);
      await tapVisible(tester, _tick('Target: 40 acres'));
      await tapVisible(tester, find.text(_useThese));
      expect((await app.properties.getById(property.id))!.totalAcres, 800);
      final practice = (await app.plans.getPractices(draft.id)).single;
      expect(practice.targetAmount, 40);
    });
  });

  testWidgets('S14-4: "From your plan" shows while a field is the plan\'s, '
      'and goes when it is changed', (tester) async {
    _tall(tester, height: 2600);
    final (:app, property: _, draft: _) = await _start();
    await _openReading(tester, app);
    await tapVisible(tester, find.text(_useThese));

    expect(_helper(tester, 'Total acres'), startsWith('From your plan'));
    expect(_helper(tester, 'Plan start year'), 'From your plan');
    expect(_helper(tester, 'Wildlife acres') ?? '', isNot(contains('From')));
    await tester.enterText(field('Plan start year'), '2028');
    await tester.pumpAndSettle();
    expect(_helper(tester, 'Plan start year'), isNull);
    await tester.enterText(field('Plan start year'), '2027');
    await tester.pumpAndSettle();
    expect(_helper(tester, 'Plan start year'), 'From your plan');
  });

  testWidgets('S14-4: from attaching a Word form to the finished plan', (
    tester,
  ) async {
    _tall(tester);
    final (:app, :property, :draft) = await _start(files: const []);
    final Uint8List bytes = filledPlanDocx(ranchPlan);
    await _openWizard(tester, app, readsWordAs(bytes));
    app.picker.next = pickedFile('My plan.docx');
    await tapVisible(tester, find.text('Choose documents'));
    expect(
      find.text("TPWD's plan form: ${ranchPlan.length} answers found"),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Review them'));
    await tapVisible(tester, find.text(_useThese));

    // The Property step, filled in; the form doesn't give this one.
    await tester.enterText(field('Wildlife acres'), '300');
    await tapVisible(tester, find.text('Next'));
    expect(find.text('From your plan'), findsWidgets);
    await tapVisible(tester, find.text('Next'));
    expect(find.text('Prescribed burning'), findsOneWidget);
    expect(find.textContaining('From your plan'), findsWidgets);

    // The editor shows the form's words beside the amount and the months.
    await tapVisible(tester, find.text('Prescribed burning'));
    expect(find.byKey(const ValueKey('plan-words-amount')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('plan-words-months')),
        matching: find.textContaining('January, after a rain'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Next'));
    await tapVisible(tester, find.text('Save plan'));

    final plan = (await app.plans.getVersion(draft.id))!;
    expect(plan.status, PlanVersionStatus.active);
    expect((plan.startYear, plan.endYear), (2027, 2031));
    expect(plan.targetSpecies, ['Deer', 'Turkey']);
    expect(await app.plans.getPractices(draft.id), hasLength(3));
    final saved = (await app.properties.getById(property.id))!;
    expect((saved.totalAcres, saved.wildlifeAcres), (500, 300));
    expect(saved.legalDescription, 'Abstract 1, Survey 2');
    expect(saved.owners, ['Pat Sample']);
    expect(saved.accountNumbers, ['R12345']);
  });
}
