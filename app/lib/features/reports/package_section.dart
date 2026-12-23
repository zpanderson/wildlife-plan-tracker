import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/app/report_providers.dart';
import '../../core/domain/attachments.dart' show documentKindLabel;
import '../../core/domain/report/report_inputs.dart' show ReportDocument;
import '../../core/domain/report/report_review.dart';
import '../../core/domain/report/year_report.dart';

/// "The package" (S06-8 AC6; design 6.1, 6.7): the sections the PDF will
/// have, how many photos and documents, and about how big it will be (the
/// estimate, `estimatedPdfBytes`, with whether PDFs go in as the advice
/// has it, S06-25 AC5). Every report prints the form, so there is no
/// switch for it (O68).
///
/// Then what the report leaves out (S12-4, D93; map-work.md 4.7), a line
/// for each kind there is: the map places' photos and the property's own
/// documents, each opening to its list, and the plan's own files.
class PackageSection extends ConsumerWidget {
  const PackageSection({
    super.key,
    required this.report,
    required this.openParts,
    required this.onPartChanged,
    required this.onOpenPlacePhotos,
    required this.onDocumentChanged,
  });

  final YearReport report;

  /// The keys of the lists open, [photosPart] and [documentsPart]: the
  /// screen keeps them, as it does the form's parts.
  final Set<String> openParts;
  final void Function(String part, bool open) onPartChanged;

  /// Opens a place's photos, at the first left out.
  final void Function(LeftOutPlacePhotos place) onOpenPlacePhotos;

  /// Puts one of the property's documents in, or takes it out.
  final void Function(ReportDocument document, bool include) onDocumentChanged;

  static const photosPart = 'left-out-photos';
  static const documentsPart = 'left-out-documents';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium;
    final photosText = leftOutPhotosText(report);
    final documentsText = leftOutDocumentsText(report);
    final included = {for (final item in report.documents) item.document.id};
    return Column(
      key: const ValueKey('report-package'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          packageSectionsText(report.sections),
          key: const ValueKey('package-sections'),
          style: style,
        ),
        const SizedBox(height: 4),
        Text(
          packageCountsText(
            photos: report.photos.length,
            documents: report.documents.length,
          ),
          key: const ValueKey('package-counts'),
          style: style,
        ),
        const SizedBox(height: 4),
        Text(
          aboutSizeText(
            estimatedPdfBytes(report, pdfsGoIn: ref.watch(pdfsGoInProvider)),
          ),
          key: const ValueKey('package-size'),
          style: style,
        ),
        if (photosText != null)
          _leftOut(
            theme,
            part: photosPart,
            title: photosText,
            help: leftOutPhotosHelp,
            children: [
              for (final place in report.leftOutPlacePhotos)
                ListTile(
                  key: ValueKey('left-out-place-${place.placeId}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(place.placeName),
                  subtitle: Text(placePhotosText(place.photos.length)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpenPlacePhotos(place),
                ),
            ],
          ),
        if (documentsText != null)
          _leftOut(
            theme,
            part: documentsPart,
            title: documentsText,
            help: leftOutDocumentsHelp,
            children: [
              for (final document in report.propertyDocuments)
                CheckboxListTile(
                  key: ValueKey('package-document-${document.id}'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(document.fileName),
                  subtitle: Text(documentKindLabel(document.kind)),
                  value: included.contains(document.id),
                  onChanged: (checked) =>
                      onDocumentChanged(document, checked ?? false),
                ),
            ],
          ),
        if (report.hasPlanFiles)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s),
            child: Text(
              planFilesLeftOutText,
              key: const ValueKey('package-plan-files'),
              style: style,
            ),
          ),
      ],
    );
  }

  /// One kind's line, which opens to [help] and its list.
  Widget _leftOut(
    ThemeData theme, {
    required String part,
    required String title,
    required String help,
    required List<Widget> children,
  }) => ExpansionTile(
    key: ValueKey(part),
    initiallyExpanded: openParts.contains(part),
    onExpansionChanged: (open) => onPartChanged(part, open),
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: AppSpace.s),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    title: Text(title, style: theme.textTheme.bodyMedium),
    children: [
      Text(help, style: theme.secondaryText),
      ...children,
    ],
  );
}
