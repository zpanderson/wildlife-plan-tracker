// QA round 31 (v0.4.0): S04-35 AC13 on the app's own forms. The developer's
// discard_throws_test.dart uses test forms whose discard only logs; these
// put the Log work form (whose "Discard" also stops its own Save) and Add
// property above a guard whose discard throws, and check that the form
// discarded first is usable again, as AC13's fourth point asks (D04-19).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/form_discard_helpers.dart' show formGuardsOf;
import '../../support/photo_widget_helpers.dart' show PhotoTestApp;
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;

Finder get _logForm => find.byType(EntryFormScreen);

/// The Log work form's Save button.
Finder get _save =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(TextButton));

Future<void> _typeNotes(WidgetTester tester) async {
  final notes = field('Notes').last;
  await tester.ensureVisible(notes);
  await tester.pumpAndSettle();
  await tester.enterText(notes, 'Half done');
  await tester.pump();
}

/// A guard under the open form: asked, it answers "Discard"; its discard
/// throws (as a form whose files can't be deleted would).
FormGuard _throwing(List<String> log) => FormGuard(
  ask: () async {
    log.add('ask under');
    return true;
  },
  discard: () async {
    log.add('discard under');
    throw StateError('under: a file not deleted');
  },
  kept: () => log.add('kept under'),
);

/// Registers [_throwing] first, then opens [route] (Log work by default)
/// over Home Ranch and changes it ([change]), so the form registers above
/// it; then asks the registry as a tapped Home reminder does, and answers
/// "Discard".
Future<PhotoTestApp> _formOverThrowingGuard(
  WidgetTester tester, {
  String? route,
  Future<void> Function(WidgetTester tester) change = _typeNotes,
}) async {
  final (photos, _, key) = await ranch();
  await photos.pump(tester);
  final log = <String>[];
  final under = Object();
  formGuardsOf(tester).register(under, _throwing(log));
  await pushTo(tester, route ?? AppRoutes.logPractice(key));
  await change(tester);
  final guards = formGuardsOf(tester);
  expect(guards.count, 2);

  Object? error;
  final asked = guards.mayReplaceStack().then<void>(
    (_) {},
    onError: (Object e) => error = e,
  );
  await tester.pumpAndSettle();
  expect(discardChangesDialog, findsOneWidget);
  await tester.tap(dialogButton(DiscardTexts.discard));
  await tester.pumpAndSettle();
  await asked;
  await tester.pumpAndSettle();
  // The error reaches the caller; the guard under the form was asked,
  // discarded (it threw) and told kept.
  expect(error, isA<StateError>());
  expect(log, ['ask under', 'discard under', 'kept under']);
  // It stays registered (it is the test's, not a form's); take it out, so
  // only the form's own registration is counted below.
  guards.unregister(under);
  expect(tester.takeException(), isNull);
  return photos;
}

void main() {
  group('QA S04-35 AC13: the app\'s forms discarded before a discard that '
      'throws', () {
    testWidgets('QA S04-35 AC13 (D04-19): the Log work form, discarded by '
        'the registry before a form under it whose discard throws, is usable '
        'again: Save is enabled, Back asks "Discard changes?" and "Discard" '
        'closes it, nothing written', (tester) async {
      final photos = await _formOverThrowingGuard(tester);
      expect(_logForm, findsOneWidget);
      expect(formGuardsOf(tester).count, 1);
      expect(tester.widget<TextButton>(_save).onPressed, isNotNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
    }, skip: true); // D04-19

    testWidgets('QA S04-35 AC13 (D04-19, as built): the Log work form, '
        'discarded by the registry before a form under it whose discard '
        'throws, stays discarding: Save is disabled, and Back (the app '
        'bar\'s or system back) does nothing, with no question and no '
        'message, so the form can\'t be left', (tester) async {
      await _formOverThrowingGuard(tester);
      expect(_logForm, findsOneWidget);
      // The guard is usable again and registers the form (it is changed
      // and, to the guard, busy)...
      expect(formGuardsOf(tester).count, 1);
      // ...but the form's own `_discarding` stays set: Save is disabled.
      expect(tester.widget<TextButton>(_save).onPressed, isNull);
      // The app bar's back: no question, no message; the form stays.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(_logForm, findsOneWidget);
      // System back: the same.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(_logForm, findsOneWidget);
      // A tapped Home reminder is refused too (the form is "busy").
      expect(await formGuardsOf(tester).mayReplaceStack(), isFalse);
      await tester.pumpAndSettle();
      expect(_logForm, findsOneWidget);
    });

    testWidgets('QA S04-35 AC13: Add property, discarded by the registry '
        'before a form under it whose discard throws, is usable again: Back '
        'asks "Discard changes?" and "Discard" closes it', (tester) async {
      await _formOverThrowingGuard(
        tester,
        route: AppRoutes.newProperty,
        change: (tester) async {
          await tester.enterText(field('Name'), 'Hill Ranch');
          await tester.pump();
        },
      );
      expect(find.text('Hill Ranch'), findsOneWidget);
      expect(formGuardsOf(tester).count, 1);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(find.text('Hill Ranch'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
