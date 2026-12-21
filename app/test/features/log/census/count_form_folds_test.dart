// S08-5: the count form, start first, rules and weather folded
// (ux-review.md C2, C5, C7). Under the date: the route, "Start counting",
// then the observers, the table and times, "Weather" and "Counting rules",
// both closed until wanted (remembered per phone) and "Weather" open when
// the count has weather. Temperature, wind and cloud cover share a row
// when it is wide enough; the wind direction is a row of chips. A route
// with no visible acres says so in one line with its link. Run with the
// app's own default: the folds closed until opened.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/features/log/census/route_field.dart'
    show RouteField;

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/species_helpers.dart' show useNarrowLargeText;
import '../../../support/tally_helpers.dart' show startCountingButton;
import '../../../support/test_app.dart';

Future<CountRanch> _ranch() => CountRanch.make(moreDetailsOpen: false);

Future<void> _openSpotlight(WidgetTester tester, CountRanch ranch) =>
    pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));

Finder get _weatherToggle => find.byKey(const ValueKey('count-weather-toggle'));
Finder get _rulesToggle => find.byKey(const ValueKey('count-rules-toggle'));

/// Whether the fold whose fields are [fieldsKey] shows them.
bool _open(WidgetTester tester, String fieldsKey) => tester
    .widget<Visibility>(
      find.ancestor(
        of: find.byKey(ValueKey(fieldsKey), skipOffstage: false),
        matching: find.byType(Visibility, skipOffstage: false),
      ),
    )
    .visible;

double _top(WidgetTester tester, Finder finder) => tester.getTopLeft(finder).dy;

