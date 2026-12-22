import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/county_directory_provider.dart';
import '../catalog/property_location.dart';
import '../domain/formatting.dart';

/// The read-only "Appraisal district" section under "County" (S02-6 AC2,
/// AC5). It changes only when another county is picked (Q38). The name is
/// built from the county (Q80) and is never called official.
class DistrictSection extends ConsumerWidget {
  const DistrictSection({
    super.key,
    required this.location,
    this.showHeading = true,
  });

  /// Whether it shows its own heading; not inside a card that has it
  /// (S09-4, the property form's folds).
  final bool showHeading;

  final PropertyLocation location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final district = location.district;
    final List<Widget> body;
    if (location.hasPickedCounty) {
      final retrievedOn = switch (ref.watch(countyDirectoryProvider)) {
        AsyncData(:final value) => value.source.retrievedOn,
        _ => null,
      };
      body = [
        _detail(context, 'Name', district),
        _detail(context, 'Website', location.districtWebsite),
        _detail(context, 'Phone', location.districtPhone),
        _detail(context, 'Address', location.districtAddress),
        if (retrievedOn != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              districtSourceLine(formatDate(retrievedOn)),
              style: muted,
            ),
          ),
      ];
    } else if (district != null) {
      // Sprint 1's text, kept until a county is picked (AC5).
      body = [
        Text(district, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 4),
        Text(unpickedCountyHelper, style: muted),
      ];
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      key: const ValueKey('district-section'),
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeading) ...[
            Semantics(
              header: true,
              child: Text(
                'Appraisal district',
                style: theme.textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 8),
          ],
          ...body,
        ],
      ),
    );
  }

  static Widget _detail(BuildContext context, String label, String? value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value ?? notInDirectory, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
