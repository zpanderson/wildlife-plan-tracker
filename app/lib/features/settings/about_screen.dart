import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_licenses.dart';
import '../../core/app/app_routes.dart';
import '../../core/app/debug_checks.dart';
import '../../core/app_version.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/catalog/county_directory_provider.dart';
import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/catalog/form_file_provider.dart';
import '../../core/domain/about_texts.dart';
import '../../core/domain/map/symbol_credits.dart';
import '../../core/domain/plan_reading/plan_form.dart';
import '../../core/domain/report/form_definition.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/reference_lines_provider.dart';
import '../../core/map/tile_store.dart' show maxTileStoreBytes;
import '../../core/widgets/open_link.dart';
import '../../core/widgets/system_bar.dart';

/// "About" (S03-20): the app's name and version, what it can't promise
/// ("Important"), where its bundled data comes from ("Data sources", which
/// ends with the map icons' credits, S04-6 AC9) and "Licenses" (AC10).
/// Outside the shell; it needs no property.
///
/// Each source's name, date and links are read from its data file, so the
/// screen follows the data. A file that can't be loaded says so in its row.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(aboutLabel),
        actions: [
          // Debug builds only (S04-1 AC9, Q171): never in a release build.
          // In the app bar, so About's own text is the release build's.
          if (ref.watch(debugChecksProvider))
            IconButton(
              key: const ValueKey('about-address-lookup-check'),
              tooltip: addressLookupCheckLabel,
              icon: const Icon(Icons.bug_report_outlined),
              onPressed: () => context.push(AppRoutes.addressLookupCheck),
            ),
        ],
      ),
      body: ListView(
        padding: padAboveSystemBar(
          context,
          const EdgeInsets.fromLTRB(16, 16, 16, 32),
        ),
        children: [
          Text(appDisplayName, style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(formatAppVersion(appVersion), style: textTheme.bodyLarge),
          const SizedBox(height: 24),
          const _Heading(importantHeading),
          for (final paragraph in importantParagraphs(
            maxImageryBytes: maxTileStoreBytes,
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(paragraph, style: textTheme.bodyMedium),
            ),
          const SizedBox(height: 12),
          const _Heading(dataSourcesHeading),
          ..._countySources(ref),
          ..._ecoregionSources(ref),
          ..._catalogSources(ref),
          ..._formSources(ref),
          ..._planFormSources(ref),
          ..._imagerySources(ref),
          ..._referenceLineSources(ref),
          // The map icons' credits, from the library's own pictures: no
          // file to load, so no loading or failed state (S04-6 AC9).
          for (final credit in symbolCredits())
            _SourceRow(
              name: credit.text,
              retrievedOn: null,
              links: [?credit.home, ?credit.licenseLink],
            ),
          const SizedBox(height: 12),
          ListTile(
            key: const ValueKey('about-licenses'),
            contentPadding: EdgeInsets.zero,
            minTileHeight: 48,
            title: const Text(licensesLabel),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openLicenses(context),
          ),
        ],
      ),
    );
  }

  /// Flutter's licenses page (S04-6 AC10, O32): the app's own entries and
  /// those of the packages it is built from.
  void _openLicenses(BuildContext context) {
    registerAppLicenses();
    showLicensePage(
      context: context,
      applicationName: appDisplayName,
      applicationVersion: formatAppVersion(appVersion),
    );
  }

  /// The Comptroller's appraisal district directory (`counties.json`).
  List<Widget> _countySources(WidgetRef ref) => switch (ref.watch(
    countyDirectoryProvider,
  )) {
    AsyncValue(hasValue: true, :final value?) => [
      _SourceRow(
        name: value.source.name,
        retrievedOn: value.source.retrievedOn,
        links: [?Uri.tryParse(value.source.url)],
      ),
    ],
    AsyncValue(hasError: true) => const [_FailedRow(countyListFailedMessage)],
    _ => const [_LoadingRow()],
  };

  /// Each source in `ecoregions.json`'s `sources`.
  List<Widget> _ecoregionSources(WidgetRef ref) =>
      switch (ref.watch(ecoregionDataProvider)) {
        AsyncValue(hasValue: true, :final value?) => [
          for (final source in value.sources)
            _SourceRow(
              name: source.name,
              retrievedOn: source.retrievedOn,
              links: [?Uri.tryParse(source.url)],
            ),
        ],
        AsyncValue(hasError: true) => const [
          _FailedRow(ecoregionListFailedMessage),
        ],
        _ => const [_LoadingRow()],
      };

  /// The TPWD documents `practices.json`'s `source` names (S02-3): its
  /// text as recorded, its date and its links.
  List<Widget> _catalogSources(WidgetRef ref) =>
      switch (ref.watch(catalogProvider)) {
        AsyncValue(hasValue: true, :final value?) => [
          _SourceRow(
            name: value.source,
            retrievedOn: sourceRetrievedOn(value.source, value.updated),
            links: sourceLinks(value.source),
          ),
        ],
        AsyncValue(hasError: true) => const [
          _FailedRow(practiceCatalogFailedMessage),
        ],
        _ => const [_LoadingRow()],
      };

  /// TPWD's annual report form and its logo (S06-2 AC8; D39, O63): the
  /// form's name, TPWD's name, the date and address it was retrieved from,
  /// and TPWD's credit lines, all from the form's file.
  List<Widget> _formSources(WidgetRef ref) =>
      switch (ref.watch(formDefinitionProvider)) {
        AsyncValue(hasValue: true, :final value?) => [_formSourceRow(value)],
        AsyncValue(hasError: true) => const [
          _FailedRow(annualReportFormFailedMessage),
        ],
        _ => const [_LoadingRow()],
      };

  Widget _formSourceRow(FormDefinition form) {
    final row = formSourceRow(form);
    return _SourceRow(
      key: const ValueKey('about-annual-report-form'),
      name: row.name,
      lines: [row.publisher],
      retrievedOn: form.source.retrieved,
      links: [?Uri.tryParse(form.source.url)],
      notes: row.credits,
    );
  }

  /// TPWD's plan form (S14-4, Q304): the wording the app reads plans by,
  /// with TPWD's credit for it, from the form's file.
  List<Widget> _planFormSources(WidgetRef ref) => switch (ref.watch(
    planFormProvider,
  )) {
    AsyncValue(hasValue: true, :final value?) => [_planFormSourceRow(value)],
    AsyncValue(hasError: true) => const [_FailedRow(planFormFailedMessage)],
    _ => const [_LoadingRow()],
  };

  Widget _planFormSourceRow(PlanForm form) {
    final row = planFormSourceRow(form);
    final source = form.sources.first;
    return _SourceRow(
      key: const ValueKey('about-plan-form'),
      name: row.name,
      lines: [row.publisher],
      retrievedOn: source.retrieved,
      links: [?Uri.tryParse(source.url)],
      notes: row.credits,
    );
  }

  /// The map imagery's credit, from `base_layer.json`'s default layer.
  List<Widget> _imagerySources(WidgetRef ref) => switch (ref.watch(
    baseLayersProvider,
  )) {
    AsyncValue(hasValue: true, :final value?) => [
      _SourceRow(
        name: value.defaultLayer.attribution,
        retrievedOn: value.defaultLayer.retrieved,
        links: [
          ?Uri.tryParse(value.defaultLayer.attributionUrl),
          if (value.defaultLayer.source != value.defaultLayer.attributionUrl)
            ?Uri.tryParse(value.defaultLayer.source),
        ],
      ),
    ],
    AsyncValue(hasError: true) => const [_FailedRow(mapImageryFailedMessage)],
    _ => const [_LoadingRow()],
  };

  /// The outline of Texas and the county lines (S04-17 AC9; D39): the
  /// credit the U.S. Census Bureau's terms require, from the file's own
  /// `source`. It claims nothing more ("public domain" isn't said), and
  /// the "Licenses" page has nothing for it (overview design 10.9).
  List<Widget> _referenceLineSources(WidgetRef ref) =>
      switch (ref.watch(referenceLinesProvider)) {
        AsyncValue(hasValue: true, :final value?) => [
          _SourceRow(
            name: value.source.name,
            retrievedOn: value.source.retrieved,
            links: [?Uri.tryParse(value.source.url)],
          ),
        ],
        AsyncValue(hasError: true) => const [
          _FailedRow(referenceLinesFailedMessage),
        ],
        _ => const [_LoadingRow()],
      };
}

