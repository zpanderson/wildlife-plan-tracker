// S06-5: core/app/report_providers.dart, the year's report for a property
// and a year, worked out again when its rows change (S06-8 AC7 relies on
// it). S06-21: the characters its evidence sections can't print. D07-7:
// the year's PDF built through the app's own wiring (reportBuilderProvider);
// S10-3 and S10-6: with what entries say about their work.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx_engine/pdfrx_engine.dart' as engine;
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/app_version.dart' show appVersion;
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_fonts_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/references_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/species_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_symbol_choice_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/report/build_failure_details.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/printable_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/display_copy_maker.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

import '../../support/census_helpers.dart' show CensusData;
import '../../support/food_plot_year.dart';
import '../../support/forms/form_fonts.dart';
import '../../support/report_build_seed.dart';
import '../../support/report_copy_fakes.dart' show HeaderJpegCopyMaker;
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

final form = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

/// Lets the database's write and the stream's events through.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  late TestApp app;
  late ProviderContainer container;
  late List<AsyncValue<YearReport?>> seen;

  Future<void> listen(
    String propertyId, {
    Future<FormDefinition> Function()? load,
  }) async {
    container = ProviderContainer(
      overrides: [
        ...app.overrides,
        formDefinitionProvider.overrideWith(
          (ref) => load?.call() ?? Future.value(form),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(
      yearReportProvider((propertyId: propertyId, year: 2026)),
      (_, next) => seen.add(next),
      fireImmediately: true,
    );
    await settle();
    // QA Sprint 7 round 7 (2026-12-17): the first report now also waits
    // for the species file, the references and five more tables (S07-13),
    // and with other files loading beside it 30 ms wasn't always enough
    // (the next line met the loading state once). Wait up to 5 s for the
    // first value or error; what each test checks is unchanged.
    for (var i = 0; i < 500 && (seen.isEmpty || seen.last.isLoading); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  setUp(() {
    app = TestApp();
    addTearDown(app.db.close);
    seen = [];
  });

  test("S06-5: the provider gives the year's report for the property and "
      'year, with today as the date built', () async {
    final property = await app.addProperty(
      'Home Ranch',
      owners: ['Pat Smith'],
      totalAcres: 640,
    );
    // Just after midnight on Jan 1, 2027, local time: in Sydney still Dec 31,
    // 2026 in UTC, so a UTC read would give the wrong date (observation 85).
    app.now = localMoment(2027, 1, 1, 0, 30);
    await listen(property.id);
    final report = seen.last.requireValue!;
    expect(report.year, 2026);
    expect(report.cover.propertyName, 'Home Ranch');
    expect(report.cover.owners, ['Pat Smith']);
    expect(report.cover.totalAcres, 640);
    expect(report.builtOn, DateTime.utc(2027));
    expect(report.builtOn, localDate(app.now));
    expect(report.sections, [ReportSection.form, ReportSection.cover]);
  });

  test('S06-5: it is worked out again when an answer, an owner or the '
      'property changes', () async {
    final property = await app.addProperty('Home Ranch');
    await listen(property.id);
    expect(seen.last.requireValue!.answers, isEmpty);

    await container
        .read(reportAnswerRepositoryProvider)
        .writeAnswer(
          form,
          propertyId: property.id,
          year: 2026,
          fieldKey: 'pwd888.part3.member',
          value: 'yes',
        );
    await settle();
    expect(
      seen.last.requireValue!.answers['pwd888.part3.member']!.value,
      'yes',
    );

    await app.seedOwners(property.id, const [OwnerFields(name: 'Lee Smith')]);
    await settle();
    expect(seen.last.requireValue!.cover.owners, ['Lee Smith']);

    await app.writer.softDelete(app.db.properties, property.id, (
      at: app.now,
      by: 'local:test-user',
    ));
    await settle();
    expect(seen.last, const AsyncData<YearReport?>(null));
  });

  test("S13-3: a change of the property's map icons works the report out "
      'again, with the pictures it now has', () async {
    final property = await app.addProperty('Home Ranch');
    await listen(property.id);
    expect(
      seen.last.requireValue!.symbolChoices.isChanged(MapSymbol.feeder),
      isFalse,
    );
    await MapSymbolChoiceRepository(
      app.db,
      clock: app.clock,
      currentUserId: () async => 'local:test-user',
    ).setPicture(property.id, MapSymbol.feeder, 'game-icons:boar');
    await settle();
    expect(
      seen.last.requireValue!.symbolChoices.pictureFor(MapSymbol.feeder).id,
      'game-icons:boar',
    );
  });

  group('S10-3: what entries say about their work', () {
    const crops = 'pwd888.food.food_plots.warm_season.crops';

    // The questions file is read from the asset bundle.
    setUp(TestWidgetsFlutterBinding.ensureInitialized);

    test('S10-3: an answer saved, changed and cleared works the report out '
        'again', () async {
      app.now = localMoment(2026, 12, 22, 9);
      final year = await seedFoodPlots(app);
      await listen(year.ranch.id);

      /// The line once it reads [text], or as it is after 3 seconds.
      Future<String> printed(String text) async {
        String now() => seen.last.requireValue!.filledForm[crops]!.value;
        for (var i = 0; i < 100 && now() != text; i++) {
          await settle();
        }
        return now();
      }

      expect(await printed(''), '');
      for (final (answer, line) in [
        ('Milo', 'Milo (2 acres, Apr 12)'),
        ('Milo, cowpeas', 'Milo, cowpeas (2 acres, Apr 12)'),
        ('', ''),
      ]) {
        await answerJob(app, year.warm.id, answer);
        expect(await printed(line), line);
      }
    });

    test("S10-3: a questions file that can't be read fills nothing, and "
        'the report still opens', () async {
      final app = TestApp(
        now: localMoment(2026, 12, 22, 9),
        workDetails: () => throw const FormatException('Broken questions'),
      );
      addTearDown(app.db.close);
      final year = await seedFoodPlots(app);
      await answerJob(app, year.warm.id, 'Milo');
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          formDefinitionProvider.overrideWith((ref) async => form),
        ],
      );
      addTearDown(container.dispose);
      final provider = yearReportProvider((
        propertyId: year.ranch.id,
        year: 2026,
      ));
      container.listen(provider, (_, _) {});
      final report = await container.read(provider.future);
      expect(report!.workDetails, isNull);
      expect(report.entryDetails[year.warm.id], {cropsKey: 'Milo'});
      expect(report.filledForm[crops]!.value, '');
      expect(report.filledForm.entriesToFinish, isEmpty);
    });
  });

  test("S06-5: it waits for the form's file, and a form that can't be "
      "loaded is the provider's error", () async {
    final property = await app.addProperty('Home Ranch');
    await listen(
      property.id,
      load: () => Future.error(const FormatException('Broken form')),
    );
    expect(seen.last.hasError, isTrue);
    expect(seen.last.error, isA<FormatException>());
  });

  group('QA S06-5 (round 2)', () {
    test('QA S06-5 (round 2): the report is worked out again when work is '
        'logged and when the entry is deleted', () async {
      final property = await app.addProperty('Home Ranch');
      await listen(property.id);
      expect(seen.last.requireValue!.work, isEmpty);

      final entry = await app.entries.add(
        EntryFields(
          propertyId: property.id,
          activity: Activity.supplementalFood,
          startDate: DateTime.utc(2026, 3, 14),
          endDate: DateTime.utc(2026, 3, 14),
          description: 'Filled the feeders',
        ),
      );
      await settle();
      expect(
        [for (final e in seen.last.requireValue!.workEntries) e.entry.id],
        [entry.id],
      );
      expect(seen.last.requireValue!.sections, contains(ReportSection.work));

      await app.entries.softDelete(entry.id);
      await settle();
      expect(seen.last.requireValue!.work, isEmpty);
      expect(
        seen.last.requireValue!.sections,
        isNot(contains(ReportSection.work)),
      );
    });
  });

  test('S06-15 AC8: PDFs go in with PDFium\'s reader, the app\'s, and not '
      'with NoPdfPages', () {
    final app = ProviderContainer();
    addTearDown(app.dispose);
    expect(app.read(pdfPagesProvider), isA<PdfiumPdfPages>());
    expect(app.read(pdfsGoInProvider), isTrue);
    final none = ProviderContainer(
      overrides: [pdfPagesProvider.overrideWithValue(const NoPdfPages())],
    );
    addTearDown(none.dispose);
    expect(none.read(pdfsGoInProvider), isFalse);
  });

  group("S06-21: the sections' characters that won't print", () {
    test('S06-21 AC4, AC5: the places follow a note that gains and loses '
        "an emoji, worked out without the form's pages", () async {
      final property = await app.addProperty('Home Ranch');
      final key = (propertyId: property.id, year: 2026);
      container = ProviderContainer(
        overrides: [
          ...app.overrides,
          formDefinitionProvider.overrideWith((ref) async => form),
          formFontsProvider.overrideWith((ref) async => bundledFormFonts()),
          // No page of the form is laid out to find them.
          yearFormPagesProvider.overrideWith(
            (ref, key) => throw StateError('The form was laid out'),
          ),
        ],
      );
      addTearDown(container.dispose);
      final places = <List<UnprintablePlace>>[];
      container.listen(
        yearSectionsUnprintableProvider(key),
        (_, next) => places.add(next),
        fireImmediately: true,
      );

      /// Settles until [ok] holds of the latest places, for 3 seconds at
      /// most: the report is read and worked out again off this test's
      /// turn.
      Future<void> until(bool Function(List<UnprintablePlace>) ok) async {
        for (var i = 0; i < 100; i++) {
          if (places.isNotEmpty && ok(places.last)) return;
          await settle();
        }
      }

      await container.read(formFontsProvider.future);
      await until((p) => true);
      expect(places.last, isEmpty);

      EntryFields fields(String notes) => EntryFields(
        propertyId: property.id,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 2, 3),
        description: 'Spotlight count',
        notes: notes,
      );
      final entry = await app.entries.add(fields('Counted 12 \u{1F98C}'));
      await until((p) => p.isNotEmpty);
      expect(places.last, [
        (character: '\u{1F98C}', where: 'Work by activity, Feb 3, 2026'),
      ]);

      await app.entries.update(entry.id, fields('Counted 12 deer'));
      await until((p) => p.isEmpty);
      expect(places.last, isEmpty);
    });
  });

  // QA Sprint 6 round 9 (2026-12-11): S06-22 AC3's provider. A failed read
  // is the list's error and is not read again on its own (`retry:
  // noRetry`, as the app's other watched rows, D01-1); the next value of
  // the rows' stream brings the list back.
  group('QA S06-22 AC3 (round 9): builtReportsProvider after a failed '
      'read', () {
    test('QA S06-22 AC3 (round 9): a failed read is the error, read once '
        '(no retry), and the next rows replace it', () async {
      final rows = StreamController<List<ListedReport>>();
      addTearDown(rows.close);
      final repository = _CountingReportRepository(app, rows.stream);
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          reportRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final seen = <AsyncValue<List<ListedReport>>>[];
      container.listen(
        builtReportsProvider((propertyId: 'p1', year: 2026)),
        (_, next) => seen.add(next),
        fireImmediately: true,
      );
      // An exception, as drift's own (`SqliteException`): Riverpod's default
      // retry passes over an `Error`, so a `StateError` couldn't tell.
      rows.addError(const FileSystemException('QA: the database failed'));
      // Riverpod's default retry would read again after 200 ms, then more.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(repository.reads, 1);
      expect(seen.last.hasError, isTrue);
      expect(seen.last.isLoading, isFalse);

      rows.add(const []);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(seen.last.hasError, isFalse);
      expect(seen.last.value, isEmpty);
      expect(repository.reads, 1);
    });
  });

  group('D07-7, S10-6: the build as the app wires it '
      '(reportBuilderProvider)', () {
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    late Directory tmp;
    late Directory docs;
    late Directory cache;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      // The file's own setUp opened TestApp's database too.
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      tmp = Directory.systemTemp.createTempSync('d07_7_');
      docs = Directory(p.join(tmp.path, 'app_flutter'))..createSync();
      cache = Directory(p.join(tmp.path, 'cache'))..createSync();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            pathProvider,
            (call) async => switch (call.method) {
              'getApplicationDocumentsDirectory' => docs.path,
              'getTemporaryDirectory' => cache.path,
              _ => null,
            },
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProvider, null);
      tmp.deleteSync(recursive: true);
    });

    test("D07-7: the app's own build (the bundled form, fonts, logo, "
        'catalog, species and references read through rootBundle; '
        'path_provider\'s folders; the pdf renderer in its spawned isolate; '
        'PDFium counting and putting in the attached PDF) builds an owner\'s '
        'year with a plan, entries, a spotlight count, a photo and an '
        'attached 2-page PDF; the kept file opens with its pages', () async {
      final census = CensusData();
      addTearDown(census.db.close);
      final year = await seedOwnerYear(
        census,
        LocalFileStore(() async => docs),
      );
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(census.db),
          // Android's codec isn't on the host: a copy maker that writes
          // JPEG headers stands in, so the render embeds a real copy.
          displayCopyMakerProvider.overrideWithValue(HeaderJpegCopyMaker()),
        ],
      );
      addTearDown(container.dispose);

      final request = ReportBuildRequest(
        propertyId: year.propertyId,
        year: 2026,
        form: await container.read(formDefinitionProvider.future),
        fonts: await container.read(formFontsProvider.future),
        today: DateTime.utc(2026, 9, 15),
        catalog: await container.read(catalogProvider.future),
        counties: await container.read(countyDirectoryProvider.future),
        species: await container.read(speciesCatalogProvider.future),
        references: await container.read(referencesProvider.future),
        workDetails: await container.read(workDetailsProvider.future),
      );
      final outcome = await container
          .read(reportBuilderProvider)
          .start(request)
          .outcome;
      expect(
        outcome,
        isA<ReportBuilt>(),
        reason: switch (outcome) {
          ReportBuildFailed() => buildFailureDetails(
            appVersion: appVersion,
            step: outcome.step?.name,
            timedOut: outcome.timedOut,
            error: '${outcome.error}',
            stackTrace: outcome.stackTrace,
          ),
          _ => '$outcome',
        },
      );
      final built = (outcome as ReportBuilt).report.row;
      expect(built.sections, contains('census'));
      expect(built.sections, contains('photos'));
      expect(built.sections, contains('documents'));

      final path = p.join(
        docs.path,
        'reports',
        year.propertyId,
        '${built.id}.pdf',
      );
      final bytes = File(path).readAsBytesSync();
      expect(built.sizeBytes, bytes.length);
      // The photo's report copy went in as a JPEG.
      expect(String.fromCharCodes(bytes), contains('/DCTDecode'));
      final pdf = await engine.PdfDocument.openFile(path);
      addTearDown(pdf.dispose);
      expect(pdf.pages, hasLength(built.pageCount));
      // The attached PDF's own two pages are in, so PDFium put them in.
      final texts = [
        for (final page in pdf.pages)
          (await page.loadSearchText(ensureLoaded: true)) ?? '',
      ];
      expect(texts.where((t) => t.contains('Receipt page 1')), hasLength(1));
      expect(texts.where((t) => t.contains('Receipt page 2')), hasLength(1));
      // Nothing left in the cache: no temporary file, no copies.
      final left = [
        for (final e in cache.listSync(recursive: true))
          if (e is File && !p.split(e.path).contains('pdfrx')) e.path,
      ];
      expect(left, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test("S10-6: the owner's food plots, logged without details, build as "
        'they are; with both jobs answered and the setup filled in, the '
        'PDF prints the crops, and "Size: 2"', () async {
      app.now = localMoment(2026, 12, 22, 9);
      final year = await seedFoodPlots(app);
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(app.db)],
      );
      addTearDown(container.dispose);
      final request = ReportBuildRequest(
        propertyId: year.ranch.id,
        year: 2026,
        form: await container.read(formDefinitionProvider.future),
        fonts: await container.read(formFontsProvider.future),
        today: DateTime.utc(2026, 12, 22),
        catalog: await container.read(catalogProvider.future),
        workDetails: await container.read(workDetailsProvider.future),
      );

      /// The built PDF's food plots, from their title to the next item's,
      /// its white space evened out.
      Future<String> foodPlots() async {
        final outcome = await container
            .read(reportBuilderProvider)
            .start(request)
            .outcome;
        expect(outcome, isA<ReportBuilt>());
        final built = (outcome as ReportBuilt).report.row;
        final path = p.join(
          docs.path,
          'reports',
          year.ranch.id,
          '${built.id}.pdf',
        );
        final pdf = await engine.PdfDocument.openFile(path);
        try {
          final text = [
            for (final page in pdf.pages)
              (await page.loadSearchText(ensureLoaded: true)) ?? '',
          ].join(' ').replaceAll(RegExp(r'\s+'), ' ');
          final from = text.indexOf('Food plots');
          return text.substring(from, text.indexOf('Feeders', from));
        } finally {
          await pdf.dispose();
        }
      }

      final before = await foodPlots();
      expect(before, contains('Size: 2 '));
      expect(before, isNot(contains('Milo')));

      await answerJob(app, year.warm.id, 'Milo, cowpeas');
      await answerJob(app, year.cool.id, 'Wheat, oats, clover');
      await container
          .read(reportAnswerRepositoryProvider)
          .saveAnswers(
            request.form,
            propertyId: year.ranch.id,
            year: 2026,
            opened: const {},
            values: {
              foodPlotField('fenced'): 'no',
              foodPlotField('irrigated'): 'yes',
            },
          );
      final after = await foodPlots();
      printOnFailure(after);
      expect(after, contains('Size: 2 '));
      expect(after, contains('Milo, cowpeas (2 acres, Apr 12)'));
      expect(after, contains('Wheat, oats, clover (2 acres, Oct 3)'));
      expect(
        after,
        contains(
          'Warm-season food plots: 1 entry, 2 acres, Apr 12, 2026. '
          'Cool-season food plots: 1 entry, 2 acres, Oct 3, 2026.',
        ),
      );
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}

/// The app's report repository, whose list of built reports is [rows],
/// counting how often it is asked for it.
class _CountingReportRepository extends ReportRepository {
  _CountingReportRepository(TestApp app, this.rows)
    : super(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );

  final Stream<List<ListedReport>> rows;
  var reads = 0;

  @override
  Stream<List<ListedReport>> watchListed(String propertyId, int year) {
    reads++;
    return rows;
  }
}
