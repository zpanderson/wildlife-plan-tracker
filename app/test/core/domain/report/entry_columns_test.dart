// S06-3 AC1, AC2, AC5: the entries' one list of columns (RPT-4, SYN-8,
// D6, D54; reports design 6.9): headers, types and order, each column's
// raw value, and the rows' order.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';

/// Version 1 of the entries' columns, written out once (2026-12-08) and
/// never edited: headers, types and order are permanent (D6, D54). A
/// column is only ever added after these.
const _version1 = <(String, ColumnType)>[
  ('Start date', ColumnType.date),
  ('End date', ColumnType.date),
  ('Activity', ColumnType.text),
  ('Practice', ColumnType.text),
  ('Plan status', ColumnType.text),
  ('Amount', ColumnType.number),
  ('Unit', ColumnType.text),
  ('Hours', ColumnType.number),
  ('Cost (USD)', ColumnType.number),
  ('Performed by', ColumnType.text),
  ('Map features', ColumnType.text),
  ('Logged on site', ColumnType.yesNo),
  ('Logged latitude', ColumnType.number),
  ('Logged longitude', ColumnType.number),
  ('Logged accuracy (m)', ColumnType.number),
  ('Notes', ColumnType.text),
  ('Photos', ColumnType.number),
  ('Documents', ColumnType.number),
  ('Entered late', ColumnType.yesNo),
  ('Plan version', ColumnType.number),
  ('Logged at (UTC)', ColumnType.instant),
  ('Last changed at (UTC)', ColumnType.instant),
  ('Entry ID', ColumnType.text),
];

/// The columns added after version 1, in the order they came.
const _added = [
  // S11-3 (2026-12-23).
  ('Details', ColumnType.text),
];

/// Whether [current] keeps [version1] as its prefix: the only change
/// allowed is a column added at the end.
bool _keepsVersion1(
  List<ExportColumn<ExportedEntry>> current,
  List<(String, ColumnType)> version1,
) =>
    current.length >= version1.length &&
    [
      for (final (i, (header, type)) in version1.indexed)
        current[i].header == header && current[i].type == type,
    ].every((same) => same);

ExportedEntry _entry({
  String id = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
  DateTime? start,
  DateTime? end,
  ExportPlanStatus status = ExportPlanStatus.planned,
  double? amount = 12.5,
  PracticeUnit? unit = PracticeUnit.acres,
  double? hours,
  int? costCents,
  Iterable<String> features = const [],
  bool? onSite,
  bool late = false,
  int? planVersion = 2,
  DateTime? created,
  String? details,
}) => ExportedEntry(
  id: id,
  startDate: start ?? DateTime.utc(2026, 3, 1),
  endDate: end ?? start ?? DateTime.utc(2026, 3, 1),
  activity: Activity.habitatControl,
  practice: 'Brush management',
  planStatus: status,
  amount: amount,
  unit: unit,
  hours: hours,
  costCents: costCents,
  performedBy: 'Contractor',
  featureNames: features,
  loggedOnSite: onSite,
  loggedLatitude: onSite == null ? null : 30.7512345678,
  loggedLongitude: onSite == null ? null : -98.6798765432,
  loggedAccuracyM: onSite == null ? null : 4.2,
  notes: 'Cut cedar',
  photoCount: 3,
  documentCount: 1,
  isLate: late,
  planVersionNumber: planVersion,
  createdAt: created ?? DateTime.utc(2026, 3, 1, 23, 59, 59, 999),
  updatedAt: DateTime.utc(2026, 3, 2, 0, 0, 0, 1),
  details: details,
);

/// [entry]'s value under the column headed [header].
Object? _value(ExportedEntry entry, String header) =>
    entryColumns.singleWhere((c) => c.header == header).value(entry);