/// The tooltip of About's app bar button that opens the address lookup
/// check (S04-1 AC9), in debug builds only.
const addressLookupCheckLabel = 'Address lookup check (debug builds only)';

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

/// One source: its name, any [lines] under it (such as its publisher),
/// "Retrieved Nov 30, 2026", its links, each opening with [openLink] (its
/// offline message applies), and any [notes] after them (such as the
/// credit lines its terms require).
class _SourceRow extends ConsumerWidget {
  const _SourceRow({
    super.key,
    required this.name,
    required this.retrievedOn,
    required this.links,
    this.lines = const [],
    this.notes = const [],
  });

  final String name;
  final DateTime? retrievedOn;
  final List<Uri> links;
  final List<String> lines;
  final List<String> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final date = retrievedOn;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: theme.textTheme.bodyMedium),
          for (final line in lines)
            Text(line, style: theme.textTheme.bodyMedium),
          if (date != null)
            Text(
              retrievedLabel(date),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          for (final url in links)
            TextButton(
              onPressed: () => openLink(context, ref, url),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: AlignmentDirectional.centerStart,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: Text(
                '$url',
                style: const TextStyle(decoration: TextDecoration.underline),
              ),
            ),
          for (final note in notes)
            Text(note, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _FailedRow extends StatelessWidget {
  const _FailedRow(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(message),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: LinearProgressIndicator(),
    );
  }
}
