import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/backup.dart' show shareSheetProvider;
import '../../core/app/report_providers.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/catalog/form_file_provider.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/about_texts.dart' show annualReportFormFailedMessage;
import '../../core/domain/report/answer_rules.dart';
import '../../core/domain/report/csv_text.dart';
import '../../core/domain/report/entry_columns.dart';
import '../../core/domain/report/export_names.dart';
import '../../core/domain/report/form_definition.dart';
import '../../core/domain/report/form_values.dart';
import '../../core/domain/report/report_advice.dart';
import '../../core/domain/report/report_labels.dart';
import '../../core/domain/report/report_review.dart';
import '../../core/domain/report/year_report.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/system_bar.dart';
import 'advice_list.dart';
import 'csv_export.dart';
import 'form_review.dart';
import 'package_section.dart';

/// The report screen's button that exports the year's entries (design
/// 6.1).
const exportCsvLabel = 'Export CSV';

/// The year choice's label: the year selector's (S06-7 AC1).
const reportYearLabel = 'Year';

/// Shown when the CSV couldn't be written or handed on (S06-7 AC5).
const csvExportFailedMessage = "The CSV file couldn't be written.";

/// Shown when the property's year can't be worked out.
const reportLoadFailedMessage = "This year's report couldn't be loaded.";

