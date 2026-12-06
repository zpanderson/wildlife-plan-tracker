import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/photo_providers.dart';
import '../../core/domain/map/logged_site.dart';

/// Where an entry was logged, against the property's boundary as it was on
/// the entry's start date (S03-19 AC6, AC7; S03-6 AC15, Q75; S05-8 AC3,
/// D37): worked out each time it is shown, never stored. Null while the
/// boundary loads, so a recorded position never flashes the wrong line.
typedef LoggedSite = ({LoggedSiteStatus status, String line});

/// [entry]'s [LoggedSite], following the boundary as it is drawn, changed
/// or deleted (S03-12), read on the entry's start date (S05-8 AC3): an
/// entry logged in a pasture later sold still reads "Logged on site".
LoggedSite? watchLoggedSite(WidgetRef ref, LogEntry entry) {
  final point = loggedPointOf(entry);
  if (point == null) {
    return (status: LoggedSiteStatus.notRecorded, line: loggedNotRecordedLine);
  }
  final boundary = ref.watch(
    loggedSiteBoundaryProvider((
      propertyId: entry.propertyId,
      date: entry.startDate,
    )),
  );
  if (!boundary.hasValue && !boundary.hasError) return null;
  // A stored boundary that can't be read gives the position alone (S04-29
  // AC2, Q131); a boundary that failed to load is treated as none.
  final status = loggedSiteStatus(
    point,
    entry.loggedAccuracyM,
    boundary.value?.area,
    boundaryUnreadable: boundary.value?.isUnreadable ?? false,
  );
  return (
    status: status,
    line: loggedSiteLine(
      status,
      position: point,
      accuracyMeters: entry.loggedAccuracyM,
    ),
  );
}

/// The Entry screen's line under "Logged by …" (S03-19 AC6).
class LoggedSiteLine extends StatelessWidget {
  const LoggedSiteLine(this.site, {super.key});

  final LoggedSite site;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        site.line,
        key: const ValueKey('entry-logged-site'),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
