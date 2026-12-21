// S02-19 AC4 to AC9 on the app's screens: the 3-of-7 card's source, the
// coverage banner and the on-track warning as Recommendations, the minimum
// acreage note's source, and the catalog default window's Recommendation.
//
// Reads use plain queries (see the note in test/support/test_app.dart).
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';
import 'package:wildlife_plan_tracker/core/widgets/coverage_banner.dart';
import 'package:wildlife_plan_tracker/core/widgets/notice_banner.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';
import '../../support/source_links.dart';

final _references = diskReferences();
final _ruleTitle = _references.byId(ReferenceIds.threeOfSevenRule)!.title;
final _ruleUrl = Uri.parse(
  _references.byId(ReferenceIds.threeOfSevenRule)!.url,
);
final _guidelinesTitle = _references.byId(ReferenceIds.comptroller96354)!.title;
final _guidelinesUrl = Uri.parse(
  _references.byId(ReferenceIds.comptroller96354)!.url,
);

Finder onTrack() => find.byKey(const ValueKey('on-track-warning'));
Finder catalogAdvice() => find.byKey(const ValueKey('catalog-window-advice'));

Finder inFinder(Finder of, Finder matching) =>
    find.descendant(of: of, matching: matching);

Color? boxColor(WidgetTester tester, Finder of) =>
    (tester
                .widget<Container>(
                  inFinder(
                    inFinder(of, find.byType(NoticeBanner)),
                    find.byType(Container),
                  ).first,
                )
                .decoration!
            as BoxDecoration)
        .color;

/// The import wizard for "Home Ranch" at [step], with [activities] ticked
/// and one practice under each, opened from Home.
Future<(TestApp, PlanVersion)> openWizardAt(
  WidgetTester tester, {
  required int step,
  required List<Activity> activities,
  FakeLinkOpener? linkOpener,
}) async {
  final app = TestApp(linkOpener: linkOpener);
  final property = await app.addProperty('Home Ranch', totalAcres: 1250);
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
  return (app, draft);
}

/// The practice editor for the catalog's "Prescribed burning" (Dec–Mar),
/// picked on step 4.
Future<(TestApp, PlanVersion)> openCatalogEditor(
  WidgetTester tester, {
  Catalog Function()? catalog,
  FakeLinkOpener? linkOpener,
}) async {
  useTallScreen(tester);
  final app = TestApp(catalog: catalog, linkOpener: linkOpener);
  final property = await app.addProperty('Home Ranch', totalAcres: 1250);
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
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  await tapVisible(tester, find.text('Add from catalog'));
  await tapVisible(tester, find.text('Prescribed burning'));
  expect(appBarText('Add practice'), findsOneWidget);
  return (app, draft);
}

/// The disk catalog with a TPWD source on "Prescribed burning" (S02-3).
Catalog catalogWithTpwdSource() {
  final raw = jsonDecode(
    File('assets/catalog/practices.json').readAsStringSync(),
  ) as Map<String, Object?>;
  for (final practice in raw['practices']! as List<Object?>) {
    final map = practice! as Map<String, Object?>;
    if (map['key'] == 'prescribed_burning') {
      map['tpwdRef'] = 'Edwards Plateau guidelines, p. 14';
      map['references'] = [
        {
          'title': 'Prescribed burning in the Edwards Plateau',
          'url': 'https://tpwd.texas.gov/burning.pdf#page=14',
        },
        {'title': 'Fire', 'url': 'https://tpwd.texas.gov/fire/'},
      ];
    }
  }
  return parseCatalog(jsonEncode(raw));
}

