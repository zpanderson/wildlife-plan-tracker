// S06-3 AC3, AC4: the CSV's text (RPT-4, D2, D54; reports design 6.9):
// UTF-8 with a byte order mark, CRLF, RFC 4180 quoting, plain numbers,
// ISO dates and instants, "Yes" and "No", and the apostrophe guard on text
// cells only.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';

const _header =
    'Start date,End date,Activity,Practice,Plan status,Amount,Unit,Hours,'
    'Cost (USD),Performed by,Map features,Logged on site,Logged latitude,'
    'Logged longitude,Logged accuracy (m),Notes,Photos,Documents,'
    'Entered late,Plan version,Logged at (UTC),Last changed at (UTC),'
    'Entry ID';

ExportedEntry _entry({
  String? practice = 'Brush management',
  String? notes,
  String? performedBy,
  double? amount = 1234.5,
  double? hours = 6,
  int? costCents = 123456,
  bool? onSite = false,
  double? longitude = -98.6798765432,
  Iterable<String> features = const ['Feeder 1', 'Gate'],
}) => ExportedEntry(
  id: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
  startDate: DateTime.utc(2026, 3, 1),
  endDate: DateTime.utc(2026, 3, 4),
  activity: Activity.habitatControl,
  practice: practice,
  planStatus: ExportPlanStatus.planned,
  amount: amount,
  unit: PracticeUnit.acres,
  hours: hours,
  costCents: costCents,
  performedBy: performedBy,
  featureNames: features,
  loggedOnSite: onSite,
  loggedLatitude: onSite == null ? null : 30.75,
  loggedLongitude: onSite == null ? null : longitude,
  loggedAccuracyM: onSite == null ? null : 4.25,
  notes: notes,
  photoCount: 3,
  documentCount: 0,
  isLate: true,
  planVersionNumber: 2,
  createdAt: DateTime.utc(2026, 3, 1, 23, 59, 59, 999, 999),
  updatedAt: DateTime.utc(2027, 1, 2, 3, 4, 5, 6),
);

/// The cells of the one data line of [text], split by hand: the text
/// between the header's CRLF and the last CRLF.
String _row(String text) {
  final body = text.substring(csvByteOrderMark.length);
  final first = body.indexOf(csvLineEnd);
  return body.substring(first + 2, body.length - 2);
}

