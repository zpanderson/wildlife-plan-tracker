import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/county_directory_provider.dart';
import '../catalog/ecoregion_data_provider.dart';
import '../catalog/form_file_provider.dart';
import '../data/database.dart';
import '../data/mappers.dart';
import '../data/providers.dart';
import '../data/repositories/local_settings_repository.dart';
import '../data/watch_providers.dart';
import '../domain/plan_reading/plan_answers.dart' show PlanPageProblem;
import '../domain/plan_reading/plan_form.dart';
import '../domain/plan_reading/plan_proposals.dart';
import '../domain/plan_reading/plan_reading.dart';
import '../domain/plan_reading/plan_says.dart';
import '../domain/plan_reading/plan_scan_answers.dart';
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

/// Nobody has asked, or it was stopped before a page was read.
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
  const ScanWasRead(this.reading, {this.left = 0});

  final PlanReading reading;

  /// How many of its last pages aren't read, when it was stopped.
  final int left;
}

/// Reads an attached PDF's scan when [start] is called, never by itself (S14-8;
/// D98). What it said is kept until the app closes, and never stored (D95).
class ScanReadingNotifier extends Notifier<ScanReading> {
  ScanReadingNotifier(this.file);

  final PlanFileRef file;

  /// Which start is the current one, so that a stopped one says no more.
  var _run = 0;

  /// The pages read so far, of [_of].
  var _pages = <ScannedPlanPage>[];
  var _of = 0;

  @override
  ScanReading build() => const ScanNotStarted();