void main() {
  group('S06-3 AC1: the entries\' columns, version 1', () {
    test('S06-3 AC1: version 1 is design 6.9\'s 23 columns with their '
        'headers, types and order', () {
      // S11-3 (2026-12-23): "Details" came after them, as D54 allows.
      expect(_version1, hasLength(23));
      expect(
        [for (final c in entryColumns) (c.header, c.type)],
        [..._version1, ..._added],
      );
      expect(
        entryColumns
            .where((c) => c.fractionDigits != null)
            .map((c) => (c.header, c.fractionDigits)),
        [('Cost (USD)', 2)],
      );
    });

    test('S06-3 AC1: the version 1 list is a prefix of the current one, so '
        'a column can only be added at the end; a rename, a move or a '
        'removal fails', () {
      expect(_keepsVersion1(entryColumns, _version1), isTrue);
      // A column added at the end keeps version 1.
      final added = [
        ...entryColumns,
        ExportColumn<ExportedEntry>('Logged by', ColumnType.text, (e) => null),
      ];
      expect(_keepsVersion1(added, _version1), isTrue);
      // A rename, a move, a removal and a new type each break it.
      final renamed = [...entryColumns]
        ..[3] = ExportColumn<ExportedEntry>(
          'Practice name',
          ColumnType.text,
          (e) => e.practice,
        );
      final moved = [...entryColumns]
        ..removeAt(22)
        ..insert(0, entryColumns[22]);
      final removed = [...entryColumns]..removeAt(10);
      final retyped = [...entryColumns]
        ..[19] = ExportColumn<ExportedEntry>(
          'Plan version',
          ColumnType.text,
          (e) => '${e.planVersionNumber}',
        );
      final inserted = [...entryColumns]
        ..insert(
          5,
          ExportColumn<ExportedEntry>('New', ColumnType.text, (e) => null),
        );
      for (final (name, list) in [
        ('renamed', renamed),
        ('moved', moved),
        ('removed', removed),
        ('retyped', retyped),
        ('inserted', inserted),
      ]) {
        expect(_keepsVersion1(list, _version1), isFalse, reason: name);
      }
    });

    test('S11-3: "Details" is the last column, after "Entry ID", and gives '
        'the entry\'s text; null with no answers', () {
      expect(entryColumns[22].header, 'Entry ID');
      expect(entryColumns[23].header, 'Details');
      expect(entryColumns, hasLength(24));
      const text = 'What did you plant? Milo, cowpeas.';
      expect(_value(_entry(details: text), 'Details'), text);
      expect(_value(_entry(), 'Details'), isNull);
    });

    test('S06-3 AC1: the list can\'t be changed at run time', () {
      expect(
        () => entryColumns.add(entryColumns.first),
        throwsUnsupportedError,
      );
    });
  });

  group('S06-3 AC2: each column\'s value', () {
    test('S06-3 AC2: a one-day entry has its end date equal to the start; a '
        'ranged one keeps both', () {
      final oneDay = _entry(start: DateTime.utc(2026, 3, 1));
      expect(_value(oneDay, 'Start date'), DateTime.utc(2026, 3, 1));
      expect(_value(oneDay, 'End date'), DateTime.utc(2026, 3, 1));
      final ranged = _entry(
        start: DateTime.utc(2026, 3, 1),
        end: DateTime.utc(2026, 3, 4),
      );
      expect(_value(ranged, 'Start date'), DateTime.utc(2026, 3, 1));
      expect(_value(ranged, 'End date'), DateTime.utc(2026, 3, 4));
    });

    test('S06-3 AC2: each plan status reads "Planned", "Retired", '
        '"Outside plan years" or "Unplanned"', () {
      expect(
        [
          for (final status in ExportPlanStatus.values)
            _value(_entry(status: status), 'Plan status'),
        ],
        ['Planned', 'Retired', 'Outside plan years', 'Unplanned'],
      );
    });

    test("S06-3 AC2: the activity is its column's text, the practice its "
        'text, the unit its stored name', () {
      final entry = _entry(unit: PracticeUnit.gallons);
      expect(_value(entry, 'Activity'), 'Habitat control');
      expect(_value(entry, 'Practice'), 'Brush management');
      expect(_value(entry, 'Amount'), 12.5);
      expect(_value(entry, 'Unit'), 'gallons');
      expect(
        [
          for (final unit in PracticeUnit.values)
            _value(_entry(unit: unit), 'Unit'),
        ],
        ['acres', 'miles', 'each', 'gallons', 'hours', 'head'],
      );
    });

    test('S06-3 AC2: no amount leaves the amount and the unit blank', () {
      final entry = _entry(amount: null, unit: PracticeUnit.acres);
      expect(_value(entry, 'Amount'), isNull);
      expect(_value(entry, 'Unit'), isNull);
    });

    test('S06-3 AC2: the cost is in dollars from cents (12345 is 123.45, 5 '
        'is 0.05, none is blank), written with two decimals', () {
      expect(_value(_entry(costCents: 12345), 'Cost (USD)'), 123.45);
      expect(_value(_entry(costCents: 5), 'Cost (USD)'), 0.05);
      expect(_value(_entry(costCents: 0), 'Cost (USD)'), 0);
      expect(_value(_entry(), 'Cost (USD)'), isNull);
    });

    test('S06-3 AC2: several features are their names joined with "; ", in '
        'name order (ignoring case); none is blank', () {
      expect(
        _value(
          _entry(features: ['north feeder', 'Gate 2', 'Feeder 1', 'gate 1']),
          'Map features',
        ),
        'Feeder 1; gate 1; Gate 2; north feeder',
      );
      expect(_value(_entry(features: ['Tank']), 'Map features'), 'Tank');
      expect(_value(_entry(), 'Map features'), isNull);
    });

    test('S06-3 AC2: "Logged on site" is yes, no, or blank when where it '
        'was logged wasn\'t recorded; the position is as stored', () {
      expect(_value(_entry(onSite: true), 'Logged on site'), isTrue);
      expect(_value(_entry(onSite: false), 'Logged on site'), isFalse);
      expect(_value(_entry(), 'Logged on site'), isNull);
      final logged = _entry(onSite: false);
      expect(_value(logged, 'Logged latitude'), 30.7512345678);
      expect(_value(logged, 'Logged longitude'), -98.6798765432);
      expect(_value(logged, 'Logged accuracy (m)'), 4.2);
      expect(_value(_entry(), 'Logged latitude'), isNull);
    });

    test('S06-3 AC2: a late entry is "Entered late" yes, else no', () {
      expect(_value(_entry(late: true), 'Entered late'), isTrue);
      expect(_value(_entry(), 'Entered late'), isFalse);
    });

    test('S06-3 AC2: no plan version is blank; one is its number', () {
      expect(_value(_entry(planVersion: null), 'Plan version'), isNull);
      expect(_value(_entry(planVersion: 3), 'Plan version'), 3);
    });

    test('S06-3 AC2: the instants are the entry\'s, in UTC; the counts, '
        'notes, performer and id as given', () {
      final entry = _entry();
      expect(
        _value(entry, 'Logged at (UTC)'),
        DateTime.utc(2026, 3, 1, 23, 59, 59, 999),
      );
      expect(
        _value(entry, 'Last changed at (UTC)'),
        DateTime.utc(2026, 3, 2, 0, 0, 0, 1),
      );
      expect(_value(entry, 'Photos'), 3);
      expect(_value(entry, 'Documents'), 1);
      expect(_value(entry, 'Notes'), 'Cut cedar');
      expect(_value(entry, 'Performed by'), 'Contractor');
      expect(_value(entry, 'Entry ID'), 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
      expect(_value(_entry(hours: 6.5), 'Hours'), 6.5);
    });
  });

  group('S06-3 AC5: the rows\' order', () {
    test('S06-3 AC5: entries in any order come by start date, then when '
        'logged (created_at), then id', () {
      final a = _entry(
        id: 'b',
        start: DateTime.utc(2026, 2, 1),
        created: DateTime.utc(2026, 5, 1),
      );
      final b = _entry(
        id: 'z',
        start: DateTime.utc(2026, 3, 1),
        created: DateTime.utc(2026, 3, 1, 8),
      );
      final c = _entry(
        id: 'a',
        start: DateTime.utc(2026, 3, 1),
        created: DateTime.utc(2026, 3, 1, 9),
      );
      final d = _entry(
        id: 'b',
        start: DateTime.utc(2026, 3, 1),
        created: DateTime.utc(2026, 3, 1, 9),
      );
      final e = _entry(
        id: 'a',
        start: DateTime.utc(2026, 11, 30),
        created: DateTime.utc(2026, 1, 1),
      );
      final ordered = [a, b, c, d, e];
      for (final given in [
        [e, d, c, b, a],
        [c, a, e, b, d],
        [b, e, a, d, c],
      ]) {
        expect(sortExportedEntries(given), ordered);
      }
      final given = [e, d, c, b, a];
      sortExportedEntries(given);
      expect(given, [e, d, c, b, a], reason: 'the list given is unchanged');
    });
  });

  group('QA S06-3 (round 1)', () {
    test('QA S06-3 AC2 (round 1): an amount of 0 is an amount, so its unit '
        'shows; an amount with no unit leaves the unit blank; features of '
        'the same name in two cases both show, and an entry\'s list of '
        'names is left as it was given', () {
      expect(_value(_entry(amount: 0), 'Amount'), 0);
      expect(_value(_entry(amount: 0), 'Unit'), 'acres');
      expect(_value(_entry(unit: null), 'Unit'), isNull);
      final names = ['gate', 'Gate', 'Feeder'];
      final entry = _entry(features: names);
      expect(_value(entry, 'Map features'), 'Feeder; Gate; gate');
      expect(entry.featureNames, ['gate', 'Gate', 'Feeder']);
      expect(() => entry.featureNames.add('x'), throwsUnsupportedError);
    });

    test('QA S06-3 AC5 (round 1): the order holds across a year end and for '
        'entries logged in the same millisecond: by start date, then when '
        'logged, then id', () {
      final logged = DateTime.utc(2027, 1, 1, 0, 0, 0, 5);
      final dec31 = _entry(id: 'z', start: DateTime.utc(2026, 12, 31));
      final jan1b = _entry(
        id: 'b',
        start: DateTime.utc(2027, 1, 1),
        created: logged,
      );
      final jan1a = _entry(
        id: 'a',
        start: DateTime.utc(2027, 1, 1),
        created: logged,
      );
      final jan1Early = _entry(
        id: 'c',
        start: DateTime.utc(2027, 1, 1),
        created: logged.subtract(const Duration(milliseconds: 1)),
      );
      expect(sortExportedEntries([jan1b, jan1a, dec31, jan1Early]), [
        dec31,
        jan1Early,
        jan1a,
        jan1b,
      ]);
      expect(sortExportedEntries(const []), isEmpty);
    });
  });

  group('S06-7 AC8: the Activity column writes its own seven values', () {
    // Written out once (2026-12-08) and never edited: a value is never
    // reworded or translated, and the list only grows (D54 as amended).
    const pinned = {
      Activity.habitatControl: 'Habitat control',
      Activity.erosionControl: 'Erosion control',
      Activity.predatorControl: 'Predator control',
      Activity.supplementalWater: 'Supplemental water',
      Activity.supplementalFood: 'Supplemental food',
      Activity.supplementalShelter: 'Supplemental shelter',
      Activity.census: 'Census counts',
    };

    test('S06-7 AC8: each of the seven activities has its pinned value, '
        'from exportActivityText, and the column writes it', () {
      expect(pinned.keys, unorderedEquals(Activity.values));
      for (final MapEntry(key: activity, value: text) in pinned.entries) {
        expect(exportActivityText(activity), text, reason: activity.name);
        final entry = ExportedEntry(
          id: 'id',
          startDate: DateTime.utc(2026, 3, 1),
          endDate: DateTime.utc(2026, 3, 1),
          activity: activity,
          practice: null,
          planStatus: ExportPlanStatus.planned,
          isLate: false,
          createdAt: DateTime.utc(2026, 3, 1),
          updatedAt: DateTime.utc(2026, 3, 1),
        );
        expect(_value(entry, 'Activity'), text, reason: activity.name);
      }
    });

    test("S06-7 AC8: the column's values are the seven distinct texts, so no "
        'two activities read alike in a spreadsheet', () {
      expect({
        for (final activity in Activity.values) exportActivityText(activity),
      }, hasLength(7));
    });
  });
}
