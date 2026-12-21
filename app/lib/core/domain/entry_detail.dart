/// What the Entry screen shows for one log entry (S02-14 AC1, AC2).
library;

import 'activity.dart';
import 'census/census_kinds.dart';
import 'dashboard.dart';
import 'entry_list.dart';
import 'entry_rules.dart';
import 'formatting.dart';
import 'plan_rules.dart';

/// "Version 1", for an entry's plan version.
String versionLabel(int versionNumber) => 'Version $versionNumber';

/// The plan version shown for an entry with no version in effect on its
/// date.
const noVersionLabel = 'None';

/// "Logged by You on Mar 14, 2026 at 3:42 PM" (USR-6). [atLocal] is a
/// local time.
String loggedByLine(String user, DateTime atLocal) =>
    'Logged by $user on ${formatDateTime(atLocal)}';

/// "Last changed by You on Mar 15, 2026 at 9:05 AM" (USR-6). [atLocal] is
/// a local time.
String lastChangedLine(String user, DateTime atLocal) =>
    'Last changed by $user on ${formatDateTime(atLocal)}';

/// The parts of a log entry the Entry screen shows beyond [EntryInfo].
final class EntryRecord {
  EntryRecord({
    required this.entry,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.planVersionId,
    this.hours,
    this.costCents,
    this.performedBy,
    this.notes,
  });

  /// The entry, with its `createdAt`.
  final EntryInfo entry;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;

  /// The version in effect on the start date (PLN-9), or null.
  final String? planVersionId;
  final double? hours;
  final int? costCents;
  final String? performedBy;
  final String? notes;
}

/// The Entry screen's texts for one entry (S02-14 AC1, AC2). Optional
/// values that are empty are null, and aren't shown.
final class EntryDetail {
  const EntryDetail({
    required this.row,
    required this.versionText,
    required this.loggedText,
    this.changedText,
    this.hoursText,
    this.costText,
    this.performedBy,
    this.notes,
  });

  /// The date, title, activity, amount and chips, as in the Entries list.
  final EntryRow row;

  /// "Version 1", or "None".
  final String versionText;

  /// "Logged by You on Mar 14, 2026 at 3:42 PM".
  final String loggedText;

  /// "Last changed by You on …", or null when the entry was never edited.
  final String? changedText;

  /// "3.5 hours".
  final String? hoursText;

  /// "$1,250.00".
  final String? costText;
  final String? performedBy;
  final String? notes;

  String get dateText => row.dateLabel;
  String get title => row.title;
  Activity get activity => row.activity;
  String? get amountText => row.amountLabel;
  bool get isUnplanned => row.isUnplanned;
  bool get isOutsidePlanYears => row.isOutsidePlanYears;
  bool get isRetired => row.isRetired;
  bool get isLate => row.isLate;
}

/// The Entry screen's texts for [record] (S02-14 AC1, AC2).
///
/// [plans] are the property's saved versions; [today] is the local
/// calendar date, which picks the version that counts for the entry's year,
/// as on Entries. [localTime] turns a stored UTC instant into local time
/// (`(t) => t.toLocal()` in the app), so the domain never reads the time
/// zone (D2). The "Last changed" line shows only when `updatedAt` differs
/// from `createdAt`: a plan version moved by a new plan version isn't
/// stamped (S02-12 AC8, O7), so it never shows one. [censusKind] is the
/// entry's census record's kind, for its amount's word (S07-31 AC2).
EntryDetail entryDetail(
  EntryRecord record, {
  required PropertyPlans plans,
  required DateTime today,
  required String currentUserId,
  required DateTime Function(DateTime utc) localTime,
  CensusKind? censusKind,
}) {
  final entry = record.entry;
  final row = entryRows(
    year: entry.year,
    plan: plans.forYear(entry.year, today),
    plans: plans,
    entries: [entry],
    localTime: localTime,
    // A practice dropped during the year shows "Retired" (S02-16 AC8).
    retired: plans.retiredIn(entry.year, today),
    censusKinds: {entry.id: ?censusKind},
  ).single;
  final versionId = record.planVersionId;
  PlanVersionInfo? version;
  for (final v in plans.versions) {
    if (v.id == versionId) version = v;
  }
  final createdAt = entry.createdAt ?? record.updatedAt;
  final changed = !record.updatedAt.isAtSameMomentAs(createdAt);
  final hours = record.hours;
  final cost = record.costCents;
  return EntryDetail(
    row: row,
    versionText: version == null
        ? noVersionLabel
        : versionLabel(version.versionNumber),
    loggedText: loggedByLine(
      userLabel(record.createdBy, currentUserId),
      localTime(createdAt),
    ),
    changedText: changed
        ? lastChangedLine(
            userLabel(record.updatedBy, currentUserId),
            localTime(record.updatedAt),
          )
        : null,
    hoursText: hours == null ? null : formatHours(hours),
    costText: cost == null ? null : formatCost(cost),
    performedBy: _nonBlank(record.performedBy),
    notes: _nonBlank(record.notes),
  );
}

String? _nonBlank(String? text) =>
    text == null || text.trim().isEmpty ? null : text;
