// QA of Sprint 14, round 3 (S14-7, S14-8): scans and page photos on the
// Attach step (features/import/file_reading.dart), with what ML Kit read on
// the emulator. Every answer is invented.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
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
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_scan_answers.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/page_text_recognizer.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/reading/plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/scan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/word_plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/word_fields_reader.dart';
import 'package:wildlife_plan_tracker/features/import/plan_reading_screen.dart';

import '../../support/page_text_fakes.dart';
import '../../support/pdf_page_fakes.dart';
import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_edit_helpers.dart' show openEditWizard;
import '../../support/plan_pages/plan_page_layout.dart';
import '../../support/plan_pages/scan_fixtures.dart';
import '../../support/plan_word_files.dart';
import '../../support/test_app.dart';

const _notice =
    "Reading happens on your phone. It uses Google's text recognition, which "
    'sends Google usage statistics but never your plan.';

/// Every PDF is pictures.
final class _ScannedPdf implements PlanReader {
  const _ScannedPdf();

  @override
  bool reads(PlanSourceFile file) => file.name.endsWith('.pdf');

  @override
  Future<PlanReading> read(PlanSourceFile file) async =>
      const PlanReading.notRead(PlanReadOutcome.scan);
}

/// Gives each page only when [next] is called.
final class _Recognizer implements PageTextRecognizer {
  var asked = 0;
  Completer<PageTextResult>? _waiting;

  bool get isBusy => _waiting != null;

  @override
  Future<PageTextResult> recognize(_) {
    asked++;
    return (_waiting = Completer()).future;
  }

  void next() {
    final waiting = _waiting!;
    _waiting = null;
    waiting.complete(const PageTextRead([]));
  }
}

const _unclear = ScannedPlanPage(problem: PlanPageProblem.unclear);
const _otherForm = ScannedPlanPage(problem: PlanPageProblem.notTheForm);

