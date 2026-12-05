// S04-37 AC2 and AC3 (v0.4.0 observation 14): an entry's or a photo's
// stored accuracy too large to show, as a restored backup or another phone
// can leave it (the columns' checks are only "0 or more"), opens the Entry
// screen and the photo viewer without an error and shows as none. The
// stored values never change.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';

import '../../support/photo_widget_helpers.dart';
import 'entry_photos_test.dart'
    show openEntryScreen, openThumbnail, ranch, textOf;

/// A boundary around 30.75102, -98.67541.
final _around = AreaGeometry.ring([
  GeoPoint(30.75, -98.68),
  GeoPoint(30.75, -98.67),
  GeoPoint(30.76, -98.67),
  GeoPoint(30.76, -98.68),
]);

Finder get _siteLine => find.byKey(const ValueKey('entry-logged-site'));
Finder get _onSiteChip => find.byKey(const ValueKey('logged-on-site'));

/// Writes [entryId]'s logged position with [accuracy] straight into its
/// row, as a restored backup's database would hold it.
Future<void> _storeLogged(
  PhotoTestApp photos,
  String entryId,
  double accuracy,
) => photos.db.customUpdate(
  'UPDATE log_entries SET logged_latitude = ?, logged_longitude = ?, '
  'logged_accuracy_m = ? WHERE id = ?',
  variables: [
    Variable<double>(30.75102),
    Variable<double>(-98.67541),
    Variable<double>(accuracy),
    Variable<String>(entryId),
  ],
  updates: {photos.db.logEntries},
);

/// Writes a phone's position with [accuracy] straight into photo
/// [photoId]'s row, as a restored backup's database would hold it.
Future<void> _storePhotoPosition(
  PhotoTestApp photos,
  String photoId,
  double accuracy,
) => photos.db.customUpdate(
  'UPDATE photos SET latitude = ?, longitude = ?, location_source = ?, '
  'location_accuracy_m = ? WHERE id = ?',
  variables: [
    Variable<double>(30.75102),
    Variable<double>(-98.67541),
    Variable<String>(PhotoValueSource.device.name),
    Variable<double>(accuracy),
    Variable<String>(photoId),
  ],
  updates: {photos.db.photos},
);

void main() {
  group("S04-37 AC2: the Entry screen's line", () {
    for (final accuracy in [1e308, 1e300, 3.4e38]) {
      testWidgets('S04-37 AC2: an entry logged inside the boundary with a '
          'stored accuracy of $accuracy m opens without an error, and its '
          'line has no "accurate to about"', (tester) async {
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
        // The status is worked out from the stored value: too rough.
        expect(_onSiteChip, findsNothing);
        expect(find.textContaining('accurate to about'), findsNothing);
        // Nothing stored changes.
        final row = await (photos.db.select(
          photos.db.logEntries,
        )..where((e) => e.id.equals(entry.id))).getSingle();
        expect(row.loggedAccuracyM, accuracy);
      });
    }

    testWidgets('S04-37 AC2: an accuracy up to the limit shows as today', (
      tester,
    ) async {
      final (photos, property, _) = await ranch();
      await photos.app.properties.setBoundary(property.id, _around);
      final entry = await photos.entry(property.id);
      await _storeLogged(photos, entry.id, 100000);
      await photos.pump(tester);

      await openEntryScreen(tester, entry.id);
      expect(
        textOf(tester, _siteLine),
        'Logged at 30.75102, -98.67541, accurate to about 328,084 ft. '
        "That's too rough to show it was on site.",
      );
    });
  });

  group("S04-37 AC3: the photo viewer's location line", () {
    for (final accuracy in [1e308, 1e300, 3.4e38]) {
      testWidgets('S04-37 AC3: a photo with a stored accuracy of $accuracy m '
          'reads "From the phone\'s GPS", with no error', (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await _storePhotoPosition(photos, rows.single.id, accuracy);
        await photos.pump(tester);

        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows.single.id);
        expect(tester.takeException(), isNull);
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-location'))),
          "30.75102, -98.67541 · From the phone's GPS",
        );
        // Nothing stored changes.
        final row = (await photos.rowsOfEntry(entry.id)).single;
        expect(row.locationAccuracyM, accuracy);
      });
    }

    testWidgets('S04-37 AC3: an accuracy up to the limit shows as today', (
      tester,
    ) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
      ]);
      await _storePhotoPosition(photos, rows.single.id, 100000);
      await photos.pump(tester);

      await openEntryScreen(tester, entry.id);
      await openThumbnail(tester, rows.single.id);
      expect(
        textOf(tester, find.byKey(const ValueKey('viewer-location'))),
        "30.75102, -98.67541 · From the phone's GPS, accurate to about "
        '328,084 ft',
      );
    });
  });
}
