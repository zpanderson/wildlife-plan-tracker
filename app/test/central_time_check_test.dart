// Tests that only mean something on a host in US Central time (S02-21).
//
// CI runs the suite twice: in UTC, where local and UTC dates agree, and with
// TZ=America/Chicago, where 6 pm on Dec 31 is already Jan 1 in UTC (D2). Run
// them locally with `TZ=America/Chicago flutter test` from `app/`.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import 'features/log/log_work_test.dart'
    show dateText, entryRow, logWorkFab, saveForm, storedEntries;
import 'support/home_helpers.dart';
import 'support/test_app.dart';

/// Whether the environment asks for Central time.
final bool _central = Platform.environment['TZ'] == 'America/Chicago';

/// The skip reason for every test here, or null in Central time.
final String? _skip = _central ? null : 'Runs only with TZ=America/Chicago';

void main() {
  test('S02-21 AC2: the host really is on Central time', () {
    final newYear = DateTime.utc(2027, 1, 1).toLocal();
    expect(newYear.isUtc, isFalse);
    expect(
      [newYear.year, newYear.month, newYear.day, newYear.hour],
      [2026, 12, 31, 18],
      reason: 'CST is UTC-6 on Jan 1',
    );
    final summer = DateTime.utc(2027, 7, 1, 12).toLocal();
    expect(
      [summer.year, summer.month, summer.day, summer.hour, summer.minute],
      [2027, 7, 1, 7, 0],
      reason: 'CDT is UTC-5 on Jul 1',
    );
  }, skip: _skip);

  testWidgets(
    'S02-21 AC3: at 2027-01-01 00:30 UTC (Dec 31, 6:30 PM Central) the '
    'selected year is 2026, a new entry defaults to Dec 31, 2026, and an '
    'entry saved then has no "Late" chip',
    (tester) async {
      useTallScreen(tester);
      final now = DateTime.utc(2027, 1, 1, 0, 30);
      final (app, _, _) = await appWithPlan(
        [practiceFields('Brush management', Activity.habitatControl)],
        startYear: 2026,
        now: now,
      );
      await app.pump(tester);

      // The year button, which Home and Entries share, shows the local year.
      expect(
        find.descendant(of: yearButton(), matching: find.text('2026')),
        findsOneWidget,
      );

      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      await tester.tap(logWorkFab());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brush management'));
      await tester.pumpAndSettle();
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');

      await saveForm(tester);
      final LogEntry entry = (await storedEntries(app)).single;
      expect(entry.startDate, DateTime.utc(2026, 12, 31));
      expect(entry.createdAt.toUtc(), now);
      expect(entryRow(entry), findsOneWidget);
      expect(find.text('Late'), findsNothing);
    },
    skip: _central == false,
  );
}
