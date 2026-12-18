// S07-8: a spotlight count's words (count_texts.dart): its times, route,
// weather and the route picker's rows ("Texts and labels").
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';

void main() {
  group('S07-8 AC4, AC7: a count\'s times', () {
    test('S07-8 AC4: an end after midnight reads "10:40 PM to 12:50 AM (2 h '
        '10 min)" (O78)', () {
      expect(
        countTimeLine(22 * 60 + 40, 50),
        '10:40 PM to 12:50 AM (2 h 10 min)',
      );
      expect(endsAfterMidnight(22 * 60 + 40, 50), isTrue);
    });

    test('S07-8 AC7: the same night, "9:42 PM to 11:52 PM (2 h 10 min)"; '
        'only a start, "Started 9:42 PM"; only an end, "Ended 11:52 PM"; '
        'neither, none', () {
      expect(
        countTimeLine(21 * 60 + 42, 23 * 60 + 52),
        '9:42 PM to 11:52 PM (2 h 10 min)',
      );
      expect(countTimeLine(21 * 60 + 42, null), 'Started 9:42 PM');
      expect(countTimeLine(null, 23 * 60 + 52), 'Ended 11:52 PM');
      expect(countTimeLine(null, null), isNull);
    });

    test('S07-8 AC4: "Ends after midnight" only for an end earlier than the '
        'start: not for the same minute, a later end, or a time missing', () {
      expect(endsAfterMidnight(21 * 60, 21 * 60), isFalse);
      expect(endsAfterMidnight(21 * 60, 21 * 60 + 1), isFalse);
      expect(endsAfterMidnight(21 * 60, 21 * 60 - 1), isTrue);
      expect(endsAfterMidnight(null, 50), isFalse);
      expect(endsAfterMidnight(50, null), isFalse);
      expect(countTimeLine(21 * 60, 21 * 60), '9:00 PM to 9:00 PM (0 min)');
    });

    test('S07-8: lengths of time read "2 h 10 min", "45 min", "7 h" and "0 '
        'min"', () {
      expect(durationText(130), '2 h 10 min');
      expect(durationText(45), '45 min');
      expect(durationText(420), '7 h');
      expect(durationText(0), '0 min');
      expect(durationText(580), '9 h 40 min');
    });
  });

  group('S07-8 AC3, AC7: a count\'s route', () {
    test('S07-8 AC3: the picker\'s row is "North Loop · 7.70 miles · 420.00 '
        'visible acres", or "· No visible acres"', () {
      expect(
        routeChoiceText(
          'North Loop',
          const RunAcres(miles: 7.7, visibleAcres: 420),
        ),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(
        routeChoiceText('North Loop', const RunAcres(miles: 7.7)),
        'North Loop · 7.70 miles · No visible acres',
      );
      // A route with no miles that day: its name and its acres.
      expect(
        routeChoiceText('North Loop', const RunAcres()),
        'North Loop · No visible acres',
      );
    });

    test('S07-8 AC7: the Entry screen\'s "North Loop · 7.70 miles", or the '
        'name alone with no miles', () {
      expect(countRouteLine('North Loop', 7.7), 'North Loop · 7.70 miles');
      expect(countRouteLine('North Loop', null), 'North Loop');
    });
  });

  group('S07-8 AC5, AC7: a count\'s weather', () {
    test('S07-8 AC7: "72 °F · Wind 8 mph S · Cloud cover 20%"', () {
      expect(
        countWeatherLine(
          temperatureF: 72,
          windMph: 8,
          windDirection: 'S',
          cloudCoverPct: 20,
        ),
        '72 °F · Wind 8 mph S · Cloud cover 20%',
      );
    });

    test('S07-8 AC7: each part not recorded is left out with its " · "; none '
        'recorded, no line', () {
      expect(countWeatherLine(temperatureF: -5), '-5 °F');
      expect(countWeatherLine(windMph: 8), 'Wind 8 mph');
      expect(countWeatherLine(windDirection: 'calm'), 'Wind calm');
      expect(
        countWeatherLine(temperatureF: 0, cloudCoverPct: 0),
        '0 °F · Cloud cover 0%',
      );
      expect(countWeatherLine(), isNull);
      // A word this build doesn't know, as stored (D16).
      expect(
        countWeatherLine(windMph: 6, windDirection: 'NNW'),
        'Wind 6 mph NNW',
      );
    });

    test('S07-8 AC5: "Wind direction" offers its ten words, in order', () {
      expect(
        [for (final word in windDirectionWords) windDirectionLabel(word)],
        ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW', 'Calm', 'Variable'],
      );
      expect(windDirectionLabel('NNW'), 'NNW');
    });
  });
}