void main() {
  testWidgets('S08-5 C2: the route, then "Start counting", then the '
      'observers, the table and times, "Weather" and "Counting rules", '
      'both closed; nothing to read before "Start counting"', (tester) async {
    useTallScreen(tester);
    final ranch = await _ranch();
    // The last count's route, North Loop, measured: proposed, with acres.
    await ranch.logCount(
      date: DateTime.utc(2026, 8, 20),
      featureIds: {ranch.northLoop.id},
    );
    await ranch.pump(tester);
    await _openSpotlight(tester, ranch);
    final order = [
      find.byKey(const ValueKey('date-Date')),
      routeField,
      startCountingButton,
      field('Observers'),
      find.byKey(const ValueKey('counts-table')),
      startTimeField,
      _weatherToggle,
      _rulesToggle,
    ];
    for (var i = 1; i < order.length; i++) {
      expect(
        _top(tester, order[i]),
        greaterThan(_top(tester, order[i - 1])),
        reason: '${order[i]} after ${order[i - 1]}',
      );
    }
    expect(_open(tester, 'count-weather'), isFalse);
    expect(_open(tester, 'count-rules'), isFalse);
    expect(temperatureField, findsNothing);
    expect(
      find.textContaining('TPWD:'),
      findsNothing,
      reason: 'the rules are folded',
    );
    expect(find.text('Counting rules'), findsOneWidget);
    // No advice between the route and "Start counting" on a route with
    // visible acres.
    expect(routeAdvice, findsNothing);
  });

  testWidgets('S08-5 C2: "Counting rules" opens on a tap to TPWD\'s two '
      'rules, with their source, and the phone remembers it', (tester) async {
    useTallScreen(tester);
    final ranch = await _ranch();
    await ranch.pump(tester);
    await _openSpotlight(tester, ranch);
    await tapShown(tester, _rulesToggle);
    expect(_open(tester, 'count-rules'), isTrue);
    expect(
      find.text(
        'TPWD: count a group as Unidentified unless every deer in it can be '
        'identified.',
      ),
      findsOneWidget,
    );
    expect(
      find.text("TPWD: don't count deer more than 250 yards from the vehicle."),
      findsOneWidget,
    );
    expect(await ranch.app.settings.getValue('moreDetails.countRules'), 'true');
  });

  testWidgets('S08-5 C5: "Weather" opens on a tap; on a phone-width form '
      'temperature, wind and cloud cover share one row; the direction is '
      'chips; the weather is saved as typed', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ranch = await _ranch();
    await ranch.pump(tester);
    await _openSpotlight(tester, ranch);
    await tapShown(tester, _weatherToggle);
    expect(_open(tester, 'count-weather'), isTrue);
    expect(find.byKey(const ValueKey('count-weather-row')), findsOneWidget);
    final temperature = tester.getRect(temperatureField);
    expect(tester.getRect(windField).top, temperature.top);
    expect(tester.getRect(cloudField).top, temperature.top);
    expect(tester.getRect(windField).left, greaterThan(temperature.right));
    // The ten words as chips, none chosen.
    final chips = tester
        .widgetList<ChoiceChip>(
          find.descendant(
            of: windDirectionField,
            matching: find.byType(ChoiceChip),
          ),
        )
        .toList();
    expect(
      [for (final chip in chips) (chip.label as Text).data],
      ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW', 'Calm', 'Variable'],
    );
    expect(chips.where((chip) => chip.selected), isEmpty);
    await tapShown(
      tester,
      find.byKey(const ValueKey('count-wind-direction-S')),
    );
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(const ValueKey('count-wind-direction-S')),
          )
          .selected,
      isTrue,
    );
    await typeInto(tester, temperatureField, '-5');
    await typeInto(tester, windField, '25');
    // TPWD's wind advice shows under the row, full width.
    final advice = find.byKey(const ValueKey('count-wind-advice'));
    expect(advice, findsOneWidget);
    expect(_top(tester, advice), greaterThanOrEqualTo(temperature.bottom));
    await typeInto(tester, cloudField, '20');
    await tapShown(tester, saveButton);
    final survey =
        (await ranch.app.db.select(ranch.app.db.censusSurveys).get()).single;
    expect(survey.temperatureF, -5);
    expect(survey.windMph, 25);
    expect(survey.windDirection, 'S');
    expect(survey.cloudCoverPct, 20);
  });

  testWidgets('S08-5 C5: a tap on the chosen direction clears it', (
    tester,
  ) async {
    useTallScreen(tester);
    final ranch = await _ranch();
    final record = await ranch.logCount(
      date: DateTime.utc(2026, 8, 12),
      windDirection: 'NE',
    );
    await ranch.pump(tester);
    await pushTo(tester, AppRoutes.editEntry(record.entry.id));
    // The count has weather: "Weather" opens with it.
    expect(_open(tester, 'count-weather'), isTrue);
    await tapShown(
      tester,
      find.byKey(const ValueKey('count-wind-direction-NE')),
    );
    await tapShown(tester, saveButton);
    final survey = (await surveysOf(ranch.app, record.entry.id)).single;
    expect(survey.windDirection, isNull);
  });

  testWidgets('S08-5 C5: on a 320 dp phone at 200% text the three fields '
      'stack, at full width, and nothing overflows', (tester) async {
    final ranch = await _ranch();
    await ranch.app.settings.setValue('moreDetails.countWeather', 'true');
    await useNarrowLargeText(tester, Brightness.light);
    await ranch.pump(tester);
    await _openSpotlight(tester, ranch);
    await tester.ensureVisible(temperatureField);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('count-weather-stacked')), findsOneWidget);
    expect(
      _top(tester, windField),
      greaterThan(tester.getRect(temperatureField).bottom),
    );
    expect(tester.getSize(windField).width, greaterThanOrEqualTo(280));
  });

  testWidgets('S08-5 C5: a weather field with an error keeps "Weather" open', (
    tester,
  ) async {
    useTallScreen(tester);
    final ranch = await _ranch();
    await ranch.pump(tester);
    await _openSpotlight(tester, ranch);
    await tapShown(tester, _weatherToggle);
    await typeInto(tester, windField, '900');
    await tapShown(tester, _weatherToggle);
    expect(_open(tester, 'count-weather'), isTrue);
  });

  testWidgets('S08-5 C7: a route with no visible acres says so in one line '
      'under it, "No visible acres yet." and "Add them", which opens the '
      "route's visible acres", (tester) async {
    useTallScreen(tester);
    final ranch = await _ranch();
    await ranch.pump(tester);
    await _openSpotlight(tester, ranch);
    await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
    final line = find.byKey(const ValueKey('count-no-acres'));
    expect(line, findsOneWidget);
    expect(
      find.descendant(of: line, matching: find.text('No visible acres yet.')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: line, matching: addVisibleAcres),
      findsOneWidget,
    );
    expect(find.text('Add them'), findsOneWidget);
    // The sentence and the button lines lower are gone.
    expect(
      find.text("Acres per deer needs the route's visible acres."),
      findsNothing,
    );
    expect(find.text('Add visible acres'), findsNothing);
    // Right under the route field, on one line.
    final route = tester.getRect(routeField);
    final rect = tester.getRect(line);
    expect(rect.top - route.bottom, lessThan(16));
    expect(rect.height, lessThan(56));
    expect(
      find.descendant(
        of: find.byType(RouteField),
        matching: find.byKey(const ValueKey('count-no-acres')),
      ),
      findsOneWidget,
    );
    await tapShown(tester, addVisibleAcres);
    expect(appBarText('Visible acres'), findsOneWidget);
    expect(find.text('Creek Road'), findsWidgets);
  });

  testWidgets('QA Sprint 8 observation 4 (L4): "Start time" and "End time" '
      'have their labels floating above the box, like the other fields', (
    tester,
  ) async {
    useTallScreen(tester);
    final ranch = await _ranch();
    await ranch.pump(tester);
    await _openSpotlight(tester, ranch);
    for (final time in [startTimeField, endTimeField]) {
      final decorator = tester.widget<InputDecorator>(
        find.descendant(of: time, matching: find.byType(InputDecorator)),
      );
      expect(
        decorator.decoration.floatingLabelBehavior,
        FloatingLabelBehavior.always,
      );
    }
  });
}
