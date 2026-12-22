// D07-7: one annual report PDF built on Android (CI's emulator job,
// `.github/workflows/ci.yml`'s android-report), through the app's own
// wiring: the bundled assets through rootBundle, path_provider's folders,
// Android's image codec for the photo's report copies, the render in its
// spawned isolate, and PDFium counting, putting in and reading back the
// pages. Only the database is the test's own, in memory. The host's
// version, with path_provider mocked, is test/core/app/
// report_providers_test.dart's "D07-7".
//
// Run on a device or emulator, from app/:
//   flutter test integration_test/report_build_test.dart -d <device>
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/app_version.dart' show appVersion;
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_fonts_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/references_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/species_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart'
    show ReportFiles;
import 'package:wildlife_plan_tracker/core/domain/report/build_failure_details.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

import '../test/support/census_helpers.dart' show CensusData;
import '../test/support/report_build_seed.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('D07-7: an owner\'s year (a plan, entries, a spotlight count, '
      'a photo and an attached 2-page PDF) builds a PDF on Android, which '
      'opens with its pages', (tester) async {
    final census = CensusData();
    addTearDown(census.db.close);
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(census.db)],
    );
    addTearDown(container.dispose);
    final store = container.read(fileStoreProvider);
    final year = await seedOwnerYear(census, store);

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
    final clock = Stopwatch()..start();
    final outcome = await container
        .read(reportBuilderProvider)
        .start(request)
        .outcome;
    final details = switch (outcome) {
      ReportBuildFailed() => buildFailureDetails(
        appVersion: appVersion,
        step: outcome.step?.name,
        timedOut: outcome.timedOut,
        error: '${outcome.error}',
        stackTrace: outcome.stackTrace,
      ),
      _ => '$outcome',
    };
    debugPrint('D07-7: ${clock.elapsedMilliseconds} ms: $details');
    expect(outcome, isA<ReportBuilt>(), reason: details);
    final built = (outcome as ReportBuilt).report.row;
    debugPrint(
      'D07-7: ${built.pageCount} pages, ${built.sizeBytes} bytes, '
      'sections ${built.sections}',
    );
    expect(built.sections, contains('census'));
    expect(built.sections, contains('photos'));

    // The kept file opens with PDFium, the app's own reader, with the pages
    // the row counts: more than the form's 9, the receipt's 2 among them.
    final file = await store.open(built.fileKey!);
    expect(await file.exists(), isTrue);
    final counted = await container.read(pdfPagesProvider).count(file.path);
    expect(counted, PdfPagesCounted(built.pageCount));
    expect(built.pageCount, greaterThan(9));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
