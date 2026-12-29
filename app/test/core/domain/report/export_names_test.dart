// S06-7 AC2 to AC4: the names of the CSV export and the PDF's share copy
// (reports design 6.8, 6.9), with the property's name made safe by one
// function.
import 'dart:convert' show utf8;

import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/export_names.dart';

int _bytes(String text) => utf8.encode(text).length;

void main() {
  group('S06-7 AC2: the names', () {
    test('S06-7 AC2: the CSV is "2026 entries - Home Ranch.csv"', () {
      expect(
        csvExportFileName(2026, 'Home Ranch'),
        '2026 entries - Home Ranch.csv',
      );
    });

    test('S06-7 AC3: the PDF\'s share name is "2026 Annual Report - Home '
        'Ranch.pdf", made safe by the same function', () {
      expect(
        reportShareFileName(2026, 'Home Ranch'),
        '2026 Annual Report - Home Ranch.pdf',
      );
      expect(
        reportShareFileName(2026, ' a/b:c. '),
        '2026 Annual Report - a-b-c.pdf',
      );
      expect(
        reportShareFileName(2026, '...'),
        '2026 Annual Report - Property.pdf',
      );
    });
  });

  group('S06-7 AC3: a property name made safe', () {
    test('S06-7 AC3: each of / \\ : * ? " < > | becomes "-"', () {
      expect(safeFileNamePart(r'a/b\c:d*e?f"g<h>i|j'), 'a-b-c-d-e-f-g-h-i-j');
      expect(
        csvExportFileName(2026, 'Smith/Jones: "North" <Tract>?'),
        '2026 entries - Smith-Jones- -North- -Tract--.csv',
      );
    });

    test('S06-7 AC3: control characters (C0, DEL and C1) become "-"', () {
      expect(safeFileNamePart('a\u0000b\tc\nd\re\u001Ff'), 'a-b-c-d-e-f');
      expect(safeFileNamePart('a\u007Fb\u0085c\u009Fd'), 'a-b-c-d');
    });

    test('S06-7 AC3: dots and spaces at either end are trimmed; inside they '
        'stay', () {
      expect(safeFileNamePart('  .Home Ranch. . '), 'Home Ranch');
      expect(safeFileNamePart('J. R. Ranch'), 'J. R. Ranch');
      expect(safeFileNamePart('..hidden'), 'hidden');
    });

    test('S06-7 AC3: an empty result is "Property"', () {
      expect(safeFileNamePart(''), 'Property');
      expect(safeFileNamePart(' . . '), 'Property');
      expect(csvExportFileName(2026, '   '), '2026 entries - Property.csv');
    });

    test('S06-7 AC3: accents and other letters are kept as they are', () {
      expect(
        safeFileNamePart('Rancho Peñasco – Niño'),
        'Rancho Peñasco – Niño',
      );
    });

    test('S06-7 AC3: a name long enough to pass 255 bytes in UTF-8 is cut to '
        'fit, whole name included, by whole characters', () {
      final long = 'Ñ' * 300; // 600 bytes
      final name = csvExportFileName(2026, long);
      expect(_bytes(name), lessThanOrEqualTo(maxFileNameBytes));
      expect(name, startsWith('2026 entries - Ñ'));
      expect(name, endsWith('Ñ.csv'));
      // As long as fits: one more Ñ (2 bytes) wouldn't.
      expect(_bytes(name), greaterThan(maxFileNameBytes - 2));

      // A family emoji is one character of 25 bytes: never split.
      const family = '👨‍👩‍👧‍👦';
      expect(family.characters, hasLength(1));
      final emoji = csvExportFileName(2026, family * 20);
      expect(_bytes(emoji), lessThanOrEqualTo(maxFileNameBytes));
      final part = emoji.substring(
        '2026 entries - '.length,
        emoji.length - '.csv'.length,
      );
      expect(part.characters.every((c) => c == family), isTrue);
      expect(part.characters, hasLength((255 - 15 - 4) ~/ _bytes(family)));
    });

    test('S06-7 AC3: a cut that ends on a space or a dot is trimmed again', () {
      // 236 bytes are left for the name between "2026 entries - " and
      // ".csv": the cut lands on the space after 235 letters.
      final name = csvExportFileName(2026, '${'a' * 235} bcd');
      expect(name, '2026 entries - ${'a' * 235}.csv');
    });

    test('S06-7 AC3: a name that fits is unchanged', () {
      final fits = 'a' * 236;
      expect(csvExportFileName(2026, fits), '2026 entries - $fits.csv');
      expect(_bytes(csvExportFileName(2026, fits)), maxFileNameBytes);
    });
  });

  group('S06-7 AC4: which names are CSV exports', () {
    test('S06-7 AC4: "<year> entries - <name>.csv" of any year and property '
        'is an export; a backup zip, a PDF copy and other files are not', () {
      for (final name in [
        '2026 entries - Home Ranch.csv',
        '2025 entries - Other Place.csv',
        csvExportFileName(2026, 'Ñandú'),
        // S07-15 (2026-12-17): the census counts and harvest records too.
        '2026 census counts - Home Ranch.csv',
        '2025 harvest records - Other Place.csv',
        // S17-8 (2026-12-29): and the nest box checks.
        nestBoxChecksFileName(2026, 'Home Ranch'),
        '2025 nest box checks - Other Place.csv',
      ]) {
        expect(isCsvExportFileName(name), isTrue, reason: name);
      }
      for (final name in [
        'wildlife-plan-tracker-backup-2026-03-14.zip',
        '2026 Annual Report - Home Ranch.pdf',
        'entries - Home Ranch.csv',
        '2026 entries - Home Ranch.csv.tmp',
        '2026 entries.csv',
        'notes.csv',
      ]) {
        expect(isCsvExportFileName(name), isFalse, reason: name);
      }
    });
  });

  group('S06-13 AC5: which names are report copies', () {
    test('S06-13 AC5: "<year> Annual Report - <name>.pdf" of any year and '
        'property is a copy "Share" made; a CSV export, a backup zip and '
        'other files are not', () {
      for (final name in [
        '2026 Annual Report - Home Ranch.pdf',
        '2025 Annual Report - Other Place.pdf',
        reportShareFileName(2026, 'Ñandú: "Ranch"'),
      ]) {
        expect(isReportShareFileName(name), isTrue, reason: name);
      }
      for (final name in [
        'wildlife-plan-tracker-backup-2026-03-14.zip',
        '2026 entries - Home Ranch.csv',
        'Annual Report - Home Ranch.pdf',
        '2026 Annual Report - Home Ranch.pdf.tmp',
        '2026 Annual Report.pdf',
        '8f0c1e3a-0000-4000-8000-000000000000.pdf',
      ]) {
        expect(isReportShareFileName(name), isFalse, reason: name);
      }
    });
  });

  group("S07-15 AC6: the census and harvest files' names", () {
    test('S07-15 AC6: "2026 census counts - Home Ranch.csv" and "2026 '
        'harvest records - Home Ranch.csv", the name made safe as the '
        "entries' is", () {
      expect(
        censusCountsFileName(2026, 'Home Ranch'),
        '2026 census counts - Home Ranch.csv',
      );
      expect(
        harvestRecordsFileName(2026, 'Home Ranch'),
        '2026 harvest records - Home Ranch.csv',
      );
      expect(
        censusCountsFileName(2026, 'Smith/Jones: "North"'),
        '2026 census counts - Smith-Jones- -North-.csv',
      );
      expect(
        harvestRecordsFileName(2026, '   '),
        '2026 harvest records - Property.csv',
      );
      final long = 'a' * 400;
      for (final name in [
        censusCountsFileName(2026, long),
        harvestRecordsFileName(2026, long),
      ]) {
        expect(_bytes(name), lessThanOrEqualTo(maxFileNameBytes));
        expect(isCsvExportFileName(name), isTrue);
      }
      for (final name in [
        '2026 census counts.csv',
        'census counts - Home Ranch.csv',
        '2026 harvest records - Home Ranch.csv.tmp',
      ]) {
        expect(isCsvExportFileName(name), isFalse, reason: name);
      }
    });
  });
}
