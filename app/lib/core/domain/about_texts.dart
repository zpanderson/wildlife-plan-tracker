/// The About screen's texts (S03-20) and the small rules behind them. Pure
/// Dart, so they are unit tested.
library;

import 'package:intl/intl.dart';

import 'formatting.dart';
import 'plan_reading/plan_form.dart';
import 'plan_reading/plan_reading_texts.dart' show scanReadingParagraph;
import 'report/form_definition.dart';

/// The menu item and the screen's title (S03-20 AC1).
const aboutLabel = 'About';

/// The app's name, at the top of the About screen (S03-20 AC2).
const appDisplayName = 'Wildlife Plan Tracker';

/// The section with the disclaimer (S03-20 AC2).
const importantHeading = 'Important';

/// The section listing the bundled data's sources (S03-20 AC3).
const dataSourcesHeading = 'Data sources';

/// The row after "Data sources" that opens Flutter's licenses page (S04-6
/// AC10, O32, O34).
const licensesLabel = 'Licenses';

final _wholeMegabytes = NumberFormat('#,##0.#', 'en_US');

/// A storage limit in megabytes with no needless decimal: 500,000,000
/// bytes is "500 MB" (MB is 1,000,000 bytes, as in the app's other sizes).
String formatStorageLimit(int bytes) =>
    '${_wholeMegabytes.format(bytes / 1000000)} MB';

/// RPT-11's three sentences: the first three of "Important" (S03-20 AC2),
/// which the annual report's cover prints too (S06-12 AC3). One list, so
/// About and the cover can't drift apart.
List<String> disclaimerParagraphs() => const [
  "Wildlife Plan Tracker isn't affiliated with or endorsed by the Texas "
      'Parks and Wildlife Department (TPWD).',
  "Using it doesn't guarantee that your appraisal district will approve "
      'your wildlife management plan, annual report or wildlife valuation.',
  'You are responsible for what you submit to your appraisal district. '
      "Check it against your plan, TPWD's guidelines and your district's "
      'requirements.',
];

/// The "Important" section's paragraphs, in order (S03-20 AC2): RPT-11's
/// three ([disclaimerParagraphs]), then the rest. The last two (O13) name
/// the imagery provider and the most imagery the phone keeps,
/// [maxImageryBytes] (`maxTileStoreBytes`).
List<String> importantParagraphs({required int maxImageryBytes}) => [
  ...disclaimerParagraphs(),
  "The app doesn't give tax or legal advice.",
  'Showing or saving map imagery tells the imagery provider, the USGS '
      'National Map, roughly which area the map shows. Nothing else is sent.',
  // "view or save" since S04-29 AC3 (S03-28's "Save imagery").
  'Map imagery you view or save is kept on this phone, up to '
      '${formatStorageLimit(maxImageryBytes)}, until you clear it in Property '
      'details.',
  addressLookupParagraph,
  scanReadingParagraph,
];

/// "Important"'s paragraph on the address lookup (S04-3 AC7, design 4.1):
/// what it sends.
const addressLookupParagraph =
    'When you type an address with signal, it is sent to Google through '
    "this phone's address lookup, to suggest matching addresses. Nothing "
    'else is sent.';

/// "Retrieved Nov 30, 2026" (S03-20 AC3).
String retrievedLabel(DateTime date) => 'Retrieved ${formatDate(date)}';

/// Shown in a source's row when its file can't be loaded (S03-20 AC3).
const countyListFailedMessage = "The county list couldn't be loaded.";
const ecoregionListFailedMessage = "The ecoregion list couldn't be loaded.";
const practiceCatalogFailedMessage = "The practice catalog couldn't be loaded.";
const mapImageryFailedMessage = "The map imagery source couldn't be loaded.";

/// The row of TPWD's annual report form (S06-2 AC8) when its file can't
/// be loaded.
const annualReportFormFailedMessage =
    "The annual report form couldn't be loaded.";

/// About's row for TPWD's annual report form (S06-2 AC8; D39), built from
/// the form's file: its name ("Wildlife Management Annual Report (PWD-888,
/// 07/08) and TPWD's logo as the form prints it", without the logo's words
/// when the file carries no logo), its publisher, and TPWD's credit lines,
/// the wording's and then the logo's.
({String name, String publisher, List<String> credits}) formSourceRow(
  FormDefinition form,
) {
  final logo = form.logo;
  final source = form.source;
  return (
    name:
        '${source.title} (${source.code}, ${form.revision})'
        "${logo == null ? '' : " and TPWD's logo as the form prints it"}",
    publisher: source.publisher,
    credits: [source.credit, ?logo?.credit],
  );
}

/// The row of TPWD's plan form (S14-4, Q304) when its file can't be loaded.
const planFormFailedMessage = "The plan form couldn't be loaded.";

/// About's row for TPWD's plan form, whose filled copies the app reads
/// (S14-4, Q304), built from the form's file as [formSourceRow] builds the
/// report form's: "Wildlife Management Plan (PWD-885, 07/08)", its
/// publisher and TPWD's credit for the wording. It carries no logo.
({String name, String publisher, List<String> credits}) planFormSourceRow(
  PlanForm form,
) => (
  name: 'Wildlife Management Plan (${form.code}, ${form.edition})',
  publisher: form.publisher,
  credits: [form.credit],
);

/// The row of the state outline and county lines (S04-17 AC9) when their
/// file can't be loaded.
const referenceLinesFailedMessage =
    "The state and county lines couldn't be loaded.";

final _urlPattern = RegExp(r'https://[^\s,()]+');
final _retrievedPattern = RegExp(r'retrieved (\d{4})-(\d{2})-(\d{2})');

/// The addresses in a data file's prose `source` (the practice catalog's,
/// S02-3), in order, each once. A full stop at the end of one isn't part
/// of it.
List<Uri> sourceLinks(String source) {
  final seen = <String>{};
  final links = <Uri>[];
  for (final match in _urlPattern.allMatches(source)) {
    var text = match[0]!;
    while (text.endsWith('.')) {
      text = text.substring(0, text.length - 1);
    }
    final uri = Uri.tryParse(text);
    if (uri != null && uri.host.isNotEmpty && seen.add(text)) links.add(uri);
  }
  return links;
}

/// The date a prose `source` says its documents were read ("retrieved
/// 2026-11-30"), as a date-only UTC value; else the file's [updated] date
/// (YYYY-MM-DD); null when neither is a real date.
DateTime? sourceRetrievedOn(String source, String updated) {
  final match = _retrievedPattern.firstMatch(source);
  if (match != null) {
    final date = _date(match[1]!, match[2]!, match[3]!);
    if (date != null) return date;
  }
  final parts = updated.split('-');
  return parts.length == 3 ? _date(parts[0], parts[1], parts[2]) : null;
}

DateTime? _date(String y, String m, String d) {
  final year = int.tryParse(y);
  final month = int.tryParse(m);
  final day = int.tryParse(d);
  if (year == null || month == null || day == null) return null;
  final date = DateTime.utc(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
}
