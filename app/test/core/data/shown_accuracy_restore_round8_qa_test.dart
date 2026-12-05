// QA round 8, S04-37 AC2, AC3 and AC5 (v0.4.0 observation 14): stored
// values never change (D6).
//
// 1. A real backup and restore (S03-26's service, a database in a file):
//    entries' and photos' accuracies of 1e308, 3.4e38, infinity, -0.0 and
//    the smallest subnormal come back exactly as they were, and the lines
//    the app builds from the restored rows (the Entry screen's and the
//    viewer's) show none over the limit. Reading them changes no row.
// 2. What SQLite can hold in the two columns: infinity yes, -infinity no
//    (the column's check), NaN only as NULL (SQLite binds NaN as NULL), so
//    an entry's NaN is refused with its position (both or neither) and a
//    photo's is stored as no accuracy.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_location.dart';

import 'backup_support.dart';
import 'photo_test_helpers.dart';

/// Android's largest possible accuracy: a 32-bit float.
const floatMax = 3.4028234663852886e38;

/// A boundary around 30.75102, -98.67541.
final around = AreaGeometry.ring([
  GeoPoint(30.75, -98.68),
  GeoPoint(30.75, -98.67),
  GeoPoint(30.76, -98.67),
  GeoPoint(30.76, -98.68),
]);

Future<void> storeLogged(AppDatabase db, String entryId, double accuracy) =>
    db.customUpdate(
      'UPDATE log_entries SET logged_latitude = ?, logged_longitude = ?, '
      'logged_accuracy_m = ? WHERE id = ?',
      variables: [
        Variable<double>(30.75102),
        Variable<double>(-98.67541),
        Variable<double>(accuracy),
        Variable<String>(entryId),
      ],
      updates: {db.logEntries},
    );

Future<void> storePhoto(AppDatabase db, String photoId, double accuracy) =>
    db.customUpdate(
      'UPDATE photos SET latitude = ?, longitude = ?, location_source = ?, '
      'location_accuracy_m = ? WHERE id = ?',
      variables: [
        Variable<double>(30.75102),
        Variable<double>(-98.67541),
        Variable<String>('device'),
        Variable<double>(accuracy),
        Variable<String>(photoId),
      ],
      updates: {db.photos},
    );

/// The Entry screen's line for [entry] against [around], as
/// `watchLoggedSite` builds it.
String entryLine(LogEntry entry) {
  final point = loggedPointOf(entry)!;
  final status = loggedSiteStatus(point, entry.loggedAccuracyM, around);
  return loggedSiteLine(
    status,
    position: point,
    accuracyMeters: entry.loggedAccuracyM,
  );
}

/// The viewer's location line for [photo], as the photo section builds it.
String photoLine(Photo photo) =>
    photoLocation(photoItemOf(photo, null).position).label;

/// The same double, sign of zero and all ([identical] can't tell doubles
/// apart in the VM).
Matcher sameDouble(double expected) => predicate<double?>(
  (actual) =>
      actual != null &&
      (expected.isNaN
          ? actual.isNaN
          : actual == expected && actual.isNegative == expected.isNegative),
  '$expected',
);

