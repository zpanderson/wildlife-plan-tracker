// QA round 8, S04-37 AC2 and AC3 (v0.4.0 observation 14): the edges of a
// stored accuracy on the Entry screen and in the photo viewer: infinity
// (SQLite holds it; a hand-edited backup can carry it), the next double
// above 100,000, and the smallest subnormal. Rows keep their values.
import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import '../../support/photo_widget_helpers.dart';
import 'entry_photos_test.dart'
    show openEntryScreen, openThumbnail, ranch, textOf;

/// The next double above 100,000.
final double aboveLimit = () {
  final bits = ByteData(8)..setFloat64(0, 100000);
  bits.setInt64(0, bits.getInt64(0) + 1);
  return bits.getFloat64(0);
}();

final _around = AreaGeometry.ring([
  GeoPoint(30.75, -98.68),
  GeoPoint(30.75, -98.67),
  GeoPoint(30.76, -98.67),
  GeoPoint(30.76, -98.68),
]);

Finder get _siteLine => find.byKey(const ValueKey('entry-logged-site'));
Finder get _onSiteChip => find.byKey(const ValueKey('logged-on-site'));
Finder get _viewerLocation => find.byKey(const ValueKey('viewer-location'));

Future<void> _storeLogged(PhotoTestApp photos, String id, double accuracy) =>
    photos.db.customUpdate(
      'UPDATE log_entries SET logged_latitude = ?, logged_longitude = ?, '
      'logged_accuracy_m = ? WHERE id = ?',
      variables: [
        Variable<double>(30.75102),
        Variable<double>(-98.67541),
        Variable<double>(accuracy),
        Variable<String>(id),
      ],
      updates: {photos.db.logEntries},
    );

Future<void> _storePhoto(PhotoTestApp photos, String id, double accuracy) =>
    photos.db.customUpdate(
      'UPDATE photos SET latitude = ?, longitude = ?, location_source = ?, '
      'location_accuracy_m = ? WHERE id = ?',
      variables: [
        Variable<double>(30.75102),
        Variable<double>(-98.67541),
        Variable<String>('device'),
        Variable<double>(accuracy),
        Variable<String>(id),
      ],
      updates: {photos.db.photos},
    );

void main() {
  group("QA S04-37 AC2 (round 8): the Entry screen's line at the edges", () {
    for (final (name, accuracy) in [
      ('infinity', double.infinity),
      ('the next double above 100,000', aboveLimit),
    ]) {
      testWidgets('QA S04-37 AC2: a stored $name opens the Entry screen with '
          'no error and no "accurate to about"; too rough, from the stored '
          'value; the row keeps it', (tester) async {
        final (photos, property, _) = await ranch();
        await photos.app.properties.setBoundary(property.id, _around);
        final entry = await photos.entry(property.id);
        await _storeLogged(photos, entry.id, accuracy);
        await photos.pump(tester);

        await openEntryScreen(tester, entry.id);
        expect(tester.takeException(), isNull);
        expect(
          textOf(tester, _siteLine),
          "Logged at 30.75102, -98.67541. That's too rough to show it was "
          'on site.',
        );
        expect(_onSiteChip, findsNothing);
        expect(find.textContaining(' ft'), findsNothing);
        expect(find.textContaining('Infinity'), findsNothing);
        final row = await (photos.db.select(
          photos.db.logEntries,
        )..where((e) => e.id.equals(entry.id))).getSingle();
        expect(row.loggedAccuracyM, accuracy);
      });
    }

    testWidgets('QA S04-37 AC2: a stored smallest subnormal (5e-324) is on '
        'site, "accurate to about 0 ft", with the chip', (tester) async {
      final (photos, property, _) = await ranch();
      await photos.app.properties.setBoundary(property.id, _around);
      final entry = await photos.entry(property.id);
      await _storeLogged(photos, entry.id, double.minPositive);
      await photos.pump(tester);

      await openEntryScreen(tester, entry.id);
      expect(tester.takeException(), isNull);
      expect(
        textOf(tester, _siteLine),
        'Logged at 30.75102, -98.67541, accurate to about 0 ft',
      );
      expect(_onSiteChip, findsOneWidget);
    });
  });

  group("QA S04-37 AC3 (round 8): the viewer's location line at the "
      'edges', () {
    for (final (name, accuracy) in [
      ('infinity', double.infinity),
      ('the next double above 100,000', aboveLimit),
    ]) {
      testWidgets('QA S04-37 AC3: a photo with a stored $name reads "From the '
          'phone\'s GPS", with no error; the row keeps it', (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await _storePhoto(photos, rows.single.id, accuracy);
        await photos.pump(tester);

        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows.single.id);
        expect(tester.takeException(), isNull);
        expect(
          textOf(tester, _viewerLocation),
          "30.75102, -98.67541 · From the phone's GPS",
        );
        expect(
          (await photos.rowsOfEntry(entry.id)).single.locationAccuracyM,
          accuracy,
        );
      });
    }

    testWidgets('QA S04-37 AC3: a photo with a stored 5e-324 reads "accurate '
        'to about 0 ft"', (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
      ]);
      await _storePhoto(photos, rows.single.id, double.minPositive);
      await photos.pump(tester);

      await openEntryScreen(tester, entry.id);
      await openThumbnail(tester, rows.single.id);
      expect(
        textOf(tester, _viewerLocation),
        "30.75102, -98.67541 · From the phone's GPS, accurate to about 0 ft",
      );
    });
  });
}
