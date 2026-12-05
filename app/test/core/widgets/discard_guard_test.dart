// S04-19: the guard widget (D31) on a small form of its own: AC2 (Back and
// system back, the dialog's answers, Save), AC4 (the registry through the
// guard) and AC7 (the dialog at 320 dp with 2.0x text, in both themes).
//
// Changed on 2026-12-05 by S05-19 (D42): the sample form holds a
// `FormSession` and gives it to the guard, which no longer takes `inputs`,
// `listenable`, `busy`, `leaving` or `onBusy`. Where a test counted the
// form being told (`onBusy`), it now expects the session's "Saving…"
// message, shown once. S05-19's own tests are in `form_session_test.dart`.
// QA round 20's `discard_guard_round20_qa_test.dart` (observation 77, a
// discard that throws, S04-35 AC13) and `discard_throws_test.dart` (S04-35
// AC13) were replaced by S05-19 AC3's tests there.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

import '../../support/discard_helpers.dart';

/// What the sample form saved.
final saved = <String>[];

/// A form with a text field and a selection, guarded, that "Save" writes
/// to [saved] and closes. `saveWaits` holds Save waiting until completed;
/// completed with an error, the save fails and the form stays.
class _SampleForm extends StatefulWidget {
  const _SampleForm({this.saveWaits});

  final Completer<void>? saveWaits;

  @override
  State<_SampleForm> createState() => _SampleFormState();
}

class _SampleFormState extends State<_SampleForm> {
  final _name = TextEditingController(text: 'Feeder 4');
  var _kind = 'Feeder';
  late final _session = FormSession(inputs: () => [_name, _kind]);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() => _session.save(
    write: () async => widget.saveWaits?.future,
    refused: 'Not saved',
    done: (_) async {
      saved.add('${_name.text} ($_kind)');
      _session.leave();
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.of(context).pop();
    },
  );

  @override
  Widget build(BuildContext context) => DiscardGuard(
    session: _session,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Sample form'),
        actions: [
          ListenableBuilder(
            listenable: _session,
            builder: (context, _) => TextButton(
              onPressed: _session.canSave ? _save : null,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          for (final kind in ['Feeder', 'Blind'])
            ChoiceChip(
              label: Text(kind),
              selected: _kind == kind,
              onSelected: (_) => setState(() => _kind = kind),
            ),
        ],
      ),
    ),
  );
}

/// The app: a start page with "Open form", which pushes the form.
class _Harness {
  _Harness({this.saveWaits});

  final Completer<void>? saveWaits;
  late final container = ProviderContainer();
  FormGuards get guards => container.read(formGuardsProvider);

  late final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: const Text('Start')),
          body: Center(
            child: FilledButton(
              onPressed: () => context.push('/form'),
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/form',
        builder: (_, _) => _SampleForm(saveWaits: saveWaits),
      ),
    ],
  );

  Future<void> pump(
    WidgetTester tester, {
    ThemeMode mode = ThemeMode.light,
  }) async {
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: mode,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    expect(formOpen, findsOneWidget);
  }
}

Finder get formOpen => find.text('Sample form');
Finder get savingShown => find.text(DiscardTexts.saving);
Finder get nameField => find.byType(TextField);

String nameText(WidgetTester tester) =>
    tester.widget<TextField>(nameField).controller!.text;

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> appBarBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