/// The disk catalog without its TPWD sources, as version 1 was before
/// S02-3.
Catalog catalogWithoutTpwdSource() {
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

Future<void> chooseMonth(
  WidgetTester tester,
  String label,
  String month,
) async {
  await tapVisible(
    tester,
    find.widgetWithText(DropdownButtonFormField<int>, label),
  );
  await tester.tap(find.text(month).last);
  await tester.pumpAndSettle();
}

void main() {
  group('S02-19 AC5: the 3-of-7 card cites its source', () {
    testWidgets(
      'S08-6 H3: under the answer the card shows the short "Source" link, '
      'not the Tax Code citation',
      (tester) async {
        useTallScreen(tester);
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        final (_, practices) = await app.addPlan(
          property.id,
          practices: fourPractices(),
        );
        await logAc2Data(app, property, practices, 2026);
        await app.pump(tester);
        expect(
          inFinder(threeOfSevenCard(), sourceLink('Source: $_ruleTitle')),
          findsOneWidget,
        );
        expect(
          inFinder(threeOfSevenCard(), find.textContaining('Tax Code')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'S02-19 AC5 (S01-10 AC2): "Source: <title>" shows under the status line, the counts are unchanged, and it opens 96-354',
      (tester) async {
        useTallScreen(tester);
        final opener = FakeLinkOpener();
        final app = TestApp(linkOpener: opener);
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        final (_, practices) = await app.addPlan(
          property.id,
          practices: fourPractices(),
        );
        await logAc2Data(app, property, practices, 2026);
        await app.pump(tester);

        final link = sourceLink('Source: $_ruleTitle');
        expect(inFinder(threeOfSevenCard(), link), findsOneWidget);
        expect(find.text('2 of 7'), findsOneWidget);
        final status = find.text('Not met yet, 1 more needed');
        expect(status, findsOneWidget);
        expect(
          tester.getTopLeft(link).dy,
          greaterThan(tester.getBottomLeft(status).dy),
        );
        expect(
          tester.getTopLeft(link).dy,
          lessThan(tester.getTopLeft(activityRow(Activity.habitatControl)).dy),
        );
        expect(
          textsIn(tester, activityRow(Activity.habitatControl)).last,
          'Met',
        );

        await openSource(tester, link);
        expect(opener.opened, [_ruleUrl]);
      },
    );
  });

  group('S02-19 AC7: the coverage banner and the on-track warning are Recommendations', () {
    testWidgets(
      'S02-19 AC7 (S01-8 AC18): on step 3, 3 activities give a caution Recommendation and 2 an error one, each "Based on" the 3-of-7 rule; Next stays enabled',
      (tester) async {
        final (_, _) = await openWizardAt(
          tester,
          step: 3,
          activities: const [
            Activity.habitatControl,
            Activity.predatorControl,
            Activity.census,
          ],
        );
        final banner = find.byType(CoverageBanner);
        expect(
          inFinder(banner, find.text(recommendationLabel)),
          findsOneWidget,
        );
        expect(
          inFinder(
            banner,
            find.text(
              'This plan covers 3 of the 7 activities. If any one of them is '
              'missed in a year, the property drops below the minimum of 3.',
            ),
          ),
          findsOneWidget,
        );
        expect(inFinder(banner, find.byIcon(Icons.info)), findsOneWidget);
        expect(
          inFinder(banner, sourceLink('Based on: $_ruleTitle')),
          findsOneWidget,
        );
        final scheme = Theme.of(tester.element(banner)).colorScheme;
        expect(boxColor(tester, banner), scheme.tertiaryContainer);
        final next = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Next'),
        );
        expect(next.onPressed, isNotNull);
        expect(
          find.byIcon(Icons.close).hitTestable(),
          findsOneWidget,
          reason: "only the wizard's own Close",
        );

        await tapVisible(
          tester,
          find.widgetWithText(CheckboxListTile, Activity.census.label),
        );
        // Unticking an activity with practices asks first (S01-9 AC12).
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();
        expect(
          inFinder(
            banner,
            find.text(
              "This plan covers 2 of the 7 activities. It doesn't meet the "
              'minimum of 3.',
            ),
          ),
          findsOneWidget,
        );
        expect(
          inFinder(banner, find.byIcon(Icons.error_outline)),
          findsOneWidget,
        );
        expect(
          inFinder(banner, find.text(recommendationLabel)),
          findsOneWidget,
        );
        expect(
          inFinder(banner, sourceLink('Based on: $_ruleTitle')),
          findsOneWidget,
        );
        // 2026-12-21 (S08-1, Q288): error-level advice is the amber box
        // too; red is kept for what blocks a save.
        expect(boxColor(tester, banner), scheme.tertiaryContainer);
        expect(boxColor(tester, banner), isNot(scheme.errorContainer));
      },
    );

    testWidgets(
      'S02-19 AC7 (S01-9 AC14): on Review the banner is a Recommendation with its link, and "Save plan" stays enabled',
      (tester) async {
        final opener = FakeLinkOpener();
        await openWizardAt(
          tester,
          step: 5,
          activities: const [Activity.habitatControl, Activity.census],
          linkOpener: opener,
        );
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        final banner = find.byType(CoverageBanner);
        expect(
          inFinder(banner, find.text(recommendationLabel)),
          findsOneWidget,
        );
        expect(
          inFinder(banner, find.byIcon(Icons.error_outline)),
          findsOneWidget,
        );
        final save = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        expect(save.onPressed, isNotNull);

        await openSource(
          tester,
          inFinder(banner, sourceLink('Based on: $_ruleTitle')),
        );
        expect(opener.opened, [_ruleUrl]);
      },
    );

    testWidgets(
      'S02-19 AC7 (S01-10 AC4, AC5): on Home the coverage banner and the on-track warning are Recommendations; the on-track warning is a caution, not in the error color',
      (tester) async {
        useTallScreen(tester);
        // Nothing logged on 2026-11-28: 0 on track, so the warning shows.
        final (app, _, _) = await appWithPlan(fourPractices().sublist(0, 3));
        await app.pump(tester);

        final banner = find.byType(CoverageBanner);
        expect(
          inFinder(banner, find.text(recommendationLabel)),
          findsOneWidget,
        );
        expect(
          inFinder(banner, sourceLink('Based on: $_ruleTitle')),
          findsOneWidget,
        );
        expect(inFinder(banner, find.byIcon(Icons.info)), findsOneWidget);

        expect(
          inFinder(
            onTrack(),
            find.text(
              // November 28: 2 months left (S02-17 AC1).
              'On track: 0 of 7 activities, with 2 months left in 2026. At '
              'least 3 are needed.',
            ),
          ),
          findsOneWidget,
        );
        expect(
          inFinder(onTrack(), find.text(recommendationLabel)),
          findsOneWidget,
        );
        expect(inFinder(onTrack(), find.byIcon(Icons.info)), findsOneWidget);
        expect(inFinder(onTrack(), find.byIcon(Icons.schedule)), findsNothing);
        expect(
          inFinder(onTrack(), sourceLink('Based on: $_ruleTitle')),
          findsOneWidget,
        );
        final scheme = Theme.of(tester.element(onTrack())).colorScheme;
        expect(boxColor(tester, onTrack()), scheme.tertiaryContainer);
        expect(boxColor(tester, onTrack()), isNot(scheme.errorContainer));
        expect(
          tester
              .widget<NoticeBanner>(
                inFinder(onTrack(), find.byType(NoticeBanner)),
              )
              .tone,
          NoticeTone.caution,
        );
      },
    );
  });

  group('S02-19 AC8: the minimum acreage note cites 96-354', () {
    for (final screen in ['form', 'step']) {
      testWidgets(
        'S02-19 AC8: on the property $screen, the note shows "Source: <96-354\'s title>" and opens 96-354; its text is unchanged and Save or Next still works',
        (tester) async {
          useTallScreen(tester);
          final opener = FakeLinkOpener();
          final app = TestApp(linkOpener: opener);
          final property = await app.properties.create(
            const PropertyFields(
              name: 'Home Ranch',
              totalAcres: 1250,
              ecoregion: 'Blackland Prairies',
              ecoregionKey: 'blackland_prairies',
            ),
          );
          await app.setLastProperty(property.id);
          if (screen == 'step') {
            final draft = await app.plans.getOrCreateDraft(property.id);
            await app.plans.updateDraft(
              draft.id,
              const PlanVersionsCompanion(
                startYear: Value(2026),
                importStep: Value(2),
              ),
            );
          }
          await app.pump(tester);
          if (screen == 'form') {
            await tester.tap(find.byTooltip('Show menu'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Edit property'));
            await tester.pumpAndSettle();
          } else {
            await tapVisible(tester, find.text('Continue'));
          }
          await tester.ensureVisible(field('Wildlife acres'));
          await tester.enterText(field('Wildlife acres'), '10');
          await tester.pumpAndSettle();

          final wildlife = field('Wildlife acres');
          expect(
            inFinder(
              wildlife,
              find.text(
                'Appraisal districts in the Blackland Prairies set a minimum '
                'between 12.5 and 16.7 acres; check yours. '
                '$minimumAcreageExplanation',
              ),
            ),
            findsOneWidget,
          );
          expect(
            inFinder(wildlife, find.byIcon(Icons.info_outline)),
            findsOneWidget,
          );
          expect(
            inFinder(wildlife, find.text(recommendationLabel)),
            findsNothing,
          );
          final link = inFinder(
            wildlife,
            sourceLink('Source: $_guidelinesTitle'),
          );
          expect(link, findsOneWidget);
          await openSource(tester, link);
          expect(opener.opened, [_guidelinesUrl]);

          // The helper (at or above the range) isn't the note: no link.
          await tester.enterText(field('Wildlife acres'), '20');
          await tester.pumpAndSettle();
          expect(sourceLink('Source: $_guidelinesTitle'), findsNothing);

          await tester.enterText(field('Wildlife acres'), '10');
          await tester.pumpAndSettle();
          if (screen == 'form') {
            await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
          } else {
            await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
            expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
          }
          expect(
            (await app.properties.getById(property.id))!.wildlifeAcres,
            10,
          );
        },
      );
    }
  });

  group('S02-19 AC9: a catalog default window gets a Recommendation', () {
    testWidgets(
      'S02-19 AC9 (S01-9 AC3): without a TPWD source, under the window preview, an info Recommendation with no link, gone once the window changes; Save works',
      (tester) async {
        final (app, draft) = await openCatalogEditor(
          tester,
          catalog: catalogWithoutTpwdSource,
        );
        final advice = catalogAdvice();
        expect(
          inFinder(advice, find.text(catalogWindowAdviceText)),
          findsOneWidget,
        );
        expect(
          inFinder(advice, find.text(recommendationLabel)),
          findsOneWidget,
        );
        expect(
          inFinder(advice, find.byIcon(Icons.info_outline)),
          findsOneWidget,
        );
        expect(inFinder(advice, find.byType(TextButton)), findsNothing);
        final preview = find.byKey(const ValueKey('window-preview'));
        expect(
          tester.getTopLeft(advice).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(preview).dy),
        );

        await chooseMonth(tester, 'Window ends', 'Feb');
        expect(catalogAdvice(), findsNothing);
        await chooseMonth(tester, 'Window ends', 'Mar');
        expect(catalogAdvice(), findsOneWidget, reason: 'the default again');

        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        final saved = (await app.plans.getPractices(draft.id)).single;
        expect(saved.catalogKey, 'prescribed_burning');
        expect(saved.windowStartMonth, 12);
        expect(saved.windowEndMonth, 3);
      },
    );

    testWidgets(
      'S02-19 AC9: an existing catalog practice with its default window shows it; a custom practice doesn\'t',
      (tester) async {
        useTallScreen(tester);
        final app = TestApp();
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
            catalogKey: 'prescribed_burning',
            window: TimingWindow(12, 3),
          ),
        );
        await app.pump(tester);
        await tapVisible(tester, find.text('Continue'));
        await tapVisible(tester, find.text('Burn the north pasture'));
        expect(appBarText('Edit practice'), findsOneWidget);
        expect(catalogAdvice(), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Add custom practice'));
        expect(appBarText('Add practice'), findsOneWidget);
        expect(catalogAdvice(), findsNothing);
        expect(find.text(catalogWindowAdviceText), findsNothing);
      },
    );

    testWidgets(
      'S02-19 AC9: with a tpwdRef and references, it is sourced advice "Source: <first reference\'s title>"',
      (tester) async {
        final opener = FakeLinkOpener();
        await openCatalogEditor(
          tester,
          catalog: catalogWithTpwdSource,
          linkOpener: opener,
        );
        final advice = catalogAdvice();
        expect(
          inFinder(advice, find.text(catalogWindowSourcedText)),
          findsOneWidget,
        );
        expect(inFinder(advice, find.text(recommendationLabel)), findsNothing);
        final link = inFinder(
          advice,
          sourceLink('Source: Prescribed burning in the Edwards Plateau'),
        );
        expect(link, findsOneWidget);
        await openSource(tester, link);
        expect(opener.opened, [
          Uri.parse('https://tpwd.texas.gov/burning.pdf#page=14'),
        ]);
      },
    );

    testWidgets(
      'S02-19 AC9 with S02-3\'s data: the bundled "Prescribed burning" cites its TPWD section, and the text doesn\'t claim TPWD set the window',
      (tester) async {
        final opener = FakeLinkOpener();
        await openCatalogEditor(tester, linkOpener: opener);
        final burning = diskCatalog().byKey('prescribed_burning')!;
        final first = burning.references.first;
        final advice = catalogAdvice();
        expect(
          inFinder(advice, find.text(catalogWindowSourcedText)),
          findsOneWidget,
        );
        expect(catalogWindowSourcedText, contains("app's starter catalog"));
        expect(catalogWindowSourcedText, contains("See TPWD's guidance"));
        final link = inFinder(advice, sourceLink('Source: ${first.title}'));
        expect(link, findsOneWidget);
        await openSource(tester, link);
        expect(opener.opened, [first.uri]);
      },
    );
  });
}
