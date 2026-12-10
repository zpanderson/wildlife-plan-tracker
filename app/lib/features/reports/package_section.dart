import 'package:material_ui/material_ui.dart';

import '../../core/domain/report/report_review.dart';
import '../../core/domain/report/year_report.dart';

/// "The package" (S06-8 AC6; design 6.1, 6.7): the sections the PDF will
/// have, how many photos and documents, and about how big it will be (the
/// estimate, `estimatedPdfBytes`). Every report prints the form, so there
/// is no switch for it (O68).
class PackageSection extends StatelessWidget {
  const PackageSection({super.key, required this.report});

  final YearReport report;

  @override
  Widget build(BuildContext context) {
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
          aboutSizeText(estimatedPdfBytes(report)),
          key: const ValueKey('package-size'),
          style: style,
        ),
      ],
    );
  }
}
