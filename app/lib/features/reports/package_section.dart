import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/report_providers.dart';
import '../../core/domain/report/report_review.dart';
import '../../core/domain/report/year_report.dart';

/// "The package" (S06-8 AC6; design 6.1, 6.7): the sections the PDF will
/// have, how many photos and documents, and about how big it will be (the
/// estimate, `estimatedPdfBytes`, with whether PDFs go in as the advice
/// has it, S06-25 AC5). Every report prints the form, so there is no
/// switch for it (O68).
class PackageSection extends ConsumerWidget {
  const PackageSection({super.key, required this.report});

  final YearReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      key: const ValueKey('report-package'),
      crossAxisAlignment: CrossAxisAlignment.start,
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
      ],
    );
  }
}
