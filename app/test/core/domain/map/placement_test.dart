// S05-1 AC8 (D16): a placement or boundary row read tolerantly, and
// MapFeatureInfo's default placement.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';

({Geometry? geometry, String? reason}) _read(String text) {
  final reading = readGeometry(text);
  return (geometry: reading.geometry, reason: reading.reason);
}

final _point = PointGeometry(GeoPoint(30.751024, -98.675413));

void main() {
  group('S05-1 AC8: Placement.read', () {
    test('S05-1 AC8: a date and a shape read as a date-only UTC day and a '
        'geometry, with the text kept as stored', () {
      final text = toGeoJson(_point);
      final place = Placement.read(
        id: 'p1',
        effectiveFromText: '2024-06-01',
        shapeText: text,
        readShape: _read,
      );
      expect(place.effectiveFrom, DateTime.utc(2024, 6, 1));
      expect(place.unreadableDate, isNull);
      expect(place.shapeText, text);
      expect(place.geometry, _point);
      expect(place.unreadableReason, isNull);
      expect(place.hasShape, isTrue);
      expect(place.isNotThere, isFalse);
      expect(place.isFromTheBeginning, isFalse);
      expect(place.saysNothing, isFalse);
    });

    test('S05-1 AC8: a shape this version can\'t read is handed out as '
        'stored, with no geometry and a reason, and still counts as a '
        'shape (D16)', () {
      const text = '{"type":"Hexagon","coordinates":[1,2]}';
      final place = Placement.read(
        id: 'p1',
        effectiveFromText: null,
        shapeText: text,
        readShape: _read,
      );
      expect(place.shapeText, text);
      expect(place.geometry, isNull);
      expect(place.unreadableReason, isNotNull);
      expect(place.hasShape, isTrue);
      expect(place.isNotThere, isFalse);
      expect(place.saysNothing, isFalse);
    });

    for (final text in ['2026-02-30', '2026-13-01', '0000-00-00', '26-1-1']) {
      test('S05-1 AC8: a date that isn\'t a date ($text) reads with no date '
          'and keeps its text; nothing throws', () {
        final place = Placement.read(
          id: 'p1',
          effectiveFromText: text,
          shapeText: null,
          readShape: _read,
        );
        expect(place.effectiveFrom, isNull);
        expect(place.unreadableDate, text);
        expect(place.isFromTheBeginning, isFalse);
        expect(place.isNotThere, isTrue);
        expect(place.saysNothing, isFalse, reason: 'it has a date, unread');
      });
    }

    test('S05-1 AC8: a row with no date and no shape says nothing; a "not '
        'there" row with a date says something', () {
      final empty = Placement.read(
        id: 'p1',
        effectiveFromText: null,
        shapeText: null,
        readShape: _read,
      );
      expect(empty.saysNothing, isTrue);
      final gone = Placement.read(
        id: 'p2',
        effectiveFromText: '2025-03-01',
        shapeText: null,
        readShape: _read,
      );
      expect(gone.isNotThere, isTrue);
      expect(gone.saysNothing, isFalse);
    });

    test('S05-1 AC8: readWorkDate reads YYYY-MM-DD days that exist, Feb 29 '
        'in a leap year, and nothing else', () {
      expect(readWorkDate('2024-02-29'), DateTime.utc(2024, 2, 29));
      expect(readWorkDate('2023-02-29'), isNull);
      expect(readWorkDate('2024-2-1'), isNull);
      expect(readWorkDate(' 2024-02-01'), isNull);
      expect(readWorkDate('2024-02-01T00:00'), isNull);
    });
  });

  group('S05-1 AC8: MapFeatureInfo.placements', () {
    test('S05-1 AC8: by default one placement from the beginning holding '
        'geometry, with the feature\'s first placement id, so code that '
        'builds one today doesn\'t change', () {
      final info = MapFeatureInfo(
        id: 'feature-1',
        type: MapFeatureType.feeder,
        name: 'Feeder 1',
        geometry: _point,
      );
      final place = info.placements.single;
      expect(place.id, firstPlacementId('feature-1'));
      expect(place.isFromTheBeginning, isTrue);
      expect(place.geometry, _point);
      expect(place.hasShape, isTrue);
    });

    test('S05-1 AC8: the default placement of a feature whose shape can\'t '
        'be read still has a shape, unread', () {
      const info = MapFeatureInfo(
        id: 'feature-1',
        type: MapFeatureType.otherPoint,
        name: 'Point 1',
        geometry: null,
        unreadableReason: 'Unknown type',
      );
      final place = info.placements.single;
      expect(place.geometry, isNull);
      expect(place.unreadableReason, 'Unknown type');
      expect(place.hasShape, isTrue);
    });

    test('S05-1 AC8: placements given are handed out as given', () {
      final places = [
        Placement(id: 'a', geometry: _point),
        Placement(id: 'b', effectiveFrom: DateTime.utc(2025, 6, 1)),
      ];
      final info = MapFeatureInfo(
        id: 'feature-1',
        type: MapFeatureType.feeder,
        name: 'Feeder 1',
        geometry: _point,
        placements: places,
      );
      expect(info.placements, places);
    });
  });
}
