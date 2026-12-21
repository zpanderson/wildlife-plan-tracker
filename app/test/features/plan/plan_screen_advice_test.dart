// S02-23 AC6 (observation 85): the Plan screen shows the missing-practices
// advice, as Review does, and the coverage count stays the ticked
// activities'. In its own file: with the test font, the contrast check
// reads the 12 sp "Based on" link's colors exactly (Roboto, loaded by
// other files' 320 dp tests, blends its thin strokes into the background).
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/features/plan/plan_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import '../accessibility_qa_test.dart' show expectGuidelines;
import '../../support/source_links.dart';

final _ruleTitle = diskReferences().byId(ReferenceIds.threeOfSevenRule)!.title;

void main() {
  group('S02-23 AC6 (observation 85): the Plan screen\'s missing practices', () {
    const one =
        "Supplemental water has no practice yet, so it can't count toward "
        '3-of-7. Edit the plan to add one, or untick it.';
    const two =
        'Supplemental water and Census counts have no practices yet, so they '
        "can't count toward 3-of-7. Edit the plan to add practices, or untick "
        'them.';
    final advice = find.byKey(const ValueKey('missing-practices'));
    Finder inAdvice(Finder matching) =>
        find.descendant(of: advice, matching: matching);

    testWidgets(
      'S02-23 AC6: 4 ticked activities with no practice under Supplemental water show no coverage banner and the caution Recommendation above the activity cards',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [burning(), spotlightCounts(), hogControl()],
          extraActivities: [Activity.supplementalWater],
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        expect(find.textContaining('This plan covers'), findsNothing);
        expect(inAdvice(find.text(one)), findsOneWidget);
        expect(inAdvice(find.text('Recommendation')), findsOneWidget);
        expect(inAdvice(find.byIcon(Icons.info)), findsOneWidget);
        expect(
          inAdvice(sourceLinkContaining('Based on: $_ruleTitle')),
          findsOneWidget,
        );
        expect(
          tester.getBottomLeft(advice).dy,
          lessThanOrEqualTo(
            tester.getTopLeft(planActivity(Activity.habitatControl)).dy,
          ),
        );
        // The empty card is still shown.
        expect(planActivity(Activity.supplementalWater), findsOneWidget);
      },
    );

    testWidgets(
      'S02-23 AC6: two activities without practices are joined in one advice',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [burning(), hogControl()],
          extraActivities: [Activity.supplementalWater, Activity.census],
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        expect(find.textContaining('This plan covers'), findsNothing);
        expect(inAdvice(find.text(two)), findsOneWidget);
      },
    );

    testWidgets(
      'S02-23 AC6: with a practice under every ticked activity, there is no missing-practices advice',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [
            burning(),
            spotlightCounts(),
            hogControl(),
            waterChecks(),
          ],
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        expect(find.byType(PlanScreen), findsOneWidget);
        expect(advice, findsNothing);
        expect(find.textContaining('no practice'), findsNothing);
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'S02-23 AC6: the Plan screen with the advice meets the tap target and contrast guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final plan = await appWithSavedPlan(
            practices: [burning(), hogControl()],
            extraActivities: [Activity.supplementalWater, Activity.census],
          );
          await pumpTall(plan.app, tester);
          await openPlanScreen(tester);
          expect(advice, findsOneWidget);

          await expectGuidelines(tester, 'Plan screen (${brightness.name})');
        },
      );
    }
  });
}
