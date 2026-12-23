// S06-3 AC3, AC4: the CSV's text (RPT-4, D2, D54; reports design 6.9):
// UTF-8 with a byte order mark, CRLF, RFC 4180 quoting, plain numbers,
// ISO dates and instants, "Yes" and "No", and the apostrophe guard on text
// cells only.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/number_input.dart'
    show maxCostDollars;
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';

const _header =
    'Start date,End date,Activity,Practice,Plan status,Amount,Unit,Hours,'
    'Cost (USD),Performed by,Map features,Logged on site,Logged latitude,'
    'Logged longitude,Logged accuracy (m),Notes,Photos,Documents,'
    'Entered late,Plan version,Logged at (UTC),Last changed at (UTC),'
    // S11-3 (2026-12-23): one new last column.
    'Entry ID,Details';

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
  String? details,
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
  details: details,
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
        // S11-3 (2026-12-23): then "Details", blank with no answers.
        'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee,',
      );
    });

    test('S11-3: "Details" is the last cell, with quotes, commas, line '
        'breaks and a formula start escaped as in the notes; every cell '
        'before it is as without it', () {
      final without = _row(csvText(entryColumns, [_entry()]));
      for (final (details, cell) in [
        (
          'What did you plant? Milo, cowpeas.',
          '"What did you plant? Milo, cowpeas."',
        ),
        ('Fertilized? Yes.', 'Fertilized? Yes.'),
        ('Rate: 2" deep.', '"Rate: 2"" deep."'),
        ('Rate: one\ntwo.', '"Rate: one\ntwo."'),
        ('Rate: one\r\ntwo.', '"Rate: one\r\ntwo."'),
        ('=1+1', "'=1+1"),
      ]) {
        expect(
          _row(csvText(entryColumns, [_entry(details: details)])),
          '$without$cell',
          reason: details,
        );
      }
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

  group('QA S06-3 (round 1)', () {
    test('QA S06-3 AC2 (round 1): the Activity '
        "cells are the app's seven activity labels, pinned here so a change "
        "to a label can't change the export unseen", () {
      expect(
        [
          for (final activity in Activity.values)
            csvText(entryColumns, [
              ExportedEntry(
                id: 'id',
                startDate: DateTime.utc(2026, 3, 1),
                endDate: DateTime.utc(2026, 3, 1),
                activity: activity,
                practice: null,
                planStatus: ExportPlanStatus.planned,
                isLate: false,
                createdAt: DateTime.utc(2026, 3, 1),
                updatedAt: DateTime.utc(2026, 3, 1),
              ),
            ]).split('\r\n')[1].split(',')[2],
        ],
        [
          'Habitat control',
          'Erosion control',
          'Predator control',
          'Supplemental water',
          'Supplemental food',
          'Supplemental shelter',
          'Census counts',
        ],
      );
    });

    /// RFC 4180 read back: records of fields, split on commas and CRLF
    /// outside quotes, with doubled quotes undone. Written apart from the
    /// writer, so the two can't share a mistake.
    List<List<String>> readCsv(String text) {
      final records = <List<String>>[];
      var record = <String>[];
      final field = StringBuffer();
      var quoted = false;
      var i = 0;
      while (i < text.length) {
        final c = text[i];
        if (quoted) {
          if (c == '"' && i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i += 2;
            continue;
          }
          if (c == '"') {
            quoted = false;
          } else {
            field.write(c);
          }
          i++;
          continue;
        }
        if (c == '"') {
          expect(field.toString(), isEmpty, reason: 'a quote mid-field');
          quoted = true;
        } else if (c == ',') {
          record.add(field.toString());
          field.clear();
        } else if (c == '\r') {
          expect(text[i + 1], '\n', reason: 'a bare CR outside quotes');
          record.add(field.toString());
          field.clear();
          records.add(record);
          record = <String>[];
          i++;
        } else {
          expect(c, isNot('\n'), reason: 'a bare LF outside quotes');
          field.write(c);
        }
        i++;
      }
      expect(quoted, isFalse, reason: 'an open quote at the end');
      expect(record, isEmpty, reason: 'the last line ends with CRLF');
      expect(field.toString(), isEmpty);
      return records;
    }

    test('QA S06-3 AC3, AC4 (round 1): rows full of commas, quotes, CR, LF, '
        'CRLF, edge spaces and tabs, formula starts, accents, emoji and a '
        '2,000-character note read back by an RFC 4180 reader as 24 cells '
        'each, every text cell exactly its guarded raw value', () {
      final nasty = [
        'a,b',
        '"',
        '""',
        'x\ry',
        'x\ny',
        'x\r\ny',
        '\r\n',
        ' ',
        '\t',
        ' lead',
        'trail\t',
        '=1+1',
        '+',
        '-',
        '@',
        '\t=x',
        '\r=x',
        "'already",
        'é “ü” 🦌 ☐',
        '',
        '${'ab,"c\r\n' * 285}vwxyz',
      ];
      expect(nasty.last.length, 2000);
      final entries = [
        for (final (i, text) in nasty.indexed)
          _entry(
            notes: text,
            practice: nasty[(i + 3) % nasty.length],
            performedBy: nasty[(i + 7) % nasty.length],
            features: [text, nasty[(i + 11) % nasty.length]],
            details: nasty[(i + 5) % nasty.length],
          ),
      ];
      final text = csvText(entryColumns, entries);
      expect(text.indexOf(csvByteOrderMark), 0);
      expect(text.lastIndexOf(csvByteOrderMark), 0);
      // (Dart's utf8.decode drops a leading byte order mark, so the
      // bytes are compared.)
      expect(csvBytes(entryColumns, entries), [
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode(text.substring(1)),
      ]);
      final records = readCsv(text.substring(1));
      expect(records, hasLength(entries.length + 1));
      expect(records.first, [for (final c in entryColumns) c.header]);
      for (final (i, entry) in entries.indexed) {
        final cells = records[i + 1];
        // S11-3 (2026-12-23): was 23, before "Details".
        expect(cells, hasLength(24), reason: 'row $i');
        for (final (j, column) in entryColumns.indexed) {
          final raw = column.value(entry);
          final expected = raw == null
              ? ''
              : column.type == ColumnType.text
              ? guardCsvText(raw as String)
              : csvCell(column, raw);
          expect(cells[j], expected, reason: 'row $i, ${column.header}');
        }
      }
    });

    test('QA S06-3 AC2, AC3 (round 1): the cost is exact for every cent from '
        '0 to 20,000.00 dollars and for the top 10,000 cents below the '
        "app's largest cost (10,000,000.00 dollars)", () {
      final cost = entryColumns.singleWhere((c) => c.header == 'Cost (USD)');
      String exact(int cents) =>
          '${cents ~/ 100}.${'${cents % 100}'.padLeft(2, '0')}';
      final top = (maxCostDollars * 100).round();
      expect(top, 1000000000);
      for (final cents in [
        for (var c = 0; c <= 2000000; c++) c,
        for (var c = top - 10000; c <= top; c++) c,
      ]) {
        final written = csvCell(cost, cost.value(_entry(costCents: cents)));
        if (written != exact(cents)) {
          fail('$cents cents written as $written');
        }
      }
    });

    test('QA S06-3 AC2, AC3 (round 1): an instant given in local time near '
        'midnight is written in UTC in any time zone; a zero amount keeps '
        'its unit; numbers below zero and zero are not guarded', () {
      final utc = DateTime.utc(2026, 12, 31, 23, 30, 0, 250);
      final local = utc.toLocal();
      expect(csvInstant(local), '2026-12-31T23:30:00.250Z');
      expect(
        csvInstant(DateTime.utc(2027, 1, 1, 0, 0, 0, 1).toLocal()),
        '2027-01-01T00:00:00.001Z',
      );
      final row = _row(
        csvText(entryColumns, [
          ExportedEntry(
            id: 'id',
            startDate: DateTime.utc(2026, 12, 31),
            endDate: DateTime.utc(2027, 1, 1),
            activity: Activity.census,
            practice: '',
            planStatus: ExportPlanStatus.unplanned,
            amount: 0,
            unit: PracticeUnit.head,
            hours: -1.5,
            costCents: -5,
            loggedOnSite: true,
            loggedLatitude: -0.000001,
            loggedLongitude: -180,
            loggedAccuracyM: 0,
            isLate: false,
            createdAt: local,
            updatedAt: DateTime.utc(2027, 1, 1, 0, 0, 0, 1).toLocal(),
          ),
        ]),
      );
      expect(
        row,
        '2026-12-31,2027-01-01,Census counts,,Unplanned,0,head,-1.5,-0.05,,,Yes,'
        '-0.000001,-180,0,,0,0,No,,2026-12-31T23:30:00.250Z,'
        '2027-01-01T00:00:00.001Z,id,',
      );
    });
  });
}