void main() {
  /// Seed 801's ten pages as the reader has them, page 1 first.
  final plan = <ScannedPlanPage>[];
  late final ScannedPlanPage tilted3;

  setUpAll(() async {
    // The test font's letters are square, so far wider than a phone's.
    final phone = FontLoader('Roboto');
    for (final face in ['Regular', 'Bold']) {
      final bytes = File('assets/fonts/LiberationSans-$face.ttf')
          .readAsBytesSync();
      phone.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await phone.load();
    final fonts = PlanPageFonts.fromFiles();
    for (var n = 1; n <= 10; n++) {
      plan.add(await readRecording(scanRecording(tunedSeed, n), fonts));
    }
    tilted3 = await readRecording(
      scanRecordings.firstWhere(
        (r) =>
            r.page.answers.seed == tunedSeed &&
            r.page.number == 3 &&
            r.page.tilt != 0,
      ),
      fonts,
    );
  });

  late TestApp app;
  late Property property;
  late PlanVersion draft;
  late _Recognizer recognizer;

  /// The Attach step with [files]; the pages read are [pages], in order.
  Future<void> open(
    WidgetTester tester,
    List<String> files,
    List<ScannedPlanPage> pages, {
    Map<String, String>? word,
    PropertyFields fields = const PropertyFields(name: 'Home Ranch'),
    List<OwnerFields> owners = const [],
    PlanVersionsCompanion held = const PlanVersionsCompanion(
      importStep: Value(1),
    ),
    List<PracticeFields> practices = const [],
    Size screen = const Size(800, 9000),
    bool saved = false,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    app = TestApp();
    property = await app.propertyService.save(fields: fields, owners: owners);
    await app.setLastProperty(property.id);
    draft = await app.plans.getOrCreateDraft(property.id);
    await app.plans.updateDraft(draft.id, held);
    for (final practice in practices) {
      await app.plans.addPractice(draft.id, practice);
    }
    await app.importService.attachFiles(draft.id, [
      for (final name in files) pickedFile(name),
    ]);
    if (saved) await app.plans.activateDraft(draft.id);
    recognizer = _Recognizer();
    final pictures = FakePagePictures();
    final wordBytes = word == null ? null : filledPlanDocx(word);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          planReadersProvider.overrideWithValue([
            if (wordBytes != null)
              WordPlanReader(
                form: () async => planForm,
                lists: () async => planLists,
                today: () => DateTime(2026, 11, 28),
                readFile: (_) async => readWordBytes(wordBytes),
              ),
            const _ScannedPdf(),
            const PhotoPlanReader(),
          ]),
          pdfPagesProvider.overrideWithValue(_AnyPdf(pages.length)),
          pdfPagePicturesProvider.overrideWithValue(pictures),
          photoPagePicturesProvider.overrideWithValue(pictures),
          pageTextRecognizerProvider.overrideWithValue(recognizer),
          scannedPagePlacerProvider.overrideWithValue(
            (_, _, _) async => pages[recognizer.asked - 1],
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (saved) {
      await openEditWizard(tester);
    } else {
      await tapVisible(tester, find.text('Continue'));
    }
  }

  Future<void> next(WidgetTester tester, [int count = 1]) async {
    for (var i = 0; i < count; i++) {
      recognizer.next();
      await tester.pumpAndSettle();
    }
  }

  /// Every value, activity and practice on "From your plan".
  List<String> listed(WidgetTester tester) => [
    for (final tick in tester.widgetList<CheckboxListTile>(
      find.byType(CheckboxListTile),
    ))
      (tick.title! as Text).data!,
  ];

  void expectNothingChosen(WidgetTester tester) {
    expect(find.byType(CheckboxListTile), findsWidgets);
    for (final tick in tester.widgetList<CheckboxListTile>(
      find.byType(CheckboxListTile),
    )) {
      expect(tick.value, isFalse, reason: (tick.title! as Text).data);
    }
    for (final group in tester.widgetList<RadioGroup<String>>(
      find.byType(RadioGroup<String>),
    )) {
      expect(group.groupValue, isNull);
    }
  }

  Finder useThese() => find.descendant(
    of: find.byKey(const ValueKey('use-plan')),
    matching: find.byType(FilledButton),
    matchRoot: true,
  );

  testWidgets('QA S14-8, round 3: ten photos in order, and the same mixed '
      'up with a page twice, one unclear and one of another form, give the '
      'same answers, none ticked, from either button', (tester) async {
    await open(tester, [for (var n = 1; n <= 10; n++) 'IMG_$n.jpg'], plan);
    await tapVisible(tester, find.text('Read these 10 photos'));
    await next(tester, 10);
    await tapVisible(tester, find.text('Review them'));
    expectNothingChosen(tester);
    final inOrder = listed(tester);
    expect(inOrder.length, greaterThan(20));

    await tester.pumpWidget(const SizedBox());
    final mixed = [
      plan[6],
      _unclear,
      plan[2],
      plan[9],
      plan[0],
      _otherForm,
      plan[4],
      tilted3,
      plan[8],
      plan[1],
      plan[7],
      plan[3],
      plan[5],
    ];
    await open(tester, [for (var n = 1; n <= 13; n++) 'IMG_$n.jpg'], mixed);
    await tapVisible(tester, find.text('Read these 13 photos'));
    await next(tester, 13);
    expect(find.textContaining('answers found'), findsOneWidget);
    expect(find.text('Review them'), findsOneWidget);
    expect(find.textContaining('"IMG_2.jpg" is too unclear'), findsOneWidget);
    expect(find.textContaining('"IMG_6.jpg" doesn\'t look'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('review-answers')));
    expectNothingChosen(tester);
    expect(listed(tester), unorderedEquals(inOrder));
  });

  testWidgets('QA S14-8, round 3: "Use these" does nothing without a tick, '
      'and with one changes only that', (tester) async {
    await open(
      tester,
      ['Plan.pdf'],
      plan,
      fields: const PropertyFields(
        name: 'Home Ranch',
        totalAcres: 9999,
        legalDescription: 'My own words',
      ),
      owners: const [OwnerFields(name: 'Jane Doe', phone: '555')],
      held: const PlanVersionsCompanion(
        importStep: Value(1),
        startYear: Value(2026),
        targetSpecies: Value(['Quail']),
        activities: Value([Activity.census]),
      ),
      practices: [practiceFields('Count quail', Activity.census, target: 2)],
    );
    await tapVisible(tester, find.text('Read this scan'));
    await next(tester, 10);
    await tapVisible(tester, find.text('Review them'));
    expectNothingChosen(tester);
    expect(tester.widget<FilledButton>(useThese()).onPressed, isNull);

    final turkey = find.text('Target species: Turkey');
    expect(turkey, findsOneWidget);
    await tapVisible(tester, turkey);
    await tapVisible(tester, find.text('Use these'));
    final after = (await app.properties.getById(property.id))!;
    expect(after.totalAcres, 9999);
    expect(after.legalDescription, 'My own words');
    final owner = (await app.owners.getForProperty(property.id)).single;
    expect((owner.name, owner.phone), ('Jane Doe', '555'));
    final version = (await app.plans.getVersion(draft.id))!;
    expect(version.startYear, 2026);
    expect(version.targetSpecies, ['Quail', 'Turkey']);
    expect(version.activities, [Activity.census]);
    expect(await app.plans.getPractices(draft.id), hasLength(1));
  });

  testWidgets('QA S14-8, round 3: photos removed, replaced and added while '
      'they are read, and leaving and coming back', (tester) async {
    await open(
      tester,
      ['A.jpg', 'B.jpg', 'C.jpg'],
      [plan[0], plan[1], plan[2], plan[3], plan[4]],
    );
    await tapVisible(tester, find.text('Read these 3 photos'));
    // The one being read goes, and the next is another file.
    await fileOption(tester, 'A.jpg', 'Remove');
    await tester.tap(find.text('Remove').last);
    await tester.pumpAndSettle();
    app.picker.next = pickedFile('D.jpg');
    await fileOption(tester, 'B.jpg', 'Replace');
    app.picker.next = pickedFile('E.jpg');
    await tapVisible(tester, find.text('Add page photos'));
    expect(tester.takeException(), isNull);

    // Out of the wizard and back in, with a page read meanwhile.
    await tapVisible(tester, find.text('Next'));
    await next(tester);
    await tapVisible(tester, find.text('Back'));
    while (recognizer.isBusy) {
      await next(tester);
    }
    expect(find.textContaining('Reading photo'), findsNothing);
    expect(find.textContaining("2 photos aren't read yet."), findsOneWidget);
    await tapVisible(tester, find.text('Read 2 more photos'));
    while (recognizer.isBusy) {
      await next(tester);
    }
    expect(find.textContaining('read yet'), findsNothing);
    expect(find.text("Couldn't be read"), findsNothing);
    expect(find.text('Review them'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA S14-8, round 3: a scanned PDF removed or replaced while it '
      'is read says nothing for the new one', (tester) async {
    await open(tester, ['Old.pdf'], [...plan, ...plan]);
    await tapVisible(tester, find.text('Read this scan'));
    app.picker.next = pickedFile('New.pdf');
    await fileOption(tester, 'Old.pdf', 'Replace');
    expect(find.text('A scan'), findsOneWidget);
    expect(find.text('Read this scan'), findsOneWidget);
    await next(tester, 3);
    expect(find.text('A scan'), findsOneWidget);
    await fileOption(tester, 'New.pdf', 'Remove');
    await tester.tap(find.text('Remove').last);
    await tester.pumpAndSettle();
    await next(tester);
    expect(find.text('What the app can read'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA S14-8, round 3: a Word file with the plan\'s photos: each '
      'has its review, and what Word gave stays', (tester) async {
    await open(
      tester,
      ['IMG_1.jpg', 'Plan.docx', 'IMG_2.jpg'],
      [plan[0], plan[1]],
      word: ranchPlan,
    );
    expect(recognizer.asked, 0);
    await tapVisible(tester, find.byKey(const ValueKey('review-answers')));
    await tapVisible(tester, find.text('Use these'));
    await tapVisible(tester, find.text('Back'));
    final before = (await app.properties.getById(property.id))!;
    expect(before.totalAcres, 500);

    await tapVisible(tester, find.text('Read these 2 photos'));
    await next(tester, 2);
    await tapVisible(tester, find.byKey(const ValueKey('review-answers')));
    expect(find.byType(PlanReadingScreen), findsOneWidget);
    expectNothingChosen(tester);
    expect(tester.widget<FilledButton>(useThese()).onPressed, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Next'), findsOneWidget);
    expect((await app.properties.getById(property.id))!.totalAcres, 500);
  });

  for (final files in [
    ['Plan.pdf'],
    ['IMG_1.jpg'],
    ['IMG_1.jpg', 'IMG_2.jpg'],
  ]) {
    testWidgets('QA S14-7 D14-4: with ${files.join(' and ')} attached, the '
        'Google notice is in view over the button that reads a scan', (
      tester,
    ) async {
      await open(tester, files, plan);
      final read = find.textContaining(RegExp('^Read th'));
      expect(find.text(_notice), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text(_notice)).dy,
        lessThanOrEqualTo(tester.getTopLeft(read).dy),
      );
      await tapVisible(tester, read);
      expect(recognizer.asked, 1);
    });
  }

  for (final (screen, textScale) in [
    (const Size(393, 851), 1.0),
    (const Size(320, 640), 2.0),
  ]) {
    for (final (what, files, label) in [
      ('one scan', ['Plan.pdf'], 'Read this scan'),
      ('one photo', ['IMG_1.jpg'], 'Read this photo'),
      (
        'ten photos',
        [for (var n = 1; n <= 10; n++) 'IMG_$n.jpg'],
        'Read these 10 photos',
      ),
      ('a photo added', ['IMG_1.jpg', 'IMG_2.jpg'], 'Read 1 more photo'),
    ]) {
      testWidgets('QA S14-7 D14-4, round 3: at ${screen.width.toInt()} dp and '
          '${textScale}x text, with $what, the whole notice and "$label" are '
          'on the screen together', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(tester, files, plan, screen: screen);
        if (label == 'Read 1 more photo') {
          await tapVisible(tester, find.text('Read these 2 photos'));
          await next(tester);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, 9000),
          );
          await tester.pumpAndSettle();
          await tapVisible(tester, find.text('Stop'));
          await next(tester);
        }
        // The main button, or after Stop the one under the files.
        final button = find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        expect(
          tester.widget(button),
          label == 'Read 1 more photo'
              ? isA<TextButton>()
              : isA<FilledButton>(),
        );
        // From the top, down until the button is just in.
        final list = find.byType(Scrollable).first;
        await tester.drag(list, const Offset(0, 9000));
        await tester.pumpAndSettle();
        final isInBar = find
            .descendant(of: list, matching: button)
            .evaluate()
            .isEmpty;
        // In the bar unless the text is large and the screen small.
        if (label != 'Read 1 more photo') expect(isInBar, textScale == 1);
        if (!isInBar) {
          await Scrollable.ensureVisible(tester.element(button), alignment: 1);
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final notice = tester.getRect(find.text(_notice));
        final read = tester.getRect(button);
        final view = isInBar ? Offset.zero & screen : tester.getRect(list);
        // There is room left for the files.
        expect(tester.getSize(list).height, greaterThan(screen.height * 0.4));
        expect(notice.bottom, lessThanOrEqualTo(read.top));
        expect(notice.top, greaterThanOrEqualTo(view.top));
        expect(read.bottom, lessThanOrEqualTo(view.bottom + 0.01));
        for (final place in [notice, read]) {
          expect(place.left, greaterThanOrEqualTo(0));
          expect(place.right, lessThanOrEqualTo(screen.width));
        }
        expect(read.height, greaterThanOrEqualTo(48));
        final asked = recognizer.asked;
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(recognizer.asked, asked + 1);
      });
    }
  }

  for (final (what, files, label, progress) in [
    (
      'ten photos',
      [for (var n = 1; n <= 10; n++) 'IMG_$n.jpg'],
      'Read these 10 photos',
      'Reading photo 1 of 10…',
    ),
    (
      'a scan under other files',
      [for (var n = 1; n <= 9; n++) 'Map $n.tiff', 'Plan.pdf'],
      'Read this scan',
      'Reading page 1 of 10…',
    ),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('QA S14-8 D14-6: at 320 dp and ${textScale}x text, reading '
          '$what brings the page being read and Stop into view, from either '
          'button', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(tester, files, plan, screen: const Size(320, 640));
        for (final button in [FilledButton, TextButton]) {
          final read = find.widgetWithText(button, label, skipOffstage: false);
          final list = find.byType(Scrollable).first;
          if (find
              .descendant(of: list, matching: read, skipOffstage: false)
              .evaluate()
              .isNotEmpty) {
            // No further than the button needs.
            await Scrollable.ensureVisible(tester.element(read), alignment: 1);
            await tester.pumpAndSettle();
          }
          await tester.tap(read);
          await tester.pumpAndSettle();
          expect(find.text(progress).hitTestable(), findsOneWidget);
          expect(find.text('Stop').hitTestable(), findsOneWidget);
          await tester.tap(find.text('Stop'));
          await next(tester);
        }
        expect(recognizer.asked, 2);
      });
    }
  }

  /// The step's main button is [main], every button in [reads] is there, no
  /// other reads anything, and each has the whole notice right above it.
  void expectStep(WidgetTester tester, String main, List<String> reads) {
    expect(find.widgetWithText(FilledButton, main), findsOneWidget);
    final buttons = find.ancestor(
      of: find.textContaining(RegExp('^Read (th|[0-9])')),
      matching: find.bySubtype<ButtonStyleButton>(),
    );
    expect([
      for (final button in tester.widgetList<ButtonStyleButton>(buttons))
        (button.child! as Text).data,
    ], unorderedEquals(reads));
    final notices = [
      for (final notice in find.text(_notice).evaluate())
        tester.getRect(find.byElementPredicate((e) => e == notice)),
    ];
    for (final button in buttons.evaluate()) {
      final place = tester.getRect(find.byElementPredicate((e) => e == button));
      expect(
        notices.where(
          (notice) =>
              notice.bottom <= place.top && place.top - notice.bottom < 24,
        ),
        hasLength(1),
        reason: '$main, $reads: $place, $notices',
      );
    }
  }

  testWidgets('QA S14-8, round 4: a scan and photos in Import plan: the main '
      'button after Stop, a review, Next and Back, with the notice over every '
      'button that reads', (tester) async {
    await open(
      tester,
      ['Plan.pdf', 'IMG_1.jpg', 'IMG_2.jpg'],
      [...plan, ...plan],
    );
    const photos = 'Read these 2 photos';
    expectStep(tester, 'Read this scan', ['Read this scan', photos]);
    await tapVisible(tester, find.text('Read this scan'));
    expectStep(tester, photos, [photos]);
    await next(tester, 4);
    await tapVisible(tester, find.text('Stop'));
    await next(tester);
    const others = 'Read the other 6 pages';
    final review = find.textContaining(RegExp(r'^Review \d+ answers$'));
    expect(review, findsOneWidget);
    await tapVisible(tester, review);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectStep(tester, photos, [others, photos]);

    // One photo read and one not.
    await tapVisible(tester, find.text(photos));
    await next(tester);
    await tapVisible(tester, find.text('Stop'));
    await next(tester);
    await tapVisible(tester, review);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectStep(tester, 'Next', [others, 'Read 1 more photo']);
    await tapVisible(tester, find.text('Next'));
    await tapVisible(tester, find.text('Back'));
    expectStep(tester, 'Next', [others, 'Read 1 more photo']);

    final asked = recognizer.asked;
    await tapVisible(tester, find.text(others));
    await next(tester, 6);
    expect(recognizer.asked, asked + 6);
    expect(review, findsOneWidget);
    expect(find.text(others), findsNothing);
    app.picker.next = pickedFile('IMG_3.jpg');
    await fileOption(tester, 'IMG_2.jpg', 'Replace');
    await tapVisible(tester, review);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectStep(tester, 'Read 1 more photo', ['Read 1 more photo']);
  });

  testWidgets('QA S14-8, round 4: a scan and photos in Edit plan: Next is the '
      'main button until one is replaced, with the notice over every button '
      'that reads', (tester) async {
    await open(
      tester,
      ['Plan.pdf', 'IMG_1.jpg', 'IMG_2.jpg'],
      [...plan, ...plan],
      held: const PlanVersionsCompanion(
        startYear: Value(2026),
        activities: Value([Activity.census]),
      ),
      practices: [practiceFields('Count quail', Activity.census, target: 2)],
      saved: true,
    );
    const photos = 'Read these 2 photos';
    expectStep(tester, 'Next', ['Read this scan', photos]);
    // A saved scan read from its link and stopped.
    await tapVisible(tester, find.text('Read this scan'));
    await next(tester, 9);
    await tapVisible(tester, find.text('Stop'));
    await next(tester);
    await tapVisible(tester, find.textContaining(RegExp(r'^Review \d')));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectStep(tester, 'Next', ['Read the other page', photos]);

    app.picker.next = pickedFile('IMG_3.jpg');
    await fileOption(tester, 'IMG_2.jpg', 'Replace');
    expectStep(tester, photos, ['Read the other page', photos]);
    await tapVisible(tester, find.text('Next'));
    await tapVisible(tester, find.text('Back'));
    expectStep(tester, 'Next', ['Read the other page', photos]);

    app.picker.next = pickedFile('New.pdf');
    await fileOption(tester, 'Plan.pdf', 'Replace');
    expectStep(tester, 'Read this scan', ['Read this scan', photos]);
    expect(tester.takeException(), isNull);
  });
}

final class _AnyPdf extends FakePdfPages {
  _AnyPdf(this.pages);

  final int pages;

  @override
  Future<PdfPageCount> count(String path) async =>
      PdfPagesCounted(pages > 10 ? 10 : pages);
}
