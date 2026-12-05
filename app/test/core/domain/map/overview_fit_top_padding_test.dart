// S04-46 AC1 and AC2 (unit): the overview's fit keeps its markers below
// the status cards. The top padding's rule, and `FitToBounds`' own top
// padding.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';

void main() {
  group('S04-46 AC1: overviewFitTopPadding', () {
    test('S04-46 AC1: the examples: 0 and 504 give 72; 112 and 504 give '
        '184; 220 and 504 give 292; 220 and 224 give 96; 80 and 150 give '
        '72', () {
      for (final (cardsBottom, mapHeight, expected) in [
        (0.0, 504.0, 72.0),
        (112.0, 504.0, 184.0),
        (220.0, 504.0, 292.0),
        (220.0, 224.0, 96.0),
        (80.0, 150.0, 72.0),
      ]) {
        expect(
          overviewFitTopPadding(cardsBottom: cardsBottom, mapHeight: mapHeight),
          expected,
          reason: '$cardsBottom, $mapHeight',
        );
      }
    });

    test('S04-46 AC1: it is the cards\' bottom edge plus overviewFitPadding '
        'while the map has room, never less than overviewFitPadding, and '
        'never leaves less than overviewMarkerHeight above the bottom '
        'padding when the map allows it', () {
      expect(overviewFitPadding, 72);
      expect(overviewMarkerHeight, 56);
      for (var mapHeight = 0.0; mapHeight <= 900; mapHeight += 7.5) {
        for (var cardsBottom = 0.0; cardsBottom <= 600; cardsBottom += 4.25) {
          final top = overviewFitTopPadding(
            cardsBottom: cardsBottom,
            mapHeight: mapHeight,
          );
          final reason = '$cardsBottom, $mapHeight';
          expect(top, greaterThanOrEqualTo(overviewFitPadding), reason: reason);
          expect(
            top,
            lessThanOrEqualTo(cardsBottom + overviewFitPadding),
            reason: reason,
          );
          final cap = mapHeight - overviewFitPadding - overviewMarkerHeight;
          if (cardsBottom + overviewFitPadding <= cap) {
            expect(top, cardsBottom + overviewFitPadding, reason: reason);
          } else {
            // Capped: 56 dp left for the fit, or 72 when even that can't be.
            expect(
              top,
              cap > overviewFitPadding ? cap : overviewFitPadding,
              reason: reason,
            );
          }
        }
      }
    });

    test('S04-46 AC1: with no status card (0) it is overviewFitPadding at '
        'any map height', () {
      for (final height in [0.0, 100.0, 200.0, 504.0, 2000.0]) {
        expect(
          overviewFitTopPadding(cardsBottom: 0, mapHeight: height),
          overviewFitPadding,
        );
      }
    });
  });

  group('S04-46 AC2: FitToBounds takes a top padding', () {
    final bounds = GeoBounds(
      southWest: GeoPoint(30.0, -100.0),
      northEast: GeoPoint(34.0, -99.0),
    );

    test('S04-46 AC2: without one, the top padding is the padding, so a fit '
        'is as it was: the property map\'s fits included', () {
      expect(FitToBounds(bounds).topPadding, fitPadding);
      expect(FitToBounds(bounds, padding: 72).topPadding, 72);
      expect(
        FitToBounds(bounds, padding: 72),
        FitToBounds(bounds, padding: 72, topPadding: 72),
      );
      expect(
        FitToBounds(bounds, padding: 72).hashCode,
        FitToBounds(bounds, padding: 72, topPadding: 72).hashCode,
      );
      expect(
        startMove(MapStartFit(bounds)),
        FitToBounds(bounds, padding: fitPadding, topPadding: fitPadding),
      );
      // The overview's camera with no status card is today's.
      final start = overviewStart([
        GeoPoint(30.0, -100.0),
        GeoPoint(34.0, -99.0),
      ]);
      expect(
        overviewCameraMove(start),
        FitToBounds(bounds, padding: overviewFitPadding, maxZoom: propertyZoom),
      );
      expect((overviewCameraMove(start) as FitToBounds).topPadding, 72);
    });

    test('S04-46 AC2: the top padding is part of == and hashCode', () {
      final plain = FitToBounds(bounds, padding: 72);
      final top = FitToBounds(bounds, padding: 72, topPadding: 200);
      expect(top.topPadding, 200);
      expect(top.padding, 72);
      expect(top, isNot(plain));
      expect(plain, isNot(top));
      expect(top, FitToBounds(bounds, padding: 72, topPadding: 200));
      expect(
        top.hashCode,
        FitToBounds(bounds, padding: 72, topPadding: 200).hashCode,
      );
      expect(top.hashCode, isNot(plain.hashCode));
      expect(top.toString(), contains('topPadding: 200'));
      expect(plain.toString(), isNot(contains('topPadding')));
    });

    test('S04-46 AC3: overviewCameraMove gives a fit the top padding and '
        'leaves a center as it is', () {
      final fit = overviewStart([
        GeoPoint(30.0, -100.0),
        GeoPoint(34.0, -99.0),
      ]);
      expect(
        overviewCameraMove(fit, topPadding: 184),
        FitToBounds(
          bounds,
          padding: overviewFitPadding,
          topPadding: 184,
          maxZoom: propertyZoom,
        ),
      );
      final center = overviewStart([
        GeoPoint(30.0, -100.0),
        GeoPoint(30.0, -100.0),
      ]);
      expect(center, isA<OverviewCenter>());
      expect(
        overviewCameraMove(center, topPadding: 184),
        CenterOn(GeoPoint(30.0, -100.0), propertyZoom),
      );
    });
  });
}
