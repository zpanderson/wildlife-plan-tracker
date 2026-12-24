/// Reads a scan of a filled plan form, a PDF of pictures or a page's photo,
/// when the person asks (S14-8; plan-reading design 6.6; D98, D101).
library;

import 'dart:async';
import 'dart:isolate';

import '../domain/plan_document.dart';
import '../domain/plan_reading/plan_answers.dart';
import '../domain/plan_reading/plan_form.dart';
import '../domain/plan_reading/plan_proposals.dart';
import '../domain/plan_reading/plan_reading.dart';
import '../domain/plan_reading/plan_scan_answers.dart';
import '../domain/plan_reading/plan_text_limits.dart';
import '../domain/plan_reading/scan_row_finder.dart';
import '../domain/plan_reading/scanned_page.dart';
import '../platform/page_pictures.dart';
import '../platform/page_text_recognizer.dart';
import '../platform/pdf_pages.dart';
import 'plan_reader.dart';

/// Whether [name] is a photo's that the phone can open as a page. Android
/// opens no TIFF.
bool isPagePhoto(String name) {
  final dot = name.lastIndexOf('.');
  final extension = name.substring(dot + 1).toLowerCase();
  return dot > 0 &&
      !extension.startsWith('tif') &&
      planFileExtensions(PlanFileKind.image).contains(extension);
}

/// The [PlanReader] for photos: a photo is a scan, which [ScanReader] reads
/// only once the person asks.
final class PhotoPlanReader implements PlanReader {
  const PhotoPlanReader();

  @override
  bool reads(PlanSourceFile file) => isPagePhoto(file.name);

  @override
  Future<PlanReading> read(PlanSourceFile file) async =>
      const PlanReading.notRead(PlanReadOutcome.scan);
}

/// Places a page's words and boxes on the form.
typedef ScannedPagePlacer = Future<ScannedPlanPage> Function(
  PlanForm form,
  PagePicture picture,
  List<PageLine> lines,
);

/// [readScannedPage] in an isolate of its own: it takes about as long as
/// drawing the page, which would hold up the screen.
Future<ScannedPlanPage> placeScannedPage(
  PlanForm form,
  PagePicture picture,
  List<PageLine> lines,
) => Isolate.run(
  () => readScannedPage(form, ScanFormRows(form), picture, lines),
);

/// Reads a scan's pages one after the other, keeping no picture: a PDF's
/// together, and a photo's on its own.
final class ScanReader {
  ScanReader({
    required this.form,
    required this.lists,
    required this.today,
    required this.pdfPages,
    required this.pdfPictures,
    required this.photos,
    required this.recognizer,
    this.placePage = placeScannedPage,
  });

  final Future<PlanForm> Function() form;
  final Future<PlanLists> Function() lists;
  final DateTime Function() today;
  final PdfPages pdfPages;
  final PdfPagePictures pdfPictures;
  final PhotoPagePictures photos;
  final PageTextRecognizer recognizer;
  final ScannedPagePlacer placePage;

  /// The page being read, whichever scan it is of: two at once could take
  /// more memory than the phone has.
  Future<void> _last = Future.value();

  /// The page on the photo [file], or null once [isStopped]. Never throws.
  Future<ScannedPlanPage?> readPhoto(
    PlanSourceFile file, {
    required bool Function() isStopped,
  }) => _alone(() async {
    if (isStopped()) return null;
    try {
      return await _page(await form(), await photos.photo(file.path));
    } on Object {
      return _failed;
    }
  });

  /// What the PDF [file] says, or null once [isStopped]. [onPage] is given
  /// each page as it starts, and how many there are. Never throws.
  ///
  /// Each page read is added to [pages], whose own, its first ones, aren't
  /// read again.
  Future<PlanReading?> read(
    PlanSourceFile file, {
    required void Function(int page, int of) onPage,
    required bool Function() isStopped,
    List<ScannedPlanPage>? pages,
  }) async {
    final read = pages ?? [];
    try {
      final counted = await pdfPages.count(file.path);
      if (counted is! PdfPagesCounted) {
        return const PlanReading.notRead(PlanReadOutcome.unreadable);
      }
      final count = counted.pages.clamp(0, PlanTextLimits.pagesRead);
      final form = await this.form();
      for (var number = read.length + 1; number <= count; number++) {
        if (isStopped()) return null;
        onPage(number, count);
        final page = await _alone(() async {
          if (isStopped()) return _failed;
          return _page(form, await pdfPictures.pdfPage(file.path, number));
        });
        if (isStopped()) return null;
        read.add(page);
      }
      return await said(read, of: count);
    } on Object {
      return const PlanReading.notRead(PlanReadOutcome.unreadable);
    }
  }

  /// What the first [pages] of a PDF's [of] say.
  Future<PlanReading> said(
    List<ScannedPlanPage> pages, {
    required int of,
  }) async => readScannedPlan(
    await form(),
    pages,
    of: of,
    lists: await lists(),
    today: today(),
  );

  static const _failed = ScannedPlanPage(problem: PlanPageProblem.failed);

  Future<ScannedPlanPage> _page(PlanForm form, PagePictureResult page) async {
    if (page is! PagePictured) return _failed;
    final text = await recognizer.recognize(page.picture);
    if (text is! PageTextRead) return _failed;
    return placePage(form, page.picture, text.lines);
  }

  Future<T> _alone<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}