void main() {
  group('QA S04-37 AC5 (round 8): a restored backup keeps every accuracy, '
      'and shows those over the limit as none', () {
    late Directory tmp;
    late BackupApp source;
    late BackupApp target;

    setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('qa_r8_accuracy_');
      source = BackupApp(Directory(p.join(tmp.path, 'source')));
      target = BackupApp(Directory(p.join(tmp.path, 'target')));
    });

    tearDown(() async {
      await source.close();
      await target.close();
      await tmp.delete(recursive: true);
    });

    test('QA S04-37 AC2 AC3 AC5: entries and photos with 1e308, 3.4e38, '
        'infinity, -0.0 and 5e-324 come back from a restore unchanged; over '
        'the limit they show no accuracy, and reading them changes no '
        'row', () async {
      final data = PhotoData(source.db);
      final property = await data.property();
      final values = <double>[1e308, floatMax, double.infinity, -0.0, 5e-324];
      final entryIds = <double, String>{};
      final photoIds = <double, String>{};
      for (final value in values) {
        final entryId = await data.entry(property);
        await storeLogged(source.db, entryId, value);
        entryIds[value] = entryId;
        final photo = (await data.photos.addAll([
          prepared(property),
        ], entryId: entryId)).single;
        await storePhoto(source.db, photo.id, value);
        photoIds[value] = photo.id;
      }

      final backup = await source.service().export(
        localDate: DateTime(2026, 3, 14),
      );
      final service = target.service();
      await service.restore(await service.prepareRestore(backup));
      final before = await target.rows();
      expect(before, await source.rows());

      final db = target.db;
      for (final value in values) {
        final entry = await (db.select(
          db.logEntries,
        )..where((e) => e.id.equals(entryIds[value]!))).getSingle();
        final photo = await (db.select(
          db.photos,
        )..where((e) => e.id.equals(photoIds[value]!))).getSingle();
        // SQLite keeps every finite double and infinity as it is, except
        // that a REAL equal to an integer is read back as that integer's
        // double: -0.0 comes back as 0.0 (the same number, == 0).
        final kept = value == 0 ? 0.0 : value;
        expect(entry.loggedAccuracyM, sameDouble(kept), reason: '$value');
        expect(photo.locationAccuracyM, sameDouble(kept), reason: '$value');

        final line = entryLine(entry);
        final viewer = photoLine(photo);
        if (value > 100000) {
          expect(
            line,
            "Logged at 30.75102, -98.67541. That's too rough to show it was "
            'on site.',
            reason: '$value',
          );
          expect(
            viewer,
            "30.75102, -98.67541 · From the phone's GPS",
            reason: '$value',
          );
        } else {
          expect(
            line,
            'Logged at 30.75102, -98.67541, accurate to about 0 ft',
            reason: '$value',
          );
          expect(
            viewer,
            "30.75102, -98.67541 · From the phone's GPS, accurate to about "
            '0 ft',
            reason: '$value',
          );
        }
      }
      // Nothing stored changed by being shown.
      expect(await target.rows(), before);
    });
  });

  group('QA S04-37 (round 8): what SQLite can hold in the two accuracy '
      'columns', () {
    late PhotoData data;
    late String property;

    setUp(() async {
      data = PhotoData();
      property = await data.property();
    });

    tearDown(() => data.close());

    Future<double?> loggedOf(String id) async => (await (data.db.select(
      data.db.logEntries,
    )..where((e) => e.id.equals(id))).getSingle()).loggedAccuracyM;

    Future<double?> photoAccuracyOf(String id) async => (await (data.db.select(
      data.db.photos,
    )..where((e) => e.id.equals(id))).getSingle()).locationAccuracyM;

    test('QA S04-37: infinity is stored and read back as infinity, both '
        'bound and as the SQL literal 9e999', () async {
      final entry = await data.entry(property);
      await storeLogged(data.db, entry, double.infinity);
      expect(await loggedOf(entry), double.infinity);

      final other = await data.entry(property);
      await data.db.customStatement(
        'UPDATE log_entries SET logged_latitude = 30.75102, '
        "logged_longitude = -98.67541, logged_accuracy_m = 9e999 WHERE id = '$other'",
      );
      expect(await loggedOf(other), double.infinity);

      final photo = (await data.photos.addAll([
        prepared(property),
      ], entryId: entry)).single;
      await storePhoto(data.db, photo.id, double.infinity);
      expect(await photoAccuracyOf(photo.id), double.infinity);
    });

    test('QA S04-37: -infinity and -1e-300 are refused by the columns\' '
        'checks (0 or more)', () async {
      final entry = await data.entry(property);
      final photo = (await data.photos.addAll([
        prepared(property),
      ], entryId: entry)).single;
      for (final value in [double.negativeInfinity, -1e-300]) {
        await expectLater(
          storeLogged(data.db, entry, value),
          throwsA(isA<SqliteException>()),
          reason: '$value',
        );
        await expectLater(
          storePhoto(data.db, photo.id, value),
          throwsA(isA<SqliteException>()),
          reason: '$value',
        );
      }
      expect(await loggedOf(entry), isNull);
      expect(await photoAccuracyOf(photo.id), isNull);
    });

    test('QA S04-37: NaN is bound as NULL: an entry\'s position with it is '
        'refused (its position and accuracy are both or neither), and a '
        'photo\'s is stored as no accuracy', () async {
      final entry = await data.entry(property);
      await expectLater(
        storeLogged(data.db, entry, double.nan),
        throwsA(isA<SqliteException>()),
      );
      expect(await loggedOf(entry), isNull);

      final photo = (await data.photos.addAll([
        prepared(property),
      ], entryId: entry)).single;
      await storePhoto(data.db, photo.id, double.nan);
      expect(await photoAccuracyOf(photo.id), isNull);
      final row = await (data.db.select(
        data.db.photos,
      )..where((e) => e.id.equals(photo.id))).getSingle();
      expect(row.locationSource, 'device');
      expect(photoLine(row), "30.75102, -98.67541 · From the phone's GPS");
    });
  });
}
