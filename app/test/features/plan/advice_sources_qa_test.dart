// QA round 5, S02-19 batch 1 (AC2–AC5, AC7–AC9) on the app's screens: the
// 3-of-7 card's source, the coverage banner and the on-track warning as
// Recommendations, the minimum acreage note's source and the catalog window
// Recommendation, with links opened through the real BrowserLinkOpener on
// TestApp's fake network check and launcher, and the guidelines in both
// themes. Reads use plain queries.
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/catalog/references.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';
import 'package:wildlife_plan_tracker/core/widgets/coverage_banner.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/core/widgets/notice_banner.dart';
import 'package:wildlife_plan_tracker/core/widgets/open_link.dart';

import '../../support/fixture_ecoregions.dart';
import '../../support/home_helpers.dart';
import '../../support/location_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/source_links.dart';
import '../../support/test_app.dart';

final _references = diskReferences();
final _rule = _references.byId('three_of_seven_rule')!;
final _guidelines = _references.byId('comptroller_96_354')!;
final _ruleLink = 'Based on: ${_rule.title}';
final _cardLink = 'Source: ${_rule.title}';
final _noteLink = 'Source: ${_guidelines.title}';

String _covers(int n) => n == 3
    ? 'This plan covers 3 of the 7 activities. If any one of them is missed '
          'in a year, the property drops below the minimum of 3.'
    : "This plan covers $n of the 7 activities. It doesn't meet the minimum "
          'of 3.';

Finder _in(Finder of, Finder matching) =>
    find.descendant(of: of, matching: matching);

Finder _onTrack() => find.byKey(const ValueKey('on-track-warning'));

Color? _boxColor(WidgetTester tester, Finder of) =>
    (tester
                .widget<Container>(
                  _in(
                    _in(of, find.byType(NoticeBanner)),
                    find.byType(Container),
                  ).first,
                )
                .decoration!
            as BoxDecoration)
        .color;

/// Records what the app copies to the clipboard.
List<String> _mockClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add(
          (call.arguments as Map<Object?, Object?>)['text']! as String,
        );
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

Future<void> _guidelinesPass(WidgetTester tester, String screen) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(
      tester,
      meetsGuideline(androidTapTargetGuideline),
      reason: screen,
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: screen,
    );
  } finally {
    handle.dispose();
  }
}

void _brightness(WidgetTester tester, Brightness brightness) {
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// The import wizard for "Home Ranch" at [step] with [activities] ticked and
/// one practice under each, opened from Home.
Future<TestApp> _wizardAt(
  WidgetTester tester, {
  required int step,
  required List<Activity> activities,
  double? totalAcres = 1250,
  FutureOr<Catalog> Function()? catalog,
}) async {
  final app = TestApp(catalog: catalog);
  final property = await app.addProperty('Home Ranch', totalAcres: totalAcres);
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      startYear: const Value(2026),
      activities: Value(activities),
      importStep: Value(step),
    ),
  );
  for (final activity in activities) {
    await app.plans.addPractice(
      draft.id,
      practiceFields(activity.label, activity),
    );
  }
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  return app;
}

/// The disk catalog with its TPWD sources removed, as it was before S02-3,
/// so AC9's Recommendation (no source) can still be checked on real
/// practices. With the sources, the editor shows S02-3's sourced advice.
Catalog _catalogWithoutTpwdSources() {
  final raw = jsonDecode(
    File('assets/catalog/practices.json').readAsStringSync(),
  ) as Map<String, Object?>;
  for (final practice in raw['practices']! as List<Object?>) {
    (practice! as Map<String, Object?>)
      ..remove('tpwdRef')
      ..remove('references');
  }
  return parseCatalog(jsonEncode(raw));
}

