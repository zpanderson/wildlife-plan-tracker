// QA's tests of `FormSession` (`core/widgets/form_session.dart`, S05-19,
// D42), filed by unit (T1); helpers only from `test/support/` (T2).
//
// QA Sprint 5 round 1 (2026-12-05): the phases step by step (busy is
// checking and writing until the form leaves; Save's own question is not),
// what the registry answers in each, a discard begun by Back that a Home
// reminder then shares, and Save's own question on a form with no change
// (observation 4). A generic form of QA's own, opened by go_router as the
// app's forms are, with the app's `openNotificationRoute`.
//
// QA Sprint 5 round 2 (2026-12-05), D05-1's fix: `leaveAfterFrame` closes
// the form itself until its `go` has run, and never longer: a second call
// meanwhile returns at once, a `go` that throws still ends it, and a form
// replaced before its frame runs no `go` and leaves nothing closing.
//
// QA Sprint 6 round 4 (2026-12-10), S06-9's change to `save`: a refused
// write shows its message while the form is open (also after Back said
// "Saving…"), and nothing once the form has gone; and every form in
// `lib/` that holds a session, the item editor among them, keeps S05-19's
// rules.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

import '../../support/discard_helpers.dart';

/// What the form did, in order.
final _log = <String>[];

/// The steps of a save the test holds: each waits for its completer.
class _Steps {
  final check = Completer<bool>();
  final confirm = Completer<bool>();
  final write = Completer<void>();
  final done = Completer<void>();
}

class _Form extends StatefulWidget {
  const _Form({this.steps, this.confirms = false, this.discardWaits});

  final _Steps? steps;
  final bool confirms;
  final Completer<void>? discardWaits;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final text = TextEditingController(text: 'Feeder 1');