/// The report screen for a property and a year (S06-7 AC1; design 6.1),
/// outside the shell: its title is "2026 annual report" with the
/// property's name under it, its year choice offers the year selector's
/// years for the property (`selectableYears`), and "Export CSV" writes the
/// year's entries from the year's report (S06-5's model) and opens the
/// share sheet.
///
/// S06-8 and S06-9 add the review, top to bottom (design 6.1): "Before you
/// build" (the year's advice), "The form" by part with each value's
/// source, and "The package"; tapping an item opens its editor, and the
/// menu's "Copy answers from 2025" fills the fields still unanswered. The
/// screen reads S06-5's model and builds nothing itself (D52). S06-13 adds
/// the build.
///
/// [year] is the route's; a year the choice doesn't offer (or none) opens
/// the latest it does. The route makes the property current
/// (`OpensForProperty`).
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.propertyId, this.year});

  final String propertyId;
  final int? year;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen>
    with SheetAsking<ReportScreen> {
  /// The year chosen on this screen; null until the user chooses one.
  int? _chosen;
  var _exporting = false;

  void _show(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Writes [report]'s entries as CSV and shares the file (S06-7 AC2, AC5).
  /// A late answer is used only while this screen's route is current (D48,
  /// AC6): after it was left, nothing is shown or shared.
  Future<void> _exportCsv(YearReport report) async {
    final exporter = ref.read(csvExporterProvider);
    final shareSheet = ref.read(shareSheetProvider);
    final name = csvExportFileName(report.year, report.cover.propertyName);
    final bytes = csvBytes(entryColumns, report.exportedEntries);
    final asked = ask();
    setState(() => _exporting = true);
    try {
      final file = await exporter.write(name, bytes);
      if (!asked.still) return;
      await shareSheet.shareFile(file, mimeType: csvMimeType);
      if (!asked.still) return;
    } on Object {
      if (!asked.still) return;
      _show(csvExportFailedMessage);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  /// Runs an answer's [write] (S06-9 AC4, AC7): shows the message it
  /// returns, or "The answers couldn't be saved." when it is refused or
  /// fails. A late answer is used only while this screen's route is current
  /// (D48, AC6): after the screen was left, nothing is shown.
  Future<void> _writeAnswers(Future<String?> Function() write) async {
    final asked = ask();
    try {
      final message = await write();
      if (!asked.still) return;
      if (message != null) _show(message);
    } on Object {
      if (!asked.still) return;
      _show(answersSaveFailedMessage);
    }
  }

  /// "Start from 2025's answers" and the menu's "Copy answers from 2025"
  /// (S06-9 AC4): one service call that copies the latest earlier year's
  /// carried answers into the fields still unanswered.
  void _copyAnswers(YearReport report) => _writeAnswers(
    () => ref
        .read(reportServiceProvider)
        .startFromYear(report.form, widget.propertyId, report.year)
        .then(
          (copied) => copied == null
              ? null
              : copiedAnswersMessage(
                  copied: copied.copied,
                  fromYear: copied.fromYear,
                ),
        ),
  );

  /// "Keep" on a copied answer (S06-9 AC4): its mark is cleared.
  void _keep(YearReport report, FilledField field) => _writeAnswers(
    () => ref
        .read(reportAnswerRepositoryProvider)
        .keepAnswer(
          report.form,
          propertyId: widget.propertyId,
          year: report.year,
          fieldKey: field.key,
        )
        .then((_) => null),
  );

  /// "Put it here" ([here]) or "Take it out" (S06-9 AC7): `yes` or `no` to
  /// [item]'s `item_for` answer for [candidate]'s practice.
  void _place(
    YearReport report,
    FormItem item,
    ItemCandidate candidate,
    bool here,
  ) {
    final catalogKey = candidate.practice.catalogKey;
    if (catalogKey == null) return;
    _writeAnswers(
      () => ref
          .read(reportAnswerRepositoryProvider)
          .writeAnswer(
            report.form,
            propertyId: widget.propertyId,
            year: report.year,
            fieldKey: itemForKey(report.form, catalogKey, item.key),
            value: here ? answerYes : answerNo,
          )
          .then((_) => null),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );

  /// The year's review (S06-8, S06-9) and "Export CSV".
  List<Widget> _review(BuildContext context, YearReport report) {
    final key = (propertyId: widget.propertyId, year: report.year);
    final pages = ref.watch(yearFormPagesProvider(key));
    final earlier = ref.watch(earlierAnswersYearProvider(key)).value;
    final today = ref.watch(todayProvider);
    final filled = report.filledForm;
    final advice = reportAdvice(
      report,
      today: today,
      unprintable: pages == null
          ? const []
          : unprintablePlaces(report.form, pages.unprintable),
      formPages: pages?.pageCount,
      longAnswers: pages == null ? 0 : longAnswerCount(pages),
      pdfBytes: estimatedPdfBytes(report),
    );
    final router = GoRouter.of(context);
    return [
      _heading(context, beforeYouBuildTitle),
      ReportAdviceList(advice: advice),
      _heading(context, theFormTitle),
      FormReview(
        filled: filled,
        year: report.year,
        pastYear: report.year < today.year,
        signPage: pages == null ? null : signPage(pages, report.form),
        offerFromYear: earlier != null && !yearHasAnswers(report)
            ? earlier
            : null,
        actions: FormReviewActions(
          openItem: (item) => router.push(
            AppRoutes.reportItem(widget.propertyId, report.year, item.key),
          ),
          editPropertyDetails: () =>
              router.push(AppRoutes.propertyDetails(widget.propertyId)),
          keep: (field) => _keep(report, field),
          place: (item, candidate, here) =>
              _place(report, item, candidate, here),
          startFrom: (_) => _copyAnswers(report),
        ),
      ),
      _heading(context, thePackageTitle),
      PackageSection(report: report),
      const SizedBox(height: 24),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final years = ref.watch(propertyYearsProvider(widget.propertyId));
    final property = ref.watch(propertyProvider(widget.propertyId));
    if (years == null) {
      return _frame(
        title: null,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final year = offeredYear(years, _chosen ?? widget.year ?? years.first);
    final report = ref.watch(
      yearReportProvider((propertyId: widget.propertyId, year: year)),
    );
    final name = property.value?.name;
    final theme = Theme.of(context);
    final Widget body;
    if (report.hasError) {
      body = _Message(
        ref.watch(formDefinitionProvider).hasError
            ? annualReportFormFailedMessage
            : reportLoadFailedMessage,
      );
    } else if (report.value case final loaded?) {
      body = ListView(
        padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
        children: [
          if (name != null)
            Text(
              name,
              key: const ValueKey('report-property-name'),
              style: theme.textTheme.titleMedium,
            ),
          ..._review(context, loaded),
          OutlinedButton.icon(
            key: const ValueKey('export-csv'),
            onPressed: _exporting ? null : () => _exportCsv(loaded),
            icon: const Icon(Icons.table_view_outlined),
            label: const Text(exportCsvLabel),
          ),
        ],
      );
    } else {
      // Loading; or the property is gone, and the route leaves for Home.
      body = const Center(child: CircularProgressIndicator());
    }
    return _frame(
      title: annualReportTitle(year),
      actions: [
        _YearChoice(
          year: year,
          years: years,
          onChosen: (chosen) => setState(() => _chosen = chosen),
        ),
        if (report.value case final loaded?)
          if (ref
                  .watch(
                    earlierAnswersYearProvider((
                      propertyId: widget.propertyId,
                      year: loaded.year,
                    )),
                  )
                  .value
              case final from?)
            PopupMenuButton<int>(
              key: const ValueKey('report-menu'),
              onSelected: (_) => _copyAnswers(loaded),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: from,
                  child: Text(copyAnswersFromLabel(from)),
                ),
              ],
            ),
      ],
      body: body,
    );
  }

  Widget _frame({
    required String? title,
    List<Widget> actions = const [],
    required Widget body,
  }) => Scaffold(
    appBar: AppBar(title: title == null ? null : Text(title), actions: actions),
    body: body,
  );
}

/// The screen's year choice (S06-7 AC1): the year selector's years for the
/// property, newest first, labeled "Year" as the year button is.
class _YearChoice extends StatelessWidget {
  const _YearChoice({
    required this.year,
    required this.years,
    required this.onChosen,
  });

  final int year;
  final List<int> years;
  final ValueChanged<int> onChosen;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      key: const ValueKey('report-year'),
      tooltip: reportYearLabel,
      initialValue: year,
      onSelected: onChosen,
      itemBuilder: (_) => [
        for (final y in years) PopupMenuItem(value: y, child: Text('$y')),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$year', style: Theme.of(context).textTheme.titleMedium),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