/// Checks the coverage banner shows [n] activities' Recommendation.
void _expectCoverage(WidgetTester tester, int n) {
  final banner = find.byType(CoverageBanner);
  final scheme = Theme.of(tester.element(banner)).colorScheme;
  expect(_in(banner, find.text(_covers(n))), findsOneWidget, reason: '$n');
  expect(_in(banner, find.text(recommendationLabel)), findsOneWidget);
  expect(_in(banner, sourceLink(_ruleLink)), findsOneWidget);
  expect(
    _in(banner, find.byIcon(n == 3 ? Icons.info : Icons.error_outline)),
    findsOneWidget,
    reason: '$n',
  );
  expect(
    _boxColor(tester, banner),
    // 2026-12-21 (S08-1, Q288): every level of advice is the amber box;
    // red is kept for what blocks a save. The icon still tells them apart.
    scheme.tertiaryContainer,
    reason: '$n',
  );
  expect(_in(banner, find.byType(IconButton)), findsNothing);
}

void main() {
  group('QA S02-19 AC5: the 3-of-7 card cites its source', () {
    testWidgets(
      'QA S02-19 AC5 AC3: the card\'s link opens 96-354 at #page=4 in an external app through the real opener; offline it launches nothing, shows S02-4\'s message, and "Copy link" copies the URL with its #page part',
      (tester) async {
        useTallScreen(tester);
        final copied = _mockClipboard(tester);
        final (app, property, practices) = await appWithPlan(fourPractices());
        await logAc2Data(app, property, practices, 2026);
        await app.pump(tester);
        // Four activities and three on track: no other advice on Home.
        expect(find.byType(AdviceView), findsNothing);
        expect(find.text(recommendationLabel), findsNothing);
        final link = _in(threeOfSevenCard(), sourceLink(_cardLink));
        expect(link, findsOneWidget);

        await openSource(tester, link);
        expect(app.launcher.calls, [
          (url: Uri.parse(_rule.url), mode: LaunchMode.externalApplication),
        ]);
        expect(find.text(LinkMessages.offline), findsNothing);

        app.network.online = false;
        await openSource(tester, link);
        expect(app.launcher.calls, hasLength(1));
        expect(find.text(LinkMessages.offline), findsOneWidget);
        await tester.tap(
          find.widgetWithText(SnackBarAction, LinkMessages.copyLink),
        );
        await tester.pumpAndSettle();
        expect(copied, [
          'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf'
              '#page=4',
        ]);
        expect(find.text(LinkMessages.copied), findsOneWidget);
        // Still Home, with the counts as they were.
        expect(find.text('3 of 7'), findsNothing);
        expect(find.text('2 of 7'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S02-19 AC5: the link shows under each status line: "Minimum met" this year and "Minimum not met" in a past year',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          fourPractices(),
          startYear: 2025,
        );
        await logAc2Data(app, property, practices, 2026);
        await app.logWork(
          propertyId: property.id,
          practice: practices[1],
          date: DateTime.utc(2026, 4, 1),
          amount: 10,
        );
        await app.pump(tester);
        expect(find.text('3 of 7'), findsOneWidget);
        expect(find.text('Minimum met'), findsOneWidget);
        expect(_in(threeOfSevenCard(), sourceLink(_cardLink)), findsOneWidget);
        expect(
          tester.getTopLeft(sourceLink(_cardLink)).dy,
          greaterThan(tester.getBottomLeft(find.text('Minimum met')).dy),
        );

        await chooseYear(tester, 2025);
        expect(find.text('Minimum not met'), findsOneWidget);
        expect(_in(threeOfSevenCard(), sourceLink(_cardLink)), findsOneWidget);
      },
    );

    for (final (name, references)
        in <(String, FutureOr<References> Function())>[
          ('still loading', () => Completer<References>().future),
          ('failed', () => Future.error(const FormatException('broken'))),
        ]) {
      testWidgets(
        'QA S02-19 AC2 AC5 AC7: with the references $name, Home shows the card\'s counts and status, and both Recommendations with their label and text, with no link and no error',
        (tester) async {
          useTallScreen(tester);
          final app = TestApp(references: references);
          final property = await app.addProperty('Home Ranch');
          await app.setLastProperty(property.id);
          await app.addPlan(
            property.id,
            practices: fourPractices().sublist(0, 2),
          );
          await app.pump(tester);
          expect(tester.takeException(), isNull);
          expect(find.text('0 of 7'), findsOneWidget);
          expect(find.text('Not met yet, 3 more needed'), findsOneWidget);
          _expectCoverageWithoutLink(tester, 2);
          expect(
            _in(_onTrack(), find.text(recommendationLabel)),
            findsOneWidget,
          );
          expect(
            _in(_onTrack(), find.textContaining('On track: 0 of 7')),
            findsOneWidget,
          );
          // The only text button is Home's "See all in agenda" (S02-18
          // AC8): no advice link shows.
          expect(find.byType(TextButton), findsOneWidget);
          expect(
            find.widgetWithText(TextButton, 'See all in agenda'),
            findsOneWidget,
          );
          expect(find.textContaining('Source:'), findsNothing);
          expect(find.textContaining('Based on:'), findsNothing);
        },
      );
    }
  });

  group('QA S02-19 AC7: the coverage banner and the on-track warning', () {
    testWidgets(
      'QA S02-19 AC7: on step 3, ticking 0 to 4 activities: 0, 1 and 2 give the error-level Recommendation, exactly 3 the caution one, 4 none; Next is never disabled',
      (tester) async {
        useTallScreen(tester);
        await _wizardAt(tester, step: 3, activities: const []);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final order = [
          Activity.habitatControl,
          Activity.predatorControl,
          Activity.census,
          Activity.supplementalWater,
        ];
        for (var n = 0; n <= 4; n++) {
          if (n > 0) {
            await tapVisible(
              tester,
              find.widgetWithText(CheckboxListTile, order[n - 1].label),
            );
          }
          if (n < 4) {
            _expectCoverage(tester, n);
          } else {
            expect(find.textContaining('This plan covers'), findsNothing);
            expect(find.text(recommendationLabel), findsNothing);
            expect(sourceLink(_ruleLink), findsNothing);
            expect(find.byType(AdviceView), findsNothing);
          }
          final next = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Next'),
          );
          expect(next.onPressed, isNotNull, reason: '$n');
        }
        // Back to exactly 3.
        await tapVisible(
          tester,
          find.widgetWithText(CheckboxListTile, order[3].label),
        );
        _expectCoverage(tester, 3);
      },
    );

    testWidgets(
      'QA S02-19 AC7: on Home, 3 practices under 2 activities (activities are counted) give the error-level Recommendation, and its link opens the rule',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan([
          practiceFields('Brush management', Activity.habitatControl),
          practiceFields('Prescribed burning', Activity.habitatControl),
          practiceFields(
            'Spotlight counts',
            Activity.census,
            unit: PracticeUnit.each,
          ),
        ]);
        await app.pump(tester);
        _expectCoverage(tester, 2);
        await openSource(
          tester,
          _in(find.byType(CoverageBanner), sourceLink(_ruleLink)),
        );
        expect(app.launcher.calls, [
          (url: Uri.parse(_rule.url), mode: LaunchMode.externalApplication),
        ]);
      },
    );

    testWidgets(
      'QA S02-19 AC7: on Review, exactly 3 activities give the caution Recommendation, and "Save plan" saves version 1',
      (tester) async {
        useTallScreen(tester);
        final app = await _wizardAt(
          tester,
          step: 5,
          activities: const [
            Activity.habitatControl,
            Activity.predatorControl,
            Activity.census,
          ],
        );
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        _expectCoverage(tester, 3);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final property = (await app.properties.getAll()).single;
        expect(await app.plans.getDraft(property.id), isNull);
      },
    );

    for (final (date, shows) in [
      (DateTime.utc(2026, 9, 30, 12), false),
      (DateTime.utc(2026, 10, 1, 12), true),
      (DateTime.utc(2026, 12, 31, 12), true),
    ]) {
      testWidgets(
        'QA S02-19 AC7: on ${date.toIso8601String().substring(0, 10)} the on-track warning is ${shows ? 'a caution Recommendation "Based on" the rule, in the caution colors and never the error ones' : 'absent'}',
        (tester) async {
          useTallScreen(tester);
          final (app, _, _) = await appWithPlan(fourPractices(), now: date);
          await app.pump(tester);
          if (!shows) {
            expect(_onTrack(), findsNothing);
            expect(find.textContaining('On track:'), findsNothing);
            return;
          }
          final scheme = Theme.of(tester.element(_onTrack())).colorScheme;
          expect(
            _in(
              _onTrack(),
              find.text(
                // S02-17 AC1 counts the months left, the current one
                // included (updated at the merge with S02-17).
                'On track: 0 of 7 activities, with '
                '${date.month == 10 ? '3 months' : '1 month'} left in 2026. '
                'At least 3 are needed.',
              ),
            ),
            findsOneWidget,
          );
          expect(
            _in(_onTrack(), find.text(recommendationLabel)),
            findsOneWidget,
          );
          expect(_in(_onTrack(), sourceLink(_ruleLink)), findsOneWidget);
          expect(_in(_onTrack(), find.byIcon(Icons.info)), findsOneWidget);
          for (final icon in [Icons.schedule, Icons.error_outline]) {
            expect(_in(_onTrack(), find.byIcon(icon)), findsNothing);
          }
          expect(_boxColor(tester, _onTrack()), scheme.tertiaryContainer);
          final message = tester.renderObject<RenderParagraph>(
            _in(_onTrack(), find.textContaining('On track:')),
          );
          expect(message.text.style?.color, scheme.onTertiaryContainer);
          expect(message.text.style?.color, isNot(scheme.onErrorContainer));
          // Four activities: no coverage banner, so the only error icon
          // on Home would be the coverage banner's.
          expect(find.byIcon(Icons.error_outline), findsNothing);
        },
      );
    }

    testWidgets(
      'QA S02-19 AC7: in November, three activities on track, or a past year, give no on-track warning',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          fourPractices(),
          startYear: 2025,
        );
        await logAc2Data(app, property, practices, 2026);
        await app.pump(tester);
        expect(_onTrack(), findsNothing);
        await chooseYear(tester, 2025);
        expect(find.text('Minimum not met'), findsOneWidget);
        expect(_onTrack(), findsNothing);
      },
    );
  });

  group('QA S02-19 AC4: on the app\'s screens', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S02-19 AC4: Home with the caution coverage banner, the on-track warning and the card\'s link, then with the error banner, passes the tap-target and contrast guidelines (${brightness.name})',
        (tester) async {
          _brightness(tester, brightness);
          useTallScreen(tester);
          final (app, _, _) = await appWithPlan(fourPractices().sublist(0, 3));
          await app.pump(tester);
          expect(
            Theme.of(tester.element(threeOfSevenCard())).brightness,
            brightness,
          );
          _expectCoverage(tester, 3);
          expect(_in(_onTrack(), sourceLink(_ruleLink)), findsOneWidget);
          expect(sourceLink(_cardLink), findsOneWidget);
          for (final link in find.byType(TextButton).evaluate()) {
            expect(
              tester.getSize(find.byWidget(link.widget)).height,
              greaterThanOrEqualTo(48),
            );
          }
          // Nothing can dismiss the advice.
          expect(
            find.ancestor(
              of: find.byType(AdviceView),
              matching: find.byType(Dismissible),
            ),
            findsNothing,
          );
          await _guidelinesPass(tester, 'Home, 3 activities');

          await tester.pumpWidget(const SizedBox());
          final (other, _, _) = await appWithPlan(
            fourPractices().sublist(0, 2),
          );
          await other.pump(tester);
          _expectCoverage(tester, 2);
          await _guidelinesPass(tester, 'Home, 2 activities');
        },
      );

      testWidgets(
        'QA S02-19 AC4: step 3 with the error banner and Review with the caution one pass both guidelines (${brightness.name})',
        (tester) async {
          _brightness(tester, brightness);
          useTallScreen(tester);
          await _wizardAt(tester, step: 3, activities: const [Activity.census]);
          _expectCoverage(tester, 1);
          await _guidelinesPass(tester, 'Step 3, 1 activity');

          await tester.pumpWidget(const SizedBox());
          await _wizardAt(
            tester,
            step: 5,
            activities: const [
              Activity.habitatControl,
              Activity.predatorControl,
              Activity.census,
            ],
          );
          _expectCoverage(tester, 3);
          await _guidelinesPass(tester, 'Review, 3 activities');
        },
      );

      for (final width in [320.0, 360.0]) {
        testWidgets(
          'QA S02-19 AC4 AC8: on a ${width.toInt()} dp form, the longest real note\'s source link wraps in full under it, is at least 48 dp tall, and passes both guidelines; Save stays enabled (${brightness.name})',
          (tester) async {
            _brightness(tester, brightness);
            tester.view.physicalSize = Size(width * 2, 1280);
            tester.view.devicePixelRatio = 2;
            addTearDown(tester.view.reset);
            final app = TestApp(ecoregionData: _bundledEcoregions);
            final property = await app.properties.create(
              const PropertyFields(
                name: 'Home Ranch',
                totalAcres: 1250,
                ecoregion: 'Gulf Prairies and Marshes',
                ecoregionKey: 'gulf_prairies_and_marshes',
              ),
            );
            await app.setLastProperty(property.id);
            await app.pump(tester);
            await tester.tap(find.byTooltip('Show menu'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Edit property'));
            await tester.pumpAndSettle();
            await tester.ensureVisible(field('Wildlife acres'));
            await tester.enterText(field('Wildlife acres'), '10');
            await tester.pumpAndSettle();

            final link = _in(field('Wildlife acres'), sourceLink(_noteLink));
            expect(link, findsOneWidget);
            await tester.ensureVisible(link);
            await tester.pumpAndSettle();
            final paragraph = tester.renderObject<RenderParagraph>(link);
            expect(paragraph.didExceedMaxLines, isFalse);
            final rect = tester.getRect(link);
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(width));
            final button = find.ancestor(
              of: link,
              matching: find.byType(TextButton),
            );
            expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
            expect(tester.takeException(), isNull);
            final save = tester.widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save'),
            );
            expect(save.onPressed, isNotNull);
            await _guidelinesPass(tester, 'Property form at $width dp');
          },
        );
      }

      for (final sourced in [false, true]) {
        // Updated at the merge with S02-3 (2026-11-30): the bundled catalog
        // now gives every practice a TPWD source, so the editor shows sourced
        // advice. The Recommendation case uses the catalog without sources.
        testWidgets(
          'QA S02-19 AC4 AC9: the practice editor with the catalog window ${sourced ? 'sourced advice (S02-3)' : 'Recommendation'} passes both guidelines; Save stays enabled (${brightness.name})',
          (tester) async {
            _brightness(tester, brightness);
            useTallScreen(tester);
            await _wizardAt(
              tester,
              step: 4,
              activities: const [Activity.habitatControl],
              catalog: sourced ? null : _catalogWithoutTpwdSources,
            );
            await tapVisible(tester, find.text('Add from catalog'));
            await tapVisible(tester, find.text('Brush management'));
            expect(appBarText('Add practice'), findsOneWidget);
            final advice = find.byKey(const ValueKey('catalog-window-advice'));
            expect(
              _in(advice, find.text(recommendationLabel)),
              sourced ? findsNothing : findsOneWidget,
            );
            expect(
              _in(advice, sourceLinkContaining('Source: ')),
              sourced ? findsOneWidget : findsNothing,
            );
            final save = tester.widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save'),
            );
            expect(save.onPressed, isNotNull);
            await _guidelinesPass(tester, 'Practice editor');
          },
        );
      }
    }
  });

  group('QA S02-19 AC8: the minimum acreage note cites 96-354', () {
    testWidgets(
      'QA S02-19 AC8: with the bundled ecoregions, the range note and the no-ecoregion note each have the 96-354 link, which opens the whole PDF; the helper and no note have none',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final app = TestApp(ecoregionData: _bundledEcoregions);
        final property = await app.properties.create(
          const PropertyFields(
            name: 'Home Ranch',
            totalAcres: 1250,
            ecoregion: 'Blackland Prairie',
            ecoregionKey: 'blackland_prairies',
          ),
        );
        await app.setLastProperty(property.id);
        final draft = await app.plans.getOrCreateDraft(property.id);
        await app.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            importStep: Value(2),
            startYear: Value(2026),
          ),
        );
        await app.pump(tester);
        await tapVisible(tester, find.text('Continue'));
        final wildlife = field('Wildlife acres');
        final notice = find.byKey(const ValueKey('acreage-notice'));
        final link = _in(wildlife, sourceLink(_noteLink));

        Future<void> type(String text) async {
          await tester.ensureVisible(wildlife);
          await tester.pumpAndSettle();
          await tester.enterText(wildlife, text);
          await tester.pumpAndSettle();
        }

        await type('10');
        expect(
          tester.widget<Text>(notice).data,
          'Appraisal districts in the Blackland Prairie set a minimum between '
          '12.5 and 16.7 acres; check yours. $minimumAcreageExplanation',
        );
        expect(link, findsOneWidget);
        expect(_in(wildlife, find.text(recommendationLabel)), findsNothing);
        expect(_in(wildlife, find.byIcon(Icons.info_outline)), findsOneWidget);
        // The link comes after the text.
        expect(
          tester.getTopLeft(link).dy,
          greaterThan(tester.getBottomLeft(notice).dy - 1),
        );

        await type('20');
        expect(
          tester.widget<Text>(notice).data,
          'Appraisal districts in the Blackland Prairie set a minimum between '
          '12.5 and 16.7 acres.',
        );
        expect(link, findsNothing);
        expect(_in(wildlife, find.byType(TextButton)), findsNothing);

        await chooseEcoregion(tester, 'Not set');
        await type('10');
        expect(
          tester.widget<Text>(notice).data,
          '$minimumAcreageExplanation $setEcoregionEnding',
        );
        expect(link, findsOneWidget);

        await type('100');
        expect(notice, findsNothing);
        expect(_in(wildlife, find.byType(TextButton)), findsNothing);

        await type('99.99');
        await openSource(tester, link);
        expect(app.launcher.calls, [
          (
            url: Uri.parse(
              'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf',
            ),
            mode: LaunchMode.externalApplication,
          ),
        ]);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect(
          (await app.properties.getById(property.id))!.wildlifeAcres,
          99.99,
        );
      },
    );

    testWidgets(
      'QA S02-19 AC8: an ecoregion with no range gives the note ending "Check with your appraisal district…", also with the 96-354 link',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final app = TestApp(ecoregionData: _fixtureWithNoRange);
        final property = await app.properties.create(
          const PropertyFields(
            name: 'Home Ranch',
            totalAcres: 1250,
            ecoregion: 'Llano Uplift',
            ecoregionKey: 'llano_uplift',
          ),
        );
        await app.setLastProperty(property.id);
        await app.pump(tester);
        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit property'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(field('Wildlife acres'));
        await tester.enterText(field('Wildlife acres'), '10');
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('acreage-notice')))
              .data,
          '$minimumAcreageExplanation $checkDistrictEnding',
        );
        expect(
          _in(field('Wildlife acres'), sourceLink(_noteLink)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QA S02-19 AC8 (S02-7 AC9): the target and amount warnings over total acres stay S02-7\'s FieldWarning, with no label or link, and save',
      (tester) async {
        useTallScreen(tester);
        final app = await _wizardAt(
          tester,
          step: 4,
          activities: const [Activity.habitatControl],
        );
        await tapVisible(tester, find.text('Add custom practice'));
        await tester.enterText(field('Description'), 'Brush management');
        await tapVisible(
          tester,
          find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit'),
        );
        await tester.tap(find.text('acres').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(field('Target amount'));
        await tester.enterText(field('Target amount'), '2,000');
        await tester.pumpAndSettle();
        const over = "More than this property's 1,250 total acres";
        final warning = find.byType(FieldWarning);
        expect(_in(warning, find.text(over)), findsOneWidget);
        expect(_in(warning, find.byIcon(Icons.info)), findsOneWidget);
        expect(find.text(recommendationLabel), findsNothing);
        expect(_in(warning, find.byType(TextButton)), findsNothing);
        expect(
          find.ancestor(of: find.text(over), matching: find.byType(AdviceView)),
          findsNothing,
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        final property = (await app.properties.getAll()).single;
        final draft = (await app.plans.getDraft(property.id))!;
        expect(
          (await app.plans.getPractices(draft.id))
              .map((p) => (p.description, p.targetAmount)),
          contains(('Brush management', 2000.0)),
        );

        // "Log work" for a saved plan's acres practice.
        await tester.pumpWidget(const SizedBox());
        final (logApp, home, _) = await appWithPlan([
          practiceFields('Brush management', Activity.habitatControl),
        ]);
        await logApp.properties.update(
          home.id,
          PropertyFields.of(home).copyWith(totalAcres: 1250.0),
        );
        await logApp.pump(tester);
        await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Brush management'));
        await typeANumber(tester);
        await tester.ensureVisible(field('Acres'));
        await tester.enterText(field('Acres'), '2,000');
        await tester.pumpAndSettle();
        expect(_in(find.byType(FieldWarning), find.text(over)), findsOneWidget);
        expect(find.text(recommendationLabel), findsNothing);
        expect(find.byType(AdviceView), findsNothing);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(
          (await logApp.db.select(logApp.db.logEntries).get()).single.amount,
          2000,
        );
      },
    );
  });

  group('QA S02-19 AC9: the catalog default window', () {
    // Updated at the merge with S02-3 (2026-11-30): the bundled catalog now
    // gives every practice a TPWD source, so this test uses the catalog
    // without sources; the next test checks the bundled, sourced case.
    testWidgets(
      'QA S02-19 AC9: for real catalog practices with year-round, wrapping (Aug–Feb, Dec–Mar) and in-year windows, the info Recommendation shows with no link until the start month changes',
      (tester) async {
        useTallScreen(tester);
        await _wizardAt(
          tester,
          step: 4,
          activities: const [Activity.habitatControl, Activity.census],
          catalog: _catalogWithoutTpwdSources,
        );
        final advice = find.byKey(const ValueKey('catalog-window-advice'));
        for (final (activity, name, start, other) in [
          (Activity.habitatControl, 'Grazing management', 'Jan', 'Feb'),
          (Activity.habitatControl, 'Brush management', 'Aug', 'Sep'),
          (Activity.habitatControl, 'Prescribed burning', 'Dec', 'Jan'),
          (Activity.census, 'Harvest records', 'Nov', 'Oct'),
          (Activity.census, 'Game-camera survey', 'Aug', 'Jul'),
        ]) {
          final section = activity == Activity.habitatControl ? 0 : 1;
          await tapVisible(tester, find.text('Add from catalog').at(section));
          await tapVisible(tester, find.text(name));
          expect(appBarText('Add practice'), findsOneWidget, reason: name);
          expect(
            _in(advice, find.text(catalogWindowAdviceText)),
            findsOneWidget,
          );
          expect(_in(advice, find.text(recommendationLabel)), findsOneWidget);
          expect(_in(advice, find.byIcon(Icons.info_outline)), findsOneWidget);
          expect(_in(advice, find.byType(TextButton)), findsNothing);
          final startField = find.widgetWithText(
            DropdownButtonFormField<int>,
            'Window starts',
          );
          expect(
            _in(startField, find.text(start)),
            findsOneWidget,
            reason: name,
          );
          await tapVisible(tester, startField);
          await tester.tap(find.text(other).last);
          await tester.pumpAndSettle();
          expect(advice, findsNothing, reason: '$name, start $other');
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          if (find.text('Discard').evaluate().isNotEmpty) {
            await tester.tap(find.text('Discard').last);
            await tester.pumpAndSettle();
          }
          expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'QA S02-19 AC9 with S02-3: for the bundled practices with wrapping and in-year windows, the sourced advice cites each practice\'s first TPWD reference with no Recommendation label, until the start month changes',
      (tester) async {
        useTallScreen(tester);
        await _wizardAt(
          tester,
          step: 4,
          activities: const [Activity.habitatControl, Activity.census],
        );
        final catalog = parseCatalog(
          File('assets/catalog/practices.json').readAsStringSync(),
        );
        final advice = find.byKey(const ValueKey('catalog-window-advice'));
        for (final (activity, key, other) in [
          (Activity.habitatControl, 'grazing_management', 'Feb'),
          (Activity.habitatControl, 'brush_management', 'Sep'),
          (Activity.habitatControl, 'prescribed_burning', 'Jan'),
          (Activity.census, 'harvest_records', 'Oct'),
          (Activity.census, 'camera_survey', 'Jul'),
        ]) {
          final practice = catalog.byKey(key)!;
          final name = practice.name;
          final section = activity == Activity.habitatControl ? 0 : 1;
          await tapVisible(tester, find.text('Add from catalog').at(section));
          await tapVisible(tester, find.text(name));
          expect(appBarText('Add practice'), findsOneWidget, reason: name);
          expect(
            _in(advice, find.text(catalogWindowSourcedText)),
            findsOneWidget,
            reason: name,
          );
          expect(
            _in(advice, find.text(recommendationLabel)),
            findsNothing,
            reason: name,
          );
          expect(
            _in(
              advice,
              sourceLink('Source: ${practice.references.first.title}'),
            ),
            findsOneWidget,
            reason: name,
          );
          await tapVisible(
            tester,
            find.widgetWithText(DropdownButtonFormField<int>, 'Window starts'),
          );
          await tester.tap(find.text(other).last);
          await tester.pumpAndSettle();
          expect(advice, findsNothing, reason: '$name, start $other');
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          if (find.text('Discard').evaluate().isNotEmpty) {
            await tester.tap(find.text('Discard').last);
            await tester.pumpAndSettle();
          }
          expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'QA S02-19 AC9: a saved practice whose catalog key the catalog no longer has, and any practice while the catalog has failed, show no advice and no error; saving works',
      (tester) async {
        useTallScreen(tester);
        for (final failed in [false, true]) {
          final app = TestApp(
            catalog: failed
                ? () => Future<Catalog>.error(const FormatException('broken'))
                : null,
          );
          final property = await app.addProperty('Home Ranch');
          await app.setLastProperty(property.id);
          final draft = await app.plans.getOrCreateDraft(property.id);
          await app.plans.updateDraft(
            draft.id,
            const PlanVersionsCompanion(
              startYear: Value(2026),
              activities: Value([Activity.habitatControl]),
              importStep: Value(4),
            ),
          );
          await app.plans.addPractice(
            draft.id,
            PracticeFields(
              activity: Activity.habitatControl,
              description: 'Burn the north pasture',
              unit: PracticeUnit.acres,
              catalogKey: failed ? 'prescribed_burning' : 'retired_practice',
              window: TimingWindow(12, 3),
            ),
          );
          await app.pump(tester);
          await tapVisible(tester, find.text('Continue'));
          await tapVisible(tester, find.text('Burn the north pasture'));
          expect(appBarText('Edit practice'), findsOneWidget);
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey('catalog-window-advice')),
            findsNothing,
            reason: failed ? 'catalog failed' : 'unknown key',
          );
          expect(find.text(catalogWindowAdviceText), findsNothing);
          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();
          final saved = (await app.plans.getPractices(draft.id)).single;
          expect((saved.windowStartMonth, saved.windowEndMonth), (12, 3));
          await tester.pumpWidget(const SizedBox());
        }
      },
    );
  });
}

/// The coverage banner for [n] activities as a Recommendation with no link
/// (the references aren't there).
void _expectCoverageWithoutLink(WidgetTester tester, int n) {
  final banner = find.byType(CoverageBanner);
  expect(_in(banner, find.text(_covers(n))), findsOneWidget);
  expect(_in(banner, find.text(recommendationLabel)), findsOneWidget);
  expect(_in(banner, find.byType(TextButton)), findsNothing);
}

EcoregionData _bundledEcoregions() => parseEcoregionData(
  File('assets/catalog/ecoregions.json').readAsStringSync(),
  knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
);

/// TestApp's fixture plus Llano Uplift, which has no range.
EcoregionData _fixtureWithNoRange() {
  final json = fixtureEcoregionJson();
  // In name order, after Edwards Plateau.
  (json['ecoregions']! as List<Object?>).insert(2, {
    'key': 'llano_uplift',
    'name': 'Llano Uplift',
    'source': 'fixture_ranges',
    'recheck': true,
    'guidelinesUrl': null,
    'minimumAcresRanges': <Object?>[],
  });
  return parseEcoregionData(
    jsonEncode(json),
    knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
  );
}