  /// Reads the pages that weren't, or all again when all were.
  Future<void> start() async {
    if (state is ScanReadingPage) return;
    final run = ++_run;
    if (_pages.length == _of) _pages = [];
    final pages = _pages;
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
                if (isStopped()) return;
                _of = of;
                state = ScanReadingPage(page, of);
              },
              isStopped: isStopped,
              pages: pages,
            );
      }
    } on Object {
      // The copy is gone or can't be opened.
    }
    if (isStopped() || reading == null) return;
    state = ScanWasRead(reading);
  }

  /// Stops, keeping the pages read so far.
  Future<void> stop() async {
    if (state is! ScanReadingPage) return;
    final run = ++_run;
    if (_pages.isEmpty) {
      state = const ScanNotStarted();
      return;
    }
    final reading = await ref.read(scanReaderProvider).said(_pages, of: _of);
    if (!ref.mounted || run != _run) return;
    state = ScanWasRead(reading, left: _of - _pages.length);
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

/// A plan version's page photos: the pages read from them, by photo, and
/// which is being read.
final class PhotoPages {
  const PhotoPages({this.pages = const {}, this.reading});

  final Map<PlanFileRef, ScannedPlanPage> pages;

  /// Photo [photo] of the [of] being read now, or null.
  final ({int photo, int of})? reading;

  /// Those of [photos] that reading would read: a photo that was read isn't
  /// read again, unless the phone failed at it.
  List<PlanFileRef> waiting(Iterable<PlanFileRef> photos) => [
    for (final photo in photos)
      if (pages[photo] == null ||
          pages[photo]!.problem == PlanPageProblem.failed)
        photo,
  ];
}

/// Reads a plan version's page photos when [start] is called, never by
/// itself (D98). Each photo's page is kept until the app closes and never
/// stored (D95), so after one is added or replaced only that one is read.
class PhotoPagesNotifier extends Notifier<PhotoPages> {
  PhotoPagesNotifier(this.versionId);

  final String versionId;
  var _run = 0;

  @override
  PhotoPages build() => const PhotoPages();

  /// Reads those of [photos] that weren't.
  Future<void> start(List<PlanFileRef> photos) async {
    if (state.reading != null) return;
    final run = ++_run;
    bool isStopped() => !ref.mounted || run != _run;
    final waiting = state.waiting(photos);
    for (final (i, photo) in waiting.indexed) {
      state = PhotoPages(
        pages: state.pages,
        reading: (photo: i + 1, of: waiting.length),
      );
      final page = await _read(photo, isStopped);
      if (isStopped() || page == null) return;
      state = PhotoPages(
        pages: {...state.pages, photo: page},
        reading: state.reading,
      );
    }
    state = PhotoPages(pages: state.pages);
  }

  Future<ScannedPlanPage?> _read(
    PlanFileRef photo,
    bool Function() isStopped,
  ) async {
    const failed = ScannedPlanPage(problem: PlanPageProblem.failed);
    final key = photo.key;
    if (key == null) return failed;
    try {
      final copy = await ref.read(fileStoreProvider).open(key);
      return await ref
          .read(scanReaderProvider)
          .readPhoto(
            PlanSourceFile(name: photo.name, path: copy.path),
            isStopped: isStopped,
          );
    } on Object {
      return failed;
    }
  }

  /// Stops, keeping the photos read so far.
  void stop() {
    if (state.reading == null) return;
    _run++;
    state = PhotoPages(pages: state.pages);
  }
}

final photoPagesProvider =
    NotifierProvider.family<PhotoPagesNotifier, PhotoPages, String>(
      PhotoPagesNotifier.new,
    );

/// Whether [document] is a page's photo that is there to read.
bool isPlanPhoto(Document document) =>
    document.deletedAt == null && isPagePhoto(document.fileName);

/// The plan version's page photos, in their order.
final planPhotosProvider = Provider.autoDispose.family<List<Document>, String>(
  (ref, versionId) => [
    ...?ref.watch(planDocumentsProvider(versionId)).value?.where(isPlanPhoto),
  ],
);

/// Those of [photos] that were read, whatever came of it.
List<Document> readPlanPhotos(List<Document> photos, PhotoPages pages) {
  final waiting = {...pages.waiting(photos.map(planFileRef))};
  return [
    for (final photo in photos)
      if (!waiting.contains(planFileRef(photo))) photo,
  ];
}

/// What the plan version's page photos that were read say together: a scan
/// until one is, and null without photos.
final planPhotosReadingProvider = FutureProvider.autoDispose
    .family<PlanReading?, String>((ref, versionId) async {
      final photos = ref.watch(planPhotosProvider(versionId));
      final pages = ref.watch(
        photoPagesProvider(versionId).select((photos) => photos.pages),
      );
      if (photos.isEmpty) return null;
      final read = [
        for (final photo in photos)
          if (pages[planFileRef(photo)] case final page?)
            (name: photo.title, page: page),
      ];
      if (read.isEmpty) return const PlanReading.notRead(PlanReadOutcome.scan);
      return readPhotographedPlan(
        await ref.read(planFormProvider.future),
        read,
        lists: await _lists(ref),
        today: ref.read(todayProvider),
      );
    }, retry: noRetry);

/// The scans and photos of a plan version that someone stopped reading or
/// went on without, so that reading them is no longer the step's main button.
/// Until the app closes.
class ScansPassedNotifier extends Notifier<Set<PlanFileRef>> {
  ScansPassedNotifier(this.versionId);

  final String versionId;

  @override
  Set<PlanFileRef> build() => const {};

  void pass(Iterable<PlanFileRef> files) => state = {...state, ...files};
}

final scansPassedProvider =
    NotifierProvider.family<ScansPassedNotifier, Set<PlanFileRef>, String>(
      ScansPassedNotifier.new,
    );

/// What is read as one, a file or a version's page photos, with the files it
/// was read from: a photo that isn't read yet isn't one.
typedef PlanSource = ({
  List<Document> documents,
  AsyncValue<PlanReading?> reading,
});

/// The plan version's sources, in the order of their first files.
final planSourcesProvider = Provider.autoDispose
    .family<List<PlanSource>, String>((ref, versionId) {
      final photos = ref.watch(planPhotosProvider(versionId));
      final read = readPlanPhotos(
        photos,
        ref.watch(photoPagesProvider(versionId)),
      );
      return [
        for (final document
            in ref.watch(planDocumentsProvider(versionId)).value ??
                const <Document>[])
          if (document.deletedAt != null)
            ...const <PlanSource>[]
          else if (!isPlanPhoto(document))
            (
              documents: [document],
              reading: ref.watch(
                planFileReadingProvider(planFileRef(document)),
              ),
            )
          else if (document.id == photos.first.id)
            (
              documents: read.isEmpty ? photos : read,
              reading: ref.watch(planPhotosReadingProvider(versionId)),
            ),
      ];
    });

/// What the plan version's attached files say, for the wizard's "From your
/// plan": the ones that were read so far.
final planSaysProvider = Provider.autoDispose.family<PlanSays, String>(
  (ref, versionId) => PlanSays([
    for (final source in ref.watch(planSourcesProvider(versionId)))
      if (source.reading.value case final reading?
          when reading.outcome == PlanReadOutcome.read)
        reading,
  ]),
);
