/// The texts of building, keeping, opening, sharing, deleting and marking
/// as filed the year's PDF (S06-13, S06-14; "Texts and labels" in
/// `docs/backlog/sprint-06.md`). Pure: a built report's date comes in as a
/// local date, and the day it was filed as a work date.
library;

import '../formatting.dart';
import '../plan_document.dart'
    show
        fileNotOnPhoneMessage,
        fileOpenFailedMessage,
        formatFileSize,
        noAppToOpenMessage,
        storedFileType;
import 'report_properties.dart' show appVersionName;

/// The report screen's last part (S06-13 AC4; design 6.1).
const builtReportsTitle = 'Built reports';

/// The screen's button that builds the year's PDF (design 6.1).
const buildPdfLabel = 'Build PDF';

/// The PDF's MIME type, for the opener and the share sheet (AC5).
const pdfMimeType = 'application/pdf';

// ---------------------------------------------------------------- building

/// While a build runs (AC10), with [stopLabel].
const buildingPdfText = 'Building the PDF…';
const stopLabel = 'Stop';

/// Leaving while a build runs (AC7; D43).
abstract final class StopBuildingTexts {
  static const title = 'Stop building the PDF?';
  static const text = "The PDF isn't finished. Leaving stops it.";
  static const keepBuilding = 'Keep building';
  static const stopAndLeave = 'Stop and leave';
}

/// After "Stop" (AC10).
const buildStoppedMessage = 'Stopped. No PDF was saved.';

/// A failed build (AC10).
const buildFailedMessage = "The PDF couldn't be built.";

/// A build ended by the time limit (AC10).
const buildTimedOutMessage = 'The PDF took too long to build and was stopped.';

/// A failed build's action, and the dialog it opens (D07-7): what went
/// wrong, to read or copy and send.
const buildFailureDetailsAction = 'Details';

abstract final class BuildFailureDetailsTexts {
  static const title = 'What went wrong';
  static const text =
      'You can copy these details and send them to us. Paths to files '
      'outside the app are left out.';
  static const copy = 'Copy details';
  static const close = 'Close';
  static const copied = 'Details copied.';
}

/// A finished build (AC10): "PDF built: 38 pages, 4.2 MB."
String pdfBuiltMessage({required int pages, required int bytes}) =>
    'PDF built: ${_pages(pages)}, ${formatFileSize(bytes)}.';

// --------------------------------------------------------- the list

/// A built report's row (AC4): "Built Dec 8, 2026", for the local date
/// [builtOn].
String builtOnText(DateTime builtOn) => 'Built ${formatDate(builtOn)}';

/// Under it (AC4; RPT-5): "Plan version 2 · App 0.6.0 · 38 pages · 4.2
/// MB"; with no plan, "No plan in effect · …". [appVersion] is shown
/// without its build number.
String builtReportDetails({
  required int? planVersion,
  required String appVersion,
  required int pages,
  required int bytes,
}) => [
  planVersion == null ? 'No plan in effect' : 'Plan version $planVersion',
  'App ${appVersionName(appVersion)}',
  _pages(pages),
  formatFileSize(bytes),
].join(' · ');

/// The list with no report built for [year] (AC4).
String noPdfBuiltText(int year) => 'No PDF built for $year yet.';

/// "Built reports" when its list can't be read (S06-22 AC3; observation
/// 20): the pattern of "This year's report couldn't be loaded.".
const builtReportsLoadFailedMessage = "The built reports couldn't be loaded.";

/// A built report's buttons (AC5, AC6).
const openLabel = 'Open';
const shareLabel = 'Share';
const deleteLabel = 'Delete';

/// "Delete"'s dialog (AC6), for a report built on the local date
/// [builtOn].
abstract final class DeletePdfTexts {
  static const title = 'Delete this PDF?';
  static String text(DateTime builtOn) =>
      'The PDF built on ${formatDate(builtOn)} will be removed from this '
      'phone.';
  static const delete = 'Delete';
  static const cancel = 'Cancel';
}

// --------------------------------------------------------- filed (S06-14)

/// A built report's button that records the day it was filed (S06-14
/// AC1; design 6.1).
const markAsFiledLabel = 'Mark as filed';

/// The title of "Mark as filed"'s date picker (S06-14 AC1).
const filedOnTitle = 'Filed on';

/// A filed report's line (S06-14 AC1): "Filed Jan 15, 2027", for the
/// work date [filedOn] (D2).
String filedOnText(DateTime filedOn) => 'Filed ${formatDate(filedOn)}';

/// A filed report's button that clears the day (S06-14 AC1).
const notFiledLabel = 'Not filed';

/// "Mark as filed" or "Not filed" whose write fails. Not in "Texts and
/// labels": the pattern of "The PDF couldn't be deleted." (a question for
/// the analyst, S06-14's handoff).
const filedOnFailedMessage = "The filing date couldn't be saved.";

/// "Open" fails (S06-13 AC5, S06-22 AC1): the documents section's three
/// texts, by what failed. The file isn't on this phone:
const pdfNotOnPhoneMessage = fileNotOnPhoneMessage;

/// No app on this phone opens PDFs: "No app on this phone can open PDF
/// files. Install one from the Play Store and try again."
final pdfNoAppToOpenMessage = noAppToOpenMessage(
  storedFileType('', pdfMimeType)?.typeName,
);

/// Any other failure.
const pdfOpenFailedMessage = fileOpenFailedMessage;

/// "Share" fails (AC5).
const pdfShareFailedMessage = "The PDF couldn't be shared.";

/// "Delete"'s write fails. Not in "Texts and labels": the pattern of "The
/// entry couldn't be deleted." (a question for the analyst, S06-13's
/// handoff).
const pdfDeleteFailedMessage = "The PDF couldn't be deleted.";

String _pages(int pages) => pages == 1 ? '1 page' : '$pages pages';