  late final session = FormSession(
    inputs: () => [text],
    discard: () async {
      _log.add('discard');
      await widget.discardWaits?.future;
      _log.add('discarded');
    },
  );

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> save() {
    final steps = widget.steps;
    return session.save(
      check: steps == null ? null : () => steps.check.future,
      confirm: widget.confirms
          ? () => steps?.confirm.future ?? Future.value(true)
          : null,
      write: () async {
        await steps?.write.future;
        _log.add('write');
      },
      refused: 'Not saved',
      done: (_) async {
        await steps?.done.future;
        session.leave();
        if (mounted) Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) => DiscardGuard(
    session: session,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('The form'),
        actions: [
          ListenableBuilder(
            listenable: session,
            builder: (context, _) => TextButton(
              onPressed: session.canSave ? save : null,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: TextField(key: const ValueKey('field'), controller: text),
    ),
  );
}

class _App {
  _App(this.form);

  final _Form form;
  final container = ProviderContainer();

  FormGuards get guards => container.read(formGuardsProvider);

  late final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => Scaffold(appBar: AppBar(title: const Text('Home'))),
      ),
      GoRoute(
        path: '/other',
        builder: (_, _) => Scaffold(appBar: AppBar(title: const Text('Other'))),
      ),
      GoRoute(path: '/form', builder: (_, _) => form),
    ],
  );

  /// Pumps the app and pushes the form over Home; with [change], types in
  /// its field.
  Future<FormSession> open(WidgetTester tester, {bool change = true}) async {
    _log.clear();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    unawaited(router.push<void>('/form'));
    await tester.pumpAndSettle();
    if (change) {
      await tester.enterText(find.byKey(const ValueKey('field')), 'Feeder 2');
      await tester.pump();
    }
    return tester.state<_FormState>(find.byType(_Form)).session;
  }

  Future<void> remind(String route) =>
      openNotificationRoute(router, route, guards: guards);
}

Finder get _formShown => find.text('The form');
Finder get _savingShown => find.text(DiscardTexts.saving);

void main() {
  group('QA S05-19 (round 1): the phases of a save', () {
    testWidgets('QA S05-19 AC4, AC7 (readings 1, 3): checking is busy, Save\'s '
        'own question is not, writing and what follows it are busy until '
        'the form leaves; the registry reads each phase live and shows '
        'nothing while it is asked', (tester) async {
      final steps = _Steps();
      final app = _App(_Form(steps: steps, confirms: true));
      final session = await app.open(tester);
      final guards = app.guards;

      void expectPhase(
        FormPhase phase, {
        required bool busy,
        required int count,
      }) {
        expect(session.phase, phase);
        expect(session.busy, busy, reason: '$phase');
        expect(guards.isSaving, busy, reason: '$phase');
        expect(guards.mayPush, !busy, reason: '$phase');
        expect(guards.count, count, reason: '$phase');
        expect(_savingShown, findsNothing, reason: 'a pure query: $phase');
      }

      expectPhase(FormPhase.editing, busy: false, count: 1);
      expect(session.canSave, isTrue);
      await tester.tap(find.text('Save'));
      await tester.pump();
      expectPhase(FormPhase.checking, busy: true, count: 1);
      expect(session.canSave, isFalse);

      steps.check.complete(true);
      await tester.pump();
      expectPhase(FormPhase.asking, busy: false, count: 1);
      expect(session.canSave, isFalse, reason: 'one save at a time');
      expect(session.mayPop, isFalse);

      steps.confirm.complete(true);
      await tester.pump();
      expectPhase(FormPhase.writing, busy: true, count: 1);

      // A navigation dropped for it says "Saving…", once.
      guards.tellSaving();
      guards.tellSaving();
      await tester.pump();
      expect(_savingShown, findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);

      steps.write.complete();
      await tester.pump();
      expect(_log, ['write']);
      expect(session.phase, FormPhase.writing, reason: 'until it leaves');
      expect(guards.isSaving, isTrue);

      steps.done.complete();
      await tester.pumpAndSettle();
      expect(session.phase, FormPhase.closed);
      expect(guards.isSaving, isFalse);
      expect(guards.count, 0);
      expect(_formShown, findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S05-19: a check that fails ends the save there: the '
        'form is editing again, Save is enabled, nothing is written', (
      tester,
    ) async {
      final steps = _Steps();
      final app = _App(_Form(steps: steps));
      final session = await app.open(tester);
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(session.phase, FormPhase.checking);
      steps.check.complete(false);
      await tester.pumpAndSettle();
      expect(session.phase, FormPhase.editing);
      expect(session.canSave, isTrue);
      expect(app.guards.isSaving, isFalse);
      expect(app.guards.count, 1, reason: 'still changed');
      expect(_log, isEmpty);
      expect(_formShown, findsOneWidget);
    });
  });

  group('QA S05-19 (round 1): a discard begun by Back', () {
    testWidgets('QA S05-19 (reading 2): while Back\'s "Discard" runs, a pushed '
        'reminder is dropped with no message; a Home reminder then goes on, '
        'the discard runs once, and Home opens', (tester) async {
      final discardWaits = Completer<void>();
      final app = _App(_Form(discardWaits: discardWaits));
      final session = await app.open(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(session.phase, FormPhase.discarding);
      expect(_log, ['discard'], reason: 'the discard waits');
      expect(app.guards.isSaving, isFalse);
      expect(app.guards.mayPush, isFalse, reason: 'closing');

      await app.remind('/other');
      await tester.pump();
      expect(find.text('Other'), findsNothing, reason: 'dropped');
      expect(_savingShown, findsNothing, reason: 'with no message');

      final home = app.remind(AppRoutes.home);
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing, reason: 'nothing asked');
      discardWaits.complete();
      await home;
      await tester.pumpAndSettle();
      expect(_log, ['discard', 'discarded'], reason: 'once');
      expect(_formShown, findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Other'), findsNothing);
      expect(app.guards.count, 0);
      expect(tester.takeException(), isNull);
    });
  });

  group("QA S05-19 (round 1): Save's own question on a form with no "
      'change', () {
    testWidgets('QA S05-19 (as built, observation 4): while Save\'s own '
        'question shows on an unchanged form, the form is neither busy nor '
        'changed: a Home reminder replaces it with no question, and the '
        'save the user began writes nothing', (tester) async {
      final steps = _Steps();
      final app = _App(_Form(steps: steps, confirms: true));
      final session = await app.open(tester, change: false);
      steps.check.complete(true);
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump();
      expect(session.phase, FormPhase.asking);
      expect(app.guards.count, 0, reason: 'nothing counts');
      expect(app.guards.mayPush, isTrue);

      await app.remind(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing, reason: 'no question');
      expect(_formShown, findsNothing);
      expect(find.text('Home'), findsOneWidget);

      steps.confirm.complete(true);
      await tester.pumpAndSettle();
      expect(_log, isEmpty, reason: 'nothing written');
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S05-19 (as built, observation 4): the same with Back: '
        'the unchanged form closes with no question while Save\'s own '
        'question waits, and nothing is written', (tester) async {
      final steps = _Steps();
      final app = _App(_Form(steps: steps, confirms: true));
      final session = await app.open(tester, change: false);
      steps.check.complete(true);
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump();
      expect(session.phase, FormPhase.asking);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_formShown, findsNothing);
      steps.confirm.complete(true);
      await tester.pumpAndSettle();
      expect(_log, isEmpty);
    });
  });

  group('QA S05-19 (round 2): leaveAfterFrame (D05-1)', () {
    testWidgets('QA D05-1 (round 2): the form closes itself from '
        'leaveAfterFrame until its go has run; a second call meanwhile '
        'returns at once and go runs once; then nothing closes itself', (
      tester,
    ) async {
      final app = _App(const _Form());
      final session = await app.open(tester);
      var goes = 0;
      void go() {
        goes++;
        app.router.pop();
      }

      final first = session.leaveAfterFrame(go);
      var secondDone = false;
      unawaited(session.leaveAfterFrame(go).then((_) => secondDone = true));
      await tester.idle();
      expect(secondDone, isTrue, reason: 'returns at once');
      expect(session.phase, FormPhase.closed);
      expect(session.mayPop, isTrue);
      expect(app.guards.count, 0);
      expect(app.guards.isSaving, isFalse);
      expect(app.guards.mayPush, isFalse, reason: 'it closes itself');
      expect(goes, 0, reason: 'not before the frame');

      await tester.pump();
      await first;
      expect(goes, 1);
      expect(app.guards.mayPush, isTrue);
      await tester.pumpAndSettle();
      expect(_formShown, findsNothing);
      expect(find.text('Home'), findsOneWidget);
      unawaited(app.remind('/other'));
      await tester.pumpAndSettle();
      expect(find.text('Other'), findsOneWidget);
    });

    testWidgets('QA D05-1 (round 2): a go that throws still ends the '
        'closing, so pushes go on; the error reaches the caller, and Back '
        'then closes the form at once', (tester) async {
      final app = _App(const _Form());
      final session = await app.open(tester);
      Object? caught;
      final leaving = session
          .leaveAfterFrame(() => throw StateError('go failed'))
          .catchError((Object error) => caught = error);
      expect(app.guards.mayPush, isFalse);
      await tester.pump();
      await leaving;
      expect(caught, isA<StateError>());
      expect(app.guards.mayPush, isTrue, reason: 'never closing for good');
      expect(_formShown, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_formShown, findsNothing);
      unawaited(app.remind('/other'));
      await tester.pumpAndSettle();
      expect(find.text('Other'), findsOneWidget);
      expect(_log, isEmpty, reason: 'no discard: the form had left');
    });

    testWidgets('QA D05-1 (round 2): the stack replaced (a Home reminder) '
        "before the frame: go doesn't run, nothing throws, and once the "
        'form is gone nothing closes itself: a pushed reminder goes on', (
      tester,
    ) async {
      final app = _App(const _Form());
      final session = await app.open(tester);
      var goes = 0;
      final leaving = session.leaveAfterFrame(() {
        goes++;
        app.router.pop();
      });
      unawaited(app.remind(AppRoutes.home));
      await tester.pumpAndSettle();
      await leaving;
      expect(goes, 0);
      expect(tester.takeException(), isNull);
      expect(_formShown, findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(app.guards.count, 0);
      expect(app.guards.mayPush, isTrue);
      unawaited(app.remind('/other'));
      await tester.pumpAndSettle();
      expect(find.text('Other'), findsOneWidget);
    });
  });

  group('QA S06-9 (round 4): a refused write, with the form open or gone', () {
    const refusal = WriteRefused(WriteRefusalReason.invalid, 'QA');

    /// Opens the form changed, taps Save and lets it reach the write.
    Future<(_App, _Steps, FormSession)> writing(WidgetTester tester) async {
      final steps = _Steps();
      final app = _App(_Form(steps: steps));
      final session = await app.open(tester);
      await tester.tap(find.text('Save'));
      await tester.pump();
      steps.check.complete(true);
      await tester.pump();
      expect(session.phase, FormPhase.writing);
      return (app, steps, session);
    }

    testWidgets('QA S06-9 AC5 (round 4): a refusal while the form is open '
        'shows its message; the form stays with its values, editing, '
        'changed and registered, and Save can be tapped again', (tester) async {
      final (app, steps, session) = await writing(tester);
      steps.write.completeError(refusal);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.widgetWithText(SnackBar, 'Not saved'), findsOneWidget);
      expect(_formShown, findsOneWidget);
      expect(session.phase, FormPhase.editing);
      expect(session.canSave, isTrue);
      expect(session.isChanged, isTrue);
      expect(app.guards.count, 1);
      final field = find.descendant(
        of: find.byKey(const ValueKey('field')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(field).controller.text, 'Feeder 2');
      expect(_log, isEmpty);
    });

    testWidgets('QA S06-9 AC5 (round 4): Back while the write is held says '
        '"Saving…" and the form stays; the refusal then shows its message '
        'over the form', (tester) async {
      final (_, steps, session) = await writing(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(_savingShown, findsOneWidget);
      expect(_formShown, findsOneWidget);
      steps.write.completeError(refusal);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_savingShown, findsNothing);
      expect(find.widgetWithText(SnackBar, 'Not saved'), findsOneWidget);
      expect(_formShown, findsOneWidget);
      expect(session.phase, FormPhase.editing);
    });

    testWidgets('QA S06-9 AC6 (round 4): with the stack replaced while the '
        'write is held (as a restore or a cold start does), the refusal '
        'that answers afterwards shows nothing on the screen that replaced '
        'the form, and throws nothing', (tester) async {
      final (app, steps, _) = await writing(tester);
      app.router.go('/other');
      await tester.pumpAndSettle();
      expect(_formShown, findsNothing);
      expect(find.text('Other'), findsOneWidget);
      steps.write.completeError(refusal);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Not saved'), findsNothing);
      expect(find.text('Other'), findsOneWidget);
      expect(_log, isEmpty);
    });

    test('QA S06-9 (round 4): every form in lib/ that makes a FormSession '
        '(seven, the item editor and, from S06-13, the report screen among '
        'them) makes one, gives it to its '
        "DiscardGuard, disposes it, waits for no frame itself and doesn't "
        'wait between leave() and its pop or go (S05-19 AC1, D05-1, '
        'observation 6)', () {
      final forms = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              RegExp(r'= FormSession\(').hasMatch(file.readAsStringSync()))
            file.path.replaceAll(r'\', '/'),
      ]..sort();
      expect(forms, [
        // S07-5 AC5 (D42): "Add a species" and "Edit species".
        'lib/core/widgets/species_box.dart',
        'lib/features/import/practice_editor_screen.dart',
        // S17-6: a box of a nest box check.
        'lib/features/log/census/box_card.dart',
        'lib/features/log/entry_form_screen.dart',
        // S15-6 and S15-1: the ticked places and the points drawn.
        'lib/features/map/choose_places_screen.dart',
        'lib/features/map/draw_screen.dart',
        'lib/features/map/feature_form_screen.dart',
        // S07-6 AC5 (2026-12-14): a route's measurement editor.
        'lib/features/map/measurement_editor.dart',
        'lib/features/properties/property_form_screen.dart',
        'lib/features/reports/item_editor_screen.dart',
        // S06-13 AC7 (D43): a build in progress is the screen's unsaved
        // work.
        'lib/features/reports/report_screen.dart',
        'lib/features/schedule/chore_editor.dart',
      ]);
      for (final path in forms) {
        final source = File(path).readAsStringSync();
        expect(
          RegExp(r'FormSession\(').allMatches(source),
          hasLength(1),
          reason: path,
        );
        expect(source, contains('DiscardGuard('), reason: path);
        expect(source, contains('session: _session'), reason: path);
        expect(source, contains('_session.dispose();'), reason: path);
        expect(source, isNot(contains('endOfFrame')), reason: path);
        for (final match in RegExp(
          r'_session\.leave\(\);\s*(?://[^\n]*\s*)*(\S[^\n]*)',
        ).allMatches(source)) {
          expect(match.group(1), isNot(startsWith('await')), reason: path);
        }
      }
    });
  });
}