void main() {
  setUp(saved.clear);

  group('S04-19 AC2: with no change, Back closes the form at once', () {
    for (final (name, back) in [
      ("the app bar's back", appBarBack),
      ('system back', systemBack),
    ]) {
      testWidgets('S04-19 AC2: $name on an untouched form closes it with no '
          'dialog', (tester) async {
        await _Harness().pump(tester);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(formOpen, findsNothing);
        expect(find.text('Start'), findsOneWidget);
      });

      testWidgets('S04-19 AC2: $name after typing a letter and deleting it, '
          'and choosing another kind and the first again, closes with no '
          'dialog', (tester) async {
        await _Harness().pump(tester);
        await tester.enterText(nameField, 'Feeder 45');
        await tester.pump();
        await tester.enterText(nameField, 'Feeder 4');
        await tester.tap(find.text('Blind'));
        await tester.pump();
        await tester.tap(find.text('Feeder'));
        await tester.pump();
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(formOpen, findsNothing);
      });
    }
  });

  group('S04-19 AC2: with a change, Back asks', () {
    for (final (name, back) in [
      ("the app bar's back", appBarBack),
      ('system back', systemBack),
    ]) {
      testWidgets('S04-19 AC2: $name shows "Discard changes?" with its text '
          'and buttons', (tester) async {
        await _Harness().pump(tester);
        await tester.enterText(nameField, 'Feeder 5');
        await tester.pump();
        await back(tester);
        expect(discardChangesDialog, findsOneWidget);
        expect(
          find.text("What you changed here won't be saved."),
          findsOneWidget,
        );
        expect(dialogButton('Keep editing'), findsOneWidget);
        expect(dialogButton('Discard'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextButton),
          ),
          findsNWidgets(2),
        );
        expect(formOpen, findsOneWidget);
      });
    }

    testWidgets('S04-19 AC2: a changed selection alone asks too', (
      tester,
    ) async {
      await _Harness().pump(tester);
      await tester.tap(find.text('Blind'));
      await tester.pump();
      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
    });

    for (final (name, answer)
        in <(String, Future<void> Function(WidgetTester))>[
          (
            '"Keep editing"',
            (tester) async {
              await tester.tap(dialogButton('Keep editing'));
              await tester.pumpAndSettle();
            },
          ),
          ('system back on the dialog', systemBack),
          (
            'a tap outside the dialog',
            (tester) async {
              await tester.tapAt(const Offset(4, 4));
              await tester.pumpAndSettle();
            },
          ),
        ]) {
      testWidgets('S04-19 AC2: $name leaves the form open with every value '
          'as it was, and Back asks again', (tester) async {
        final harness = _Harness();
        await harness.pump(tester);
        await tester.enterText(nameField, 'Feeder 5');
        await tester.tap(find.text('Blind'));
        await tester.pump();
        await appBarBack(tester);
        expect(discardChangesDialog, findsOneWidget);
        await answer(tester);
        expect(discardChangesDialog, findsNothing);
        expect(formOpen, findsOneWidget);
        expect(nameText(tester), 'Feeder 5');
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Blind'))
              .selected,
          isTrue,
        );
        expect(harness.guards.count, 1);
        await systemBack(tester);
        expect(discardChangesDialog, findsOneWidget);
      });
    }

    for (final (name, back) in [
      ("the app bar's back", appBarBack),
      ('system back', systemBack),
    ]) {
      testWidgets('S04-19 AC2: "Discard" after $name closes the form, and '
          'nothing is written', (tester) async {
        final harness = _Harness();
        await harness.pump(tester);
        await tester.enterText(nameField, 'Feeder 5');
        await tester.pump();
        await back(tester);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(formOpen, findsNothing);
        expect(find.text('Start'), findsOneWidget);
        expect(saved, isEmpty);
        expect(harness.guards.hasChanges, isFalse);
      });
    }

    testWidgets('S04-19 AC2: Save never asks: it writes and closes', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(tester);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(formOpen, findsNothing);
      expect(saved, ['Feeder 5 (Feeder)']);
      expect(harness.guards.hasChanges, isFalse);
    });

    // Changed on 2026-12-05 by S05-19 (D42): "the form is told" (an
    // `onBusy` count of 2, then 3) is now the session's "Saving…", shown
    // once while it shows.
    testWidgets('S04-19 AC2: while Save waits, Back shows no dialog and '
        'leaves the form open; the form says "Saving…"', (tester) async {
      final waits = Completer<void>();
      final harness = _Harness(saveWaits: waits);
      await harness.pump(tester);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pump();
      await systemBack(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(formOpen, findsOneWidget);
      expect(savingShown, findsOneWidget);
      // The registry is refused the same way, with no dialog.
      expect(await harness.guards.mayReplaceStack(), isFalse);
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);

      waits.complete();
      await tester.pumpAndSettle();
      expect(formOpen, findsNothing);
      expect(saved, ['Feeder 5 (Feeder)']);
    });
  });

  group('S04-19 AC4: the guard registers the form only while it has a '
      'change', () {
    testWidgets('S04-19 AC4: not at open; once changed, yes; changed back, '
        'no; closed, no', (tester) async {
      final harness = _Harness();
      await harness.pump(tester);
      expect(harness.guards.hasChanges, isFalse);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      expect(harness.guards.count, 1);
      await tester.tap(find.text('Blind'));
      await tester.pump();
      expect(harness.guards.count, 1);
      await tester.enterText(nameField, 'Feeder 4');
      await tester.tap(find.text('Feeder'));
      await tester.pump();
      expect(harness.guards.hasChanges, isFalse);
      await tester.enterText(nameField, 'Feeder 6');
      await tester.pump();
      expect(harness.guards.count, 1);

      // Closed by navigation that doesn't ask (a property deleted under
      // it, say): it is no longer registered.
      harness.router.go('/');
      await tester.pumpAndSettle();
      expect(formOpen, findsNothing);
      expect(harness.guards.hasChanges, isFalse);
    });

    testWidgets('S04-19 AC4 AC5: the registry asks the form "Discard '
        'changes?"; "Keep editing" keeps it and its values', (tester) async {
      final harness = _Harness();
      await harness.pump(tester);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      final answer = harness.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
      expect(nameText(tester), 'Feeder 5');
      expect(harness.guards.count, 1);
    });

    // Changed on 2026-12-04 with the fix for D04-12: Back no longer closes
    // the form itself when the registry shares its answer; the registry's
    // caller replaces it (a notification's `go`), which this test now does.
    testWidgets('S04-19 AC5 D04-12: Back and the registry asking at once show '
        'one dialog; on "Discard" Back leaves the form to the registry\'s '
        'navigation, which replaces it', (tester) async {
      final harness = _Harness();
      await harness.pump(tester);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      final answer = harness.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      // Back didn't pop: a pop would undo the caller's navigation.
      expect(formOpen, findsOneWidget);
      expect(harness.guards.hasChanges, isFalse);
      harness.router.go('/');
      await tester.pumpAndSettle();
      expect(formOpen, findsNothing);
      expect(saved, isEmpty);
    });

    testWidgets('D04-12: Back and the registry share one dialog; when the '
        'registry is dropped by a form under this one, Back goes on and '
        'closes the form', (tester) async {
      final harness = _Harness();
      await harness.pump(tester);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      // A form under this one that keeps its changes.
      final log = <String>[];
      final under = Object();
      harness.guards.register(
        under,
        FormGuard(
          ask: () async {
            log.add('asked');
            return false;
          },
        ),
      );
      await systemBack(tester);
      final answer = harness.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
      expect(log, ['asked']);
      expect(formOpen, findsNothing);
      expect(find.text('Start'), findsOneWidget);
      expect(saved, isEmpty);
      harness.guards.unregister(under);
    });

    testWidgets('Observation 70 (S04-22): Back and the registry share one '
        'dialog; when the question of a form under this one throws, Back '
        "doesn't stay waiting: it goes on and closes the form", (tester) async {
      final harness = _Harness();
      await harness.pump(tester);
      // A form under this one, registered first, whose question throws.
      final under = Object();
      harness.guards.register(
        under,
        FormGuard(ask: () async => throw StateError('no dialog')),
      );
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      await systemBack(tester);
      final answer = harness.guards.mayReplaceStack();
      final failed = expectLater(answer, throwsStateError);
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      await failed;
      expect(formOpen, findsNothing);
      expect(find.text('Start'), findsOneWidget);
      expect(saved, isEmpty);
      harness.guards.unregister(under);
    });
  });

  group('S04-25 AC6: the guard registers the form while Save waits, '
      'changed or not (S04-19 AC4 widened)', () {
    // Changed on 2026-12-05 by S05-19 (D42): "the form is told" (an
    // `onBusy` count of 1, then 2) is now the session's "Saving…", shown
    // once while it shows.
    testWidgets('S04-25 AC6: an unchanged form is registered from the Save '
        'tap until the save ends; the registry is refused with no dialog '
        'and the form says "Saving…"; once saved, it isn\'t registered', (
      tester,
    ) async {
      final waits = Completer<void>();
      final harness = _Harness(saveWaits: waits);
      await harness.pump(tester);
      expect(harness.guards.hasChanges, isFalse);
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(harness.guards.count, 1);

      expect(await harness.guards.mayReplaceStack(), isFalse);
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(savingShown, findsOneWidget);
      expect(formOpen, findsOneWidget);
      await systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(formOpen, findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);

      waits.complete();
      await tester.pumpAndSettle();
      expect(formOpen, findsNothing);
      expect(saved, ['Feeder 4 (Feeder)']);
      expect(harness.guards.hasChanges, isFalse);
    });

    testWidgets('S04-25 AC6: after a save that fails, the form is '
        'registered again only while it has a change', (tester) async {
      final waits = Completer<void>();
      final harness = _Harness(saveWaits: waits);
      await harness.pump(tester);
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(harness.guards.count, 1);

      waits.completeError(StateError('refused'));
      await tester.pumpAndSettle();
      expect(formOpen, findsOneWidget);
      expect(saved, isEmpty);
      expect(harness.guards.hasChanges, isFalse);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      expect(harness.guards.count, 1);
      await tester.enterText(nameField, 'Feeder 4');
      await tester.pump();
      expect(harness.guards.hasChanges, isFalse);
      expect(await harness.guards.mayReplaceStack(), isTrue);
    });
  });

  group('S04-19 AC7: the dialog at 320 dp with 2.0x text', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('S04-19 AC7: nothing overflows, and it meets the tap-target '
          'and contrast guidelines (${mode.name})', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final handle = tester.ensureSemantics();
        await _Harness().pump(tester, mode: mode);
        await tester.enterText(nameField, 'Feeder 5');
        await tester.pump();
        await systemBack(tester);
        expect(discardChangesDialog, findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(
          MediaQuery.textScalerOf(tester.element(discardChangesDialog))
              .scale(10),
          20,
        );
        for (final text in [
          DiscardTexts.title,
          DiscardTexts.text,
          DiscardTexts.keepEditing,
          DiscardTexts.discard,
        ]) {
          final box = tester.getRect(find.text(text));
          expect(box.left, greaterThanOrEqualTo(0), reason: text);
          expect(box.right, lessThanOrEqualTo(320), reason: text);
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });
}
