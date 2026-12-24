import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/county_directory_provider.dart';
import '../catalog/ecoregion_data_provider.dart';
import '../catalog/form_file_provider.dart';
import '../data/database.dart';
import '../data/mappers.dart';
import '../data/providers.dart';
import '../data/repositories/local_settings_repository.dart';
import '../data/watch_providers.dart';
import '../domain/plan_reading/plan_form.dart';
import '../domain/plan_reading/plan_proposals.dart';
import '../domain/plan_reading/plan_reading.dart';
import '../domain/plan_reading/plan_says.dart';
import '../domain/plan_reading/word_fields.dart';
import '../platform/file_store.dart';
import '../platform/page_pictures.dart' show photoPagePicturesProvider;
import '../platform/page_text_recognizer.dart' show pageTextRecognizerProvider;
import '../platform/pdf_pages.dart'
    show pdfPagePicturesProvider, pdfPagesProvider, pdfTextProvider;
import '../reading/pdf_plan_reader.dart';
import '../reading/plan_reader.dart';
import '../reading/scan_reader.dart';
import '../reading/word_fields_reader.dart';
import '../reading/word_plan_reader.dart';
import 'today.dart';

/// Reads a Word file's fields, in an isolate of its own; a widget test, which
/// has no isolates or files, gives its own.
final wordFieldsReaderProvider =
    Provider<Future<WordReading> Function(String path)>((ref) => readWordFile);

/// The readers of an attached plan (S14-4; plan-reading design 6.2), best
/// first: the first that takes a file's kind reads it. A scan only gets
/// [PlanReadOutcome.scan] here; [scanReadingProvider] reads it.
final planReadersProvider = Provider<List<PlanReader>>((ref) {
  Future<PlanForm> form() => ref.read(planFormProvider.future);
  Future<PlanLists> lists() => _lists(ref);
  DateTime today() => ref.read(todayProvider);
  return [
    WordPlanReader(
      form: form,
      lists: lists,
      today: today,
      readFile: ref.watch(wordFieldsReaderProvider),
    ),
    PdfPlanReader(
      form: form,
      lists: lists,
      today: today,
      text: ref.watch(pdfTextProvider),
    ),
    const PhotoPlanReader(),
  ];
});

Future<PlanLists> _lists(Ref ref) async {
  final counties = await ref.read(countyDirectoryProvider.future);
  return PlanLists(
    county: (text) => switch (counties.matchCounty(text)) {
      final county? => (fips: county.fips, name: county.name),
      null => null,
    },
    ecoregions: await ref.read(ecoregionDataProvider.future),
  );
}

/// Places a scanned page's words on the form, in an isolate of its own; a
/// widget test, which has none, gives its own.
final scannedPagePlacerProvider = Provider<ScannedPagePlacer>(
  (ref) => placeScannedPage,
);

final scanReaderProvider = Provider<ScanReader>(
  (ref) => ScanReader(
    form: () => ref.read(planFormProvider.future),
    lists: () => _lists(ref),
    today: () => ref.read(todayProvider),
    pdfPages: ref.watch(pdfPagesProvider),
    pdfPictures: ref.watch(pdfPagePicturesProvider),
    photos: ref.watch(photoPagePicturesProvider),
    recognizer: ref.watch(pageTextRecognizerProvider),
    placePage: ref.watch(scannedPagePlacerProvider),
  ),
);

/// Where reading a scan is.
sealed class ScanReading {
  const ScanReading();
}

/// Nobody has asked, or it was stopped.
final class ScanNotStarted extends ScanReading {
  const ScanNotStarted();
}

/// Page [page] of [of] is being read; 0 of 0 until the pages are counted.
final class ScanReadingPage extends ScanReading {
  const ScanReadingPage(this.page, this.of);

  final int page;
  final int of;
}

final class ScanWasRead extends ScanReading {
  const ScanWasRead(this.reading);

  final PlanReading reading;
}

/// Reads an attached scan when [start] is called, never by itself (S14-8;
/// D98). What it said is kept until the app closes, and never stored (D95).
class ScanReadingNotifier extends Notifier<ScanReading> {
  ScanReadingNotifier(this.file);

  final PlanFileRef file;

  /// Which start is the current one, so that a stopped one says no more.
  var _run = 0;

  @override
  ScanReading build() => const ScanNotStarted();

  Future<void> start() async {
    if (state is ScanReadingPage) return;
    final run = ++_run;
    bool isStopped() => !ref.mounted || run != _run;
    state = const ScanReadingPage(0, 0);
    PlanReading? reading = const PlanReading.notRead(
      PlanReadOutcome.unreadable,
    );
    try {
      if (file.key case final key?) {
        final copy = await ref.read(fileStoreProvider).open(key);
        reading = await ref
            .read(scanReaderProvider)
            .read(
              PlanSourceFile(name: file.name, path: copy.path),
              onPage: (page, of) {
                if (!isStopped()) state = ScanReadingPage(page, of);
              },
              isStopped: isStopped,
            );
      }
    } on Object {
      // The copy is gone or can't be opened.
    }
    if (isStopped() || reading == null) return;
    state = ScanWasRead(reading);
  }

  void stop() {
    if (state is! ScanReadingPage) return;
    _run++;
    state = const ScanNotStarted();
  }
}

final scanReadingProvider =
    NotifierProvider.family<ScanReadingNotifier, ScanReading, PlanFileRef>(
      ScanReadingNotifier.new,
    );

/// An attached file as [planFileReadingProvider] knows it. A replaced file
/// is another row, so what this names never changes.
typedef PlanFileRef = ({String name, FileKey? key});

/// [document] as [planFileReadingProvider] knows it.
PlanFileRef planFileRef(Document document) =>
    (name: document.fileName, key: document.fileKey);

/// What an attached file says, or null when no reader takes its kind. It is
/// worked out when a screen needs it and never stored (D95).
final planFileReadingProvider = FutureProvider.autoDispose
    .family<PlanReading?, PlanFileRef>((ref, file) async {
      final scan = ref.watch(
        scanReadingProvider(file)
            .select((scan) => scan is ScanWasRead ? scan.reading : null),
      );
      if (scan != null) return scan;
      final named = PlanSourceFile(name: file.name, path: '');
      final reader = ref
          .watch(planReadersProvider)
          .where((reader) => reader.reads(named))
          .firstOrNull;
      if (reader == null) return null;
      final key = file.key;
      if (key == null) {
        return const PlanReading.notRead(PlanReadOutcome.unreadable);
      }
      final copy = await ref.read(fileStoreProvider).open(key);
      return reader.read(PlanSourceFile(name: file.name, path: copy.path));
    }, retry: noRetry);

/// Whether someone has looked at what the attached file with this document
/// id says (S14-4). A replaced file is another document, so it is asked
/// about again.
final planFileReviewedProvider = StreamProvider.autoDispose
    .family<bool, String>(
      (ref, documentId) => ref
          .watch(localSettingsRepositoryProvider)
          .watchValue('${SettingKeys.planReviewedPrefix}$documentId')
          .map((value) => value == 'true'),
      retry: noRetry,
    );

/// What the plan version's attached files say, for the wizard's "From your
/// plan": the ones that were read so far.
final planSaysProvider = Provider.autoDispose.family<PlanSays, String>(
  (ref, versionId) => PlanSays([
    for (final document
        in ref.watch(planDocumentsProvider(versionId)).value ??
            const <Document>[])
      if (document.deletedAt == null)
        if (ref.watch(planFileReadingProvider(planFileRef(document))).value
            case final reading? when reading.outcome == PlanReadOutcome.read)
          reading,
  ]),
);