void main() {
  group('S06-3 AC3: the file', () {
    test('S06-3 AC3: it starts with the UTF-8 byte order mark, ends every '
        'line with CRLF, and writes a plain row as design 6.9 has it', () {
      final text = csvText(entryColumns, [_entry()]);
      expect(text, startsWith('\uFEFF$_header\r\n'));
      expect(utf8.encode(text).take(3), [0xEF, 0xBB, 0xBF]);
      expect(csvBytes(entryColumns, [_entry()]), utf8.encode(text));
      expect(text, endsWith('\r\n'));
      expect(text.replaceAll('\r\n', ''), isNot(contains('\n')));
      expect(text.replaceAll('\r\n', ''), isNot(contains('\r')));
      expect(
        _row(text),
        '2026-03-01,2026-03-04,Habitat control,Brush management,Planned,'
        '1234.5,acres,6,1234.56,,Feeder 1; Gate,No,30.75,-98.6798765432,'
        '4.25,,3,0,Yes,2,2026-03-01T23:59:59.999Z,2027-01-02T03:04:05.006Z,'
        'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
      );
    });

    test('S06-3 AC3: given no rows, it is the byte order mark, the header '
        'and CRLF', () {
      expect(csvText(entryColumns, const []), '\uFEFF$_header\r\n');
    });

    test('S06-3 AC3: a cell holding a comma, a quote, a line break or a '
        'leading or trailing space is quoted, with its quotes doubled; '
        'others are not', () {
      for (final (notes, cell) in [
        ('a, b', '"a, b"'),
        ('6" pipe', '"6"" pipe"'),
        ('"quoted"', '"""quoted"""'),
        ('line one\nline two', '"line one\nline two"'),
        ('line one\r\nline two', '"line one\r\nline two"'),
        (' leading', '" leading"'),
        ('trailing ', '"trailing "'),
        ('trailing tab\t', '"trailing tab\t"'),
        ('inner space', 'inner space'),
        ('“curly” ✓ é 🦌', '“curly” ✓ é 🦌'),
        ("it's", "it's"),
        ('', ''),
      ]) {
        expect(
          _row(csvText(entryColumns, [_entry(notes: notes)])),
          contains(',4.25,$cell,3,0,'),
          reason: notes,
        );
        expect(csvField(notes), cell, reason: notes);
      }
    });

    test('S06-3 AC3: numbers have "." and no thousands separator, no unit '
        'and no exponent; amounts and hours in their shortest form, the '
        'cost always with two decimals', () {
      for (final (value, text) in [
        (12.5, '12.5'),
        (12.0, '12'),
        (1234567.25, '1234567.25'),
        (0.1, '0.1'),
        (-98.6798765432, '-98.6798765432'),
        (1e21, '1000000000000000000000'),
        (0.0000001, '0.0000001'),
        (-0.0, '0'),
      ]) {
        expect(csvNumber(value), text, reason: '$value');
      }
      expect(csvNumber(42), '42');
      for (final (value, text) in [
        (123.45, '123.45'),
        (0.05, '0.05'),
        (0, '0.00'),
        (1234567.8, '1234567.80'),
        (12, '12.00'),
      ]) {
        expect(csvNumber(value, fractionDigits: 2), text, reason: '$value');
      }
      for (final (cents, cell) in [
        (12345, '123.45'),
        (5, '0.05'),
        (100000000, '1000000.00'),
        (null, ''),
      ]) {
        final row = _row(csvText(entryColumns, [_entry(costCents: cents)]));
        expect(row, contains(',acres,6,$cell,,'), reason: '$cents');
      }
      expect(() => csvNumber(double.nan), throwsArgumentError);
      expect(() => csvNumber(double.infinity), throwsArgumentError);
    });

    test('S06-3 AC3: dates are YYYY-MM-DD, instants UTC with milliseconds '
        'and Z, and yes or no "Yes" or "No"; no value is an empty cell', () {
      expect(csvDate(DateTime.utc(2026, 1, 5)), '2026-01-05');
      expect(csvDate(DateTime.utc(987, 12, 31)), '0987-12-31');
      expect(
        csvInstant(DateTime.utc(2026, 3, 14, 10, 30, 15, 123, 456)),
        '2026-03-14T10:30:15.123Z',
      );
      expect(
        csvInstant(DateTime.utc(2026, 3, 14, 10, 30, 15)),
        '2026-03-14T10:30:15.000Z',
      );
      // A local moment is written in UTC.
      final local = DateTime(2026, 12, 31, 23, 30);
      expect(csvInstant(local), csvInstant(local.toUtc()));
      final yes = entryColumns.singleWhere((c) => c.header == 'Entered late');
      expect(csvCell(yes, true), 'Yes');
      expect(csvCell(yes, false), 'No');
      expect(csvCell(yes, null), '');
      final blank = _row(
        csvText(entryColumns, [
          _entry(
            practice: null,
            amount: null,
            hours: null,
            costCents: null,
            onSite: null,
            features: const [],
          ),
        ]),
      );
      expect(
        blank,
        startsWith(
          '2026-03-01,2026-03-04,Habitat control,,Planned,,,,,,,,,,,,3,0,Yes,2,',
        ),
      );
    });

    test('S06-3 AC3: a value of the wrong type for its column is a '
        'mistake, not a cell', () {
      final date = entryColumns.first;
      expect(() => csvCell(date, '2026-03-01'), throwsArgumentError);
      final number = entryColumns.singleWhere((c) => c.header == 'Amount');
      expect(() => csvCell(number, '12'), throwsArgumentError);
    });
  });

  group('S06-3 AC4: the apostrophe guard', () {
    test('S06-3 AC4: a text cell starting with =, +, -, @, a tab or a '
        'carriage return gets an apostrophe in front (and is quoted when it '
        'needs to be)', () {
      for (final (notes, cell) in [
        ('=SUM(A1:A2)', "'=SUM(A1:A2)"),
        ('+1 555 0100', "'+1 555 0100"),
        ('-5 head', "'-5 head"),
        ('@home', "'@home"),
        ('\tindented', "'\tindented"),
        ('\rreturn', '"\'\rreturn"'),
        ('=HYPERLINK("x")', '"\'=HYPERLINK(""x"")"'),
        ('a=b', 'a=b'),
        (' =x', '" =x"'),
      ]) {
        expect(
          _row(csvText(entryColumns, [_entry(notes: notes)])),
          contains(',4.25,$cell,3,0,'),
          reason: notes,
        );
      }
      // Every text column, not only the notes.
      final row = _row(
        csvText(entryColumns, [
          _entry(
            practice: '=cmd',
            performedBy: '@crew',
            features: const ['-north', '+south'],
          ),
        ]),
      );
      expect(row, contains(",'=cmd,Planned,"));
      expect(row, contains(",'@crew,'+south; -north,"));
      expect(guardCsvText(''), '');
    });

    test("S06-3 AC4: a negative longitude, a date and an instant don't get "
        'one: they are the app\'s own cells', () {
      final row = _row(
        csvText(entryColumns, [_entry(longitude: -98.6798765432)]),
      );
      expect(row, contains(',30.75,-98.6798765432,4.25,'));
      expect(row, isNot(contains("'")));
      expect(row, startsWith('2026-03-01,2026-03-04,'));
      expect(row, contains(',2026-03-01T23:59:59.999Z,'));
      final longitude = entryColumns.singleWhere(
        (c) => c.header == 'Logged longitude',
      );
      expect(csvCell(longitude, -0.5), '-0.5');
      // The raw values carry no guard (D54): the Sheet writes them as they
      // are.
      expect(
        entryColumns
            .singleWhere((c) => c.header == 'Notes')
            .value(_entry(notes: '=x')),
        '=x',
      );
    });
  });
}
