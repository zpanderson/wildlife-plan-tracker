// QA for a spotlight count's words (core/domain/census/count_texts.dart;
// S07-8 AC3, AC4, AC7), round 5: times at midnight and noon, a count ending
// a minute before it started, the weather line's edges (0, below zero, the
// ranges' tops, a blank direction), and routes with no miles.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';

void main() {
  group("QA S07-8 AC4, AC7 (round 5): a count's times at their edges", () {
    test('QA S07-8 AC4 (round 5): midnight is "12:00 AM" and noon "12:00 PM"; '
        'a count from 11:59 PM to 12:00 AM ran 1 min and ended after '
        'midnight', () {
      expect(countTimeLine(0, 12 * 60), '12:00 AM to 12:00 PM (12 h)');
      expect(countTimeLine(23 * 60 + 59, 0), '11:59 PM to 12:00 AM (1 min)');
      expect(endsAfterMidnight(23 * 60 + 59, 0), isTrue);
      expect(endsAfterMidnight(0, 23 * 60 + 59), isFalse);
      expect(
        countTimeLine(0, 23 * 60 + 59),
        '12:00 AM to 11:59 PM (23 h 59 min)',
      );
    });

    test('QA S07-8 AC4 (round 5): an end one minute before the start is the '
        'next day, 23 h 59 min, never a negative length', () {
      expect(
        countTimeLine(22 * 60 + 40, 22 * 60 + 39),
        '10:40 PM to 10:39 PM (23 h 59 min)',
      );
      expect(endsAfterMidnight(22 * 60 + 40, 22 * 60 + 39), isTrue);
      expect(durationText(1439), '23 h 59 min');
      expect(durationText(60), '1 h');
      expect(durationText(61), '1 h 1 min');
      expect(durationText(59), '59 min');
    });

    test('QA S07-8 AC4, AC7 (round 5): "10:40 PM to 12:50 AM (2 h 10 min)" '
        'reads the same whatever the time zone: times are minutes after '
        'midnight (D2), never instants', () {
      // Run in UTC and in TZ=America/Chicago (QA round 5's runs).
      expect(
        countTimeLine(22 * 60 + 40, 50),
        '10:40 PM to 12:50 AM (2 h 10 min)',
      );
      expect(countTimeLine(null, 50), 'Ended 12:50 AM');
      expect(countTimeLine(0, null), 'Started 12:00 AM');
    });
  });

  group("QA S07-8 AC7 (round 5): a count's weather line at its edges", () {
    test('QA S07-8 AC7 (round 5): 0 is recorded (shown), below zero keeps its '
        'sign, and the ranges\' tops show as typed', () {
      expect(
        countWeatherLine(temperatureF: 0, windMph: 0, cloudCoverPct: 0),
        '0 °F · Wind 0 mph · Cloud cover 0%',
      );
      expect(countWeatherLine(temperatureF: -60), '-60 °F');
      expect(
        countWeatherLine(temperatureF: 140, windMph: 200, cloudCoverPct: 100),
        '140 °F · Wind 200 mph · Cloud cover 100%',
      );
    });

    test('QA S07-8 AC7 (round 5): a direction alone reads "Wind S"; a blank '
        'stored direction is left out; a word this build doesn\'t know shows '
        'as stored (D16)', () {
      expect(countWeatherLine(windDirection: 'S'), 'Wind S');
      expect(countWeatherLine(windDirection: '  '), isNull);
      expect(countWeatherLine(windMph: 6, windDirection: ''), 'Wind 6 mph');
      expect(
        countWeatherLine(windMph: 6, windDirection: 'NNW'),
        'Wind 6 mph NNW',
      );
      expect(windDirectionLabel('NNW'), 'NNW');
      expect(windDirectionLabel('calm'), 'Calm');
      expect(windDirectionLabel('variable'), 'Variable');
    });
  });

  group("QA S07-8 AC3, AC7 (round 5): a count's route at its edges", () {
    test('QA S07-8 AC3 (round 5): no miles and no acres read "North Loop · '
        'No visible acres"; 0 visible acres are acres; miles that aren\'t '
        'finite or are below zero are left out', () {
      expect(
        routeChoiceText('North Loop', const RunAcres()),
        'North Loop · No visible acres',
      );
      expect(
        routeChoiceText(
          'North Loop',
          const RunAcres(miles: 7.7, visibleAcres: 0),
        ),
        'North Loop · 7.70 miles · 0.00 visible acres',
      );
      expect(
        routeChoiceText(
          'North Loop',
          const RunAcres(miles: double.nan, visibleAcres: 420),
        ),
        'North Loop · 420.00 visible acres',
      );
      expect(countRouteLine('North Loop', -1), 'North Loop');
      expect(countRouteLine('North Loop', double.infinity), 'North Loop');
      expect(countRouteLine('North Loop', 7.705), 'North Loop · 7.71 miles');
    });
  });
}
