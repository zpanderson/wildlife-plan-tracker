// S05-19 (D42): one owner for a form's save and leave. `FormSession` holds
// a guarded form's life (editing, asking, checking, writing, discarding,
// closed); `DiscardGuard` and the registry (`FormGuards`) read it. Tested
// on a generic form of its own, opened by go_router as the app's forms
// are, with the app's `openNotificationRoute` for tapped reminders.
//
// 2026-12-05, D05-1 and QA Sprint 5 round 1's observation 6: a form that
// closes after a wait closes itself until its route has gone
// (`leaveAfterFrame`), and each form disposes its session.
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
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

import '../../support/discard_helpers.dart';

/// What the forms did, in order: `ask <name>`, `discard <name>`,
/// `write <name>`.
final log = <String>[];

/// "Add to the map?": the generic form's question between its check and
/// its write (S05-19 AC7), shown in the form, not as a dialog, so Back
/// reaches the form while it shows.
const _boxText = 'Add to the map?';

/// A guarded form named [name]: a text field and a kind chosen with
/// `setState`. Its discard is logged and throws while [discardThrows];
/// Save asks [_boxText] first when [confirms], and its write waits for
/// [writeWaits] when given.
class _Form extends StatefulWidget {
  const _Form(
    this.name, {
    this.discardThrows = false,
    this.confirms = false,
    this.writeWaits,
    this.discardWaits,
    this.leavesAfterFrame = false,
  });

  final String name;
  final bool discardThrows;
  final bool confirms;
  final Completer<void>? writeWaits;
  final Completer<void>? discardWaits;

  /// Saved, the form pops after the next frame, as the entry form does
  /// (D05-1); else at once.
  final bool leavesAfterFrame;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final text = TextEditingController(text: '${widget.name} 1');
  var kind = 'Feeder';
  Completer<bool>? box;
  var builds = 0;

  late final session = FormSession(
    inputs: () => [text, kind],
    ask: () {
      log.add('ask ${widget.name}');
      return askDiscardChanges(context);
    },
    discard: () async {
      log.add('discard ${widget.name}');
      await widget.discardWaits?.future;
      if (widget.discardThrows) throw StateError('${widget.name}: not deleted');
    },
  );

  @override
  void dispose() {
    session.dispose();
    text.dispose();
    super.dispose();
  }

  Future<bool> _confirm() {
    final answer = Completer<bool>();
    setState(() => box = answer);
    return answer.future;
  }

  void _answer(bool yes) {
    box?.complete(yes);
    setState(() => box = null);
  }

  Future<void> save() => session.save(
    confirm: widget.confirms ? _confirm : null,
    write: () async {
      await widget.writeWaits?.future;
      log.add('write ${widget.name}');
    },
    refused: 'Not saved',
    done: (_) async {
      final navigator = Navigator.of(context);
      if (widget.leavesAfterFrame) {
        await session.leaveAfterFrame(navigator.pop);
        return;
      }
      session.leave();
      navigator.pop();
    },
  );

  @override
  Widget build(BuildContext context) {
    builds++;
    return DiscardGuard(
      session: session,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Form ${widget.name}'),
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
        body: ListView(
          children: [
            TextField(key: ValueKey('field-${widget.name}'), controller: text),
            for (final choice in ['Feeder', 'Blind'])
              ChoiceChip(
                label: Text(choice),
                selected: kind == choice,
                onSelected: (_) => setState(() => kind = choice),
              ),
            if (box != null)
              Card(
                child: Column(
                  children: [
                    const Text(_boxText),
                    TextButton(
                      onPressed: () => _answer(false),
                      child: const Text('Not now'),
                    ),
                    TextButton(
                      onPressed: () => _answer(true),
                      child: const Text('Add'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A registry that counts its registrations (S05-19 AC5).
class _CountingGuards extends FormGuards {
  var registers = 0;
  var unregisters = 0;

  @override
  void register(Object owner, FormGuard guard) {
    registers++;
    super.register(owner, guard);
  }

  @override
  void unregister(Object owner) {
    unregisters++;
    super.unregister(owner);
  }
}

/// The app: Home (`/home`), a page pushed by a reminder (`/other`), and
/// the forms, each pushed by [open].
class _Harness {
  _Harness({FormGuards? guards})
    : container = ProviderContainer(
        overrides: [
          if (guards != null) formGuardsProvider.overrideWithValue(guards),
        ],
      );

  final ProviderContainer container;
  final forms = <String, _Form>{};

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
        builder: (_, _) =>
            Scaffold(appBar: AppBar(title: const Text('Other page'))),
      ),
      GoRoute(
        path: '/form/:name',
        builder: (_, state) => forms[state.pathParameters['name']]!,
      ),
    ],
  );

  Future<void> pump(WidgetTester tester) async {
    log.clear();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Pushes [form] over what shows; with [change], types in its field.
  Future<_FormState> open(
    WidgetTester tester,
    _Form form, {
    bool change = true,
  }) async {
    forms[form.name] = form;
    unawaited(router.push<void>('/form/${form.name}'));
    await tester.pumpAndSettle();
    if (change) {
      await tester.enterText(
        find.byKey(ValueKey('field-${form.name}')),
        '${form.name} 2',
      );
      await tester.pump();
    }
    return stateOf(tester, form.name);
  }

  _FormState stateOf(WidgetTester tester, String name) =>
      tester.state<_FormState>(
        find.byWidgetPredicate(
          (widget) => widget is _Form && widget.name == name,
          skipOffstage: false,
        ),
      );

  /// A tapped reminder for [route], as the app opens it.
  Future<void> remind(String route) =>
      openNotificationRoute(router, route, guards: guards);
}

Finder formShown(String name) => find.text('Form $name');
Finder get savingShown => find.text(DiscardTexts.saving);

/// Runs [body] with each error the app reports (`FlutterError.reportError`)
/// collected, and returns them.
Future<List<Object>> reportedWhile(Future<void> Function() body) async {
  final reported = <Object>[];
  final before = FlutterError.onError;
  FlutterError.onError = (details) => reported.add(details.exception);
  try {
    await body();
  } finally {
    FlutterError.onError = before;
  }
  return reported;
}

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> tapDiscard(WidgetTester tester) async {
  await tester.tap(dialogButton(DiscardTexts.discard));
  await tester.pumpAndSettle();
}

void main() {
  group('S05-19 AC1: one session in each form', () {
    const forms = [
      'lib/features/log/entry_form_screen.dart',
      'lib/features/map/feature_form_screen.dart',
      'lib/features/properties/property_form_screen.dart',
      'lib/features/schedule/chore_editor.dart',
      'lib/features/import/practice_editor_screen.dart',
    ];

    for (final path in forms) {
      test('S05-19 AC1: $path holds one session and gives it to its guard; '
          'no _saving, _closing or _discarding, no SavingNotice', () {
        final source = File(path).readAsStringSync();
        expect(
          RegExp(r'FormSession\(').allMatches(source),
          hasLength(1),
          reason: 'one session',
        );
        expect(source, contains('DiscardGuard('));
        expect(source, contains('session: _session'));
        for (final gone in [
          RegExp(r'\b_saving\b'),
          RegExp(r'\b_closing\b'),
          RegExp(r'\b_discarding\b'),
          RegExp(r'\bSavingNotice\b'),
          RegExp(r'\b_savingNoticeShown\b'),
          RegExp(r'\bvoid _savingNotice\('),
          RegExp(r'\bonKept\b'),
          RegExp(r'\bkeptAfterDiscard\b'),
        ]) {
          expect(gone.hasMatch(source), isFalse, reason: gone.pattern);
        }
      });
    }

    test(
      "S05-19 AC1: the entry form's own words stay, said by its session",
      () {
        final source = File(forms.first).readAsStringSync();
        expect(source, contains('savingText: EntryTexts.savingWait'));
      },
    );

    test('S05-19 AC1: DiscardGuard takes the session; busy, leaving, onBusy '
        'and onKept are gone', () {
      final source = File('lib/core/widgets/discard_guard.dart')
          .readAsStringSync();
      expect(source, contains('required this.session'));
      for (final gone in ['busy', 'leaving', 'onBusy', 'onKept', 'inputs']) {
        expect(source, isNot(contains('this.$gone')), reason: gone);
      }
      for (final path in [
        'lib/core/widgets/photo_list.dart',
        'lib/core/widgets/document_list.dart',
      ]) {
        expect(
          File(path).readAsStringSync(),
          isNot(contains('keptAfterDiscard')),
          reason: path,
        );
      }
    });
  });

  group('S05-19 AC6: inputs given once', () {
    test('S05-19 AC6: a text controller given to the session is in its '
        'snapshot and listened to; one left out changes nothing', () {
      final given = TextEditingController(text: 'Feeder 4');
      final left = TextEditingController(text: 'not given');
      addTearDown(given.dispose);
      addTearDown(left.dispose);
      final session = FormSession(inputs: () => [given]);
      var notified = 0;
      session
        ..addListener(() => notified++)
        ..start();
      expect(session.isChanged, isFalse);

      given.text = 'Feeder 5';
      expect(session.isChanged, isTrue);
      expect(notified, 1, reason: 'listened to, with nothing else listed');
      given.text = 'Feeder 4';
      expect(session.isChanged, isFalse);
      expect(notified, 2);

      left.text = 'typed';
      expect(session.isChanged, isFalse);
      expect(notified, 2, reason: 'an input left out is forgotten');
    });

    test('S05-19 AC6: a value notifier stands for its value, and a '
        'FormInput adds what to listen to for a value of its own', () {
      final flag = ValueNotifier(false);
      final items = ValueNotifier<List<String>>(['a']);
      final photos = ValueNotifier(0);
      addTearDown(flag.dispose);
      addTearDown(items.dispose);
      addTearDown(photos.dispose);
      var count = 0;
      final session = FormSession(
        inputs: () => [
          flag,
          FormInput([for (var i = 0; i < count; i++) i], listenables: [photos]),
        ],
      );
      var notified = 0;
      session
        ..addListener(() => notified++)
        ..start();
      flag.value = true;
      expect((session.isChanged, notified), (true, 1));
      flag.value = false;
      expect((session.isChanged, notified), (false, 2));
      count = 1;
      photos.value++;
      expect((session.isChanged, notified), (true, 3));
    });
  });

  group('S05-19 AC3: a discard that throws never stops a navigation', () {
    testWidgets('S05-19 AC3: a Home reminder over three changed forms, each '
        'answered "Discard": the middle form\'s discard throws, the others\' '
        'still run, Home opens, and the error is reported once', (
      tester,
    ) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, const _Form('lower'));
      await h.open(tester, const _Form('middle', discardThrows: true));
      await h.open(tester, const _Form('upper'));
      expect(h.guards.count, 3);

      final reported = await reportedWhile(() async {
        unawaited(h.remind(AppRoutes.home));
        await tester.pumpAndSettle();
        for (var i = 0; i < 3; i++) {
          expect(discardChangesDialog, findsOneWidget);
          await tapDiscard(tester);
        }
        await tester.pumpAndSettle();
      });
      expect(log, [
        'ask upper',
        'ask middle',
        'ask lower',
        'discard upper',
        'discard middle',
        'discard lower',
      ]);
      expect(reported, [isA<StateError>()]);
      expect(find.text('Home'), findsOneWidget);
      for (final name in ['lower', 'middle', 'upper']) {
        expect(formShown(name), findsNothing, reason: name);
      }
      expect(h.guards.hasChanges, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets("S05-19 AC3 (observation 136): Back's own \"Discard\" on a "
        'form whose discard throws still closes the form, and the error is '
        'reported once', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, const _Form('only', discardThrows: true));
      final reported = await reportedWhile(() async {
        await systemBack(tester);
        await tapDiscard(tester);
      });
      expect(reported, [isA<StateError>()]);
      expect(log, ['ask only', 'discard only']);
      expect(formShown('only'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(h.guards.hasChanges, isFalse);
    });

    testWidgets('S05-19 AC3: a Back that shared the reminder\'s question, on '
        'a form whose discard throws: the navigation goes on and replaces '
        'the form; the discard ran once, its error reported once', (
      tester,
    ) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, const _Form('only', discardThrows: true));
      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      final reported = await reportedWhile(() async {
        unawaited(h.remind(AppRoutes.home));
        await tester.pumpAndSettle();
        expect(discardChangesDialog, findsOneWidget, reason: 'one dialog');
        await tapDiscard(tester);
      });
      expect(reported, [isA<StateError>()]);
      expect(log, ['ask only', 'discard only']);
      expect(formShown('only'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('S05-19 AC3: once its discard ran a form is never kept: the '
        'registry tells no form "kept" after every answer was "Discard", '
        'whatever a discard does', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      final kept = <String>[];
      final under = Object();
      h.guards.register(
        under,
        FormGuard(
          ask: () async => true,
          discard: () async => throw StateError('under'),
          kept: () => kept.add('under'),
        ),
      );
      await h.open(tester, const _Form('only'));
      final reported = await reportedWhile(() async {
        final answer = h.guards.mayReplaceStack();
        await tester.pumpAndSettle();
        await tapDiscard(tester);
        expect(await answer, isTrue);
      });
      expect(reported, [isA<StateError>()]);
      expect(kept, isEmpty);
      expect(log, ['ask only', 'discard only']);
      expect(h.stateOf(tester, 'only').session.phase, FormPhase.discarding);
      h.guards.unregister(under);
    });
  });

  group('S05-19 AC4: whether a Save runs is a pure query', () {
    testWidgets('S05-19 AC4: a form whose Save writes: asked whether a Save '
        'runs, nothing shows however often; a navigation dropped for it '
        'shows "Saving…" once; its question is never called', (tester) async {
      final writes = Completer<void>();
      final h = _Harness();
      await h.pump(tester);
      final form = await h.open(tester, _Form('only', writeWaits: writes));
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(form.session.phase, FormPhase.writing);

      for (var i = 0; i < 5; i++) {
        expect(h.guards.isSaving, isTrue);
        expect(h.guards.mayPush, isFalse);
        expect(h.guards.hasChanges, isTrue);
      }
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      // A pushed reminder, twice, and a Home reminder: each dropped.
      await h.remind('/other');
      await tester.pump();
      expect(savingShown, findsOneWidget);
      await h.remind('/other');
      await tester.pump();
      expect(await h.guards.mayReplaceStack(), isFalse);
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget, reason: 'once');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Other page'), findsNothing);
      expect(log, isEmpty, reason: 'no question');

      writes.complete();
      await tester.pumpAndSettle();
      expect(log, ['write only']);
      expect(formShown('only'), findsNothing);
      expect(h.guards.isSaving, isFalse);
    });
  });

  group('S05-19 AC5: registration follows the session', () {
    testWidgets('S05-19 AC5: a controller set in code, with no rebuild, '
        'registers the form; rebuilds of the form make no registry call', (
      tester,
    ) async {
      final guards = _CountingGuards();
      final h = _Harness(guards: guards);
      await h.pump(tester);
      final form = await h.open(tester, const _Form('only'), change: false);
      expect((guards.registers, guards.unregisters), (1, 0));
      expect(guards.isRegistered(form.session), isFalse, reason: 'unchanged');

      final builds = form.builds;
      form.text.text = 'set in code';
      expect(form.builds, builds, reason: 'no rebuild');
      expect(guards.isRegistered(form.session), isTrue);
      expect(guards.count, 1);
      await tester.pump();

      // Rebuilds: the kind chosen and chosen back, and setState alone.
      await tester.tap(find.text('Blind'));
      await tester.pump();
      await tester.tap(find.text('Feeder'));
      await tester.pump();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Blind'));
        await tester.pump();
        await tester.tap(find.text('Feeder'));
        await tester.pump();
      }
      expect(form.builds, greaterThanOrEqualTo(builds + 6));
      expect((guards.registers, guards.unregisters), (1, 0));

      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      await tapDiscard(tester);
      expect(formShown('only'), findsNothing);
      expect((guards.registers, guards.unregisters), (1, 1));
    });

    testWidgets('S05-19 AC5 (review section 8): the lower of two changed '
        'forms changes after the upper; a tapped Home reminder asks the top '
        'form first', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      final lower = await h.open(tester, const _Form('lower'), change: false);
      await h.open(tester, const _Form('upper'));
      // Under the upper form, as photos arrive for Log work under a pushed
      // "Log work".
      lower.text.text = 'lower 2';
      await tester.pump();
      expect(h.guards.count, 2);

      final answer = h.remind(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(log, ['ask upper']);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      await answer;
      expect(log, ['ask upper']);
      expect(formShown('upper'), findsOneWidget);
    });
  });

  group("S05-19 AC7: a question between Save's check and its write", () {
    Future<(_Harness, _FormState)> boxShowing(WidgetTester tester) async {
      final h = _Harness();
      await h.pump(tester);
      final form = await h.open(tester, const _Form('only', confirms: true));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text(_boxText), findsOneWidget);
      return (h, form);
    }

    testWidgets("S05-19 AC7: while the question's box shows the form isn't "
        'busy: Back asks "Discard changes?"; "Keep editing" leaves the box; '
        '"Discard" closes the form and nothing is written', (tester) async {
      final (h, form) = await boxShowing(tester);
      expect(form.session.phase, FormPhase.asking);
      expect(form.session.busy, isFalse);
      expect(h.guards.isSaving, isFalse);
      expect(h.guards.mayPush, isTrue);

      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      expect(savingShown, findsNothing);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      expect(find.text(_boxText), findsOneWidget);
      expect(form.session.phase, FormPhase.asking);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapDiscard(tester);
      expect(formShown('only'), findsNothing);
      expect(log, ['ask only', 'ask only', 'discard only']);
    });

    testWidgets("S05-19 AC7: while the box shows, a pushed reminder isn't "
        'dropped; back on the form, "Add" writes', (tester) async {
      final (h, _) = await boxShowing(tester);
      unawaited(h.remind('/other'));
      await tester.pumpAndSettle();
      expect(find.text('Other page'), findsOneWidget);
      expect(savingShown, findsNothing);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(find.text(_boxText), findsOneWidget);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(log, ['write only']);
      expect(formShown('only'), findsNothing);
    });

    testWidgets('S05-19 AC7: while the box shows, a Home reminder asks '
        '"Discard changes?"; after "Discard" Home opens and nothing is '
        'written', (tester) async {
      final (h, form) = await boxShowing(tester);
      unawaited(h.remind(AppRoutes.home));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tapDiscard(tester);
      expect(find.text('Home'), findsOneWidget);
      expect(formShown('only'), findsNothing);
      // The box answered late (as a dialog closed by the navigation would)
      // writes nothing either.
      form.box?.complete(true);
      await tester.pumpAndSettle();
      expect(log, ['ask only', 'discard only']);
    });

    testWidgets('S05-19 AC7: "Not now" ends the save with nothing written; '
        'the form stays, changed', (tester) async {
      final (h, form) = await boxShowing(tester);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(form.session.phase, FormPhase.editing);
      expect(log, isEmpty);
      expect(h.guards.count, 1);
    });
  });

  group('S05-19 AC10 (observation 134): a second Back while the first goes '
      'on', () {
    testWidgets('S05-19 AC10: Back shared a reminder\'s question and the '
        'navigation was dropped by a lower form\'s "Keep editing": a second '
        'Back, before and after the drop, asks nothing; the first closes '
        'the form once', (tester) async {
      final discardWaits = Completer<void>();
      final h = _Harness();
      await h.pump(tester);
      unawaited(h.router.push<void>('/other'));
      await tester.pumpAndSettle();
      // A lower form that answers when the test says.
      final lowerAnswer = Completer<bool>();
      final under = Object();
      h.guards.register(under, FormGuard(ask: () => lowerAnswer.future));
      await h.open(tester, _Form('only', discardWaits: discardWaits));

      await systemBack(tester);
      final answer = h.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tapDiscard(tester);
      expect(log, ['ask only']);

      // A second Back while the lower form is asked.
      await systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(log, ['ask only']);

      lowerAnswer.complete(false);
      expect(await answer, isFalse);
      await tester.pump();
      expect(log, ['ask only', 'discard only']);
      // A second Back while the first one's discard runs.
      await systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(formShown('only'), findsOneWidget);

      discardWaits.complete();
      await tester.pumpAndSettle();
      expect(formShown('only'), findsNothing);
      expect(find.text('Other page'), findsOneWidget, reason: 'closed once');
      expect(log, ['ask only', 'discard only']);
      h.guards.unregister(under);
    });
  });

  group('D04-12 with a discard (S05-19)', () {
    testWidgets('D04-12: when every discard succeeds, a Back that shared the '
        'question waits for the navigation, which replaces the form; its '
        'discard runs once', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, const _Form('only'));
      await systemBack(tester);
      final answer = h.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tapDiscard(tester);
      expect(await answer, isTrue);
      await tester.pumpAndSettle();
      expect(formShown('only'), findsOneWidget, reason: "Back didn't pop it");
      expect(log, ['ask only', 'discard only']);
      h.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(formShown('only'), findsNothing);
      expect(log, ['ask only', 'discard only']);
    });
  });

  group('D05-1: a form that closes after a wait closes itself until its '
      'route has gone', () {
    /// Opens a changed form with a held write, taps Save, lets the write
    /// land and the form leave with no frame pumped: its pop waits for the
    /// next frame.
    Future<_FormState> savedNotYetPopped(
      WidgetTester tester,
      _Harness h,
    ) async {
      final writeWaits = Completer<void>();
      final form = await h.open(
        tester,
        _Form('only', writeWaits: writeWaits, leavesAfterFrame: true),
      );
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(h.guards.isSaving, isTrue);
      writeWaits.complete();
      for (var i = 0; i < 10 && h.guards.isSaving; i++) {
        await tester.idle();
      }
      expect(log, ['write only']);
      expect(form.session.phase, FormPhase.closed);
      expect(formShown('only'), findsOneWidget, reason: 'not popped yet');
      return form;
    }

    testWidgets('D05-1: saved, and left before the frame that pops it: the '
        'form isn\'t counted or saving, but a pushed reminder is dropped '
        'with no message; the form closes and Home shows', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await savedNotYetPopped(tester, h);
      expect(h.guards.isSaving, isFalse);
      expect(h.guards.count, 0);
      expect(h.guards.mayPush, isFalse, reason: 'it closes itself');

      unawaited(h.remind('/other'));
      await tester.pumpAndSettle();
      expect(savingShown, findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.text('Other page'), findsNothing, reason: 'dropped');
      expect(formShown('only'), findsNothing, reason: 'the form closed');
      expect(find.text('Home'), findsOneWidget);
      expect(h.guards.mayPush, isTrue);
    });

    testWidgets('D05-1: once the pop has run, while the route animates out, '
        'a pushed reminder goes on', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await savedNotYetPopped(tester, h);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(h.guards.mayPush, isTrue);

      unawaited(h.remind('/other'));
      await tester.pumpAndSettle();
      expect(find.text('Other page'), findsOneWidget);
      expect(formShown('only'), findsNothing);
    });

    testWidgets('D05-1: a Home reminder in that frame goes on, and the '
        "form's pop then doesn't run: Home stays, nothing throws", (
      tester,
    ) async {
      final h = _Harness();
      await h.pump(tester);
      unawaited(h.router.push<void>('/other'));
      await tester.pumpAndSettle();
      await savedNotYetPopped(tester, h);

      unawaited(h.remind(AppRoutes.home));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(formShown('only'), findsNothing);
      expect(find.text('Other page'), findsNothing);
      expect(find.text('Home'), findsOneWidget, reason: 'not popped');
    });

    testWidgets('D05-1: after Back\'s "Discard", until the frame that pops '
        'the form, a pushed reminder is dropped with no message; the form '
        'closes once', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      final form = await h.open(tester, const _Form('only'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton(DiscardTexts.discard));
      for (var i = 0; i < 10 && h.guards.count > 0; i++) {
        await tester.idle();
      }
      expect(log, ['ask only', 'discard only']);
      expect(form.session.phase, FormPhase.closed);
      expect(formShown('only'), findsOneWidget, reason: 'not popped yet');
      expect(h.guards.mayPush, isFalse);

      unawaited(h.remind('/other'));
      await tester.pumpAndSettle();
      expect(savingShown, findsNothing);
      expect(find.text('Other page'), findsNothing, reason: 'dropped');
      expect(formShown('only'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });

    test('D05-1: no form waits for a frame itself after it has left: each '
        "closes after a wait through its session's leaveAfterFrame", () {
      for (final path in [
        'lib/features/log/entry_form_screen.dart',
        'lib/features/map/feature_form_screen.dart',
        'lib/features/properties/property_form_screen.dart',
        'lib/features/schedule/chore_editor.dart',
        'lib/features/import/practice_editor_screen.dart',
      ]) {
        final source = File(path).readAsStringSync();
        expect(source, isNot(contains('endOfFrame')), reason: path);
        // `leave()` is followed by the pop or `go`, with no wait between.
        for (final match in RegExp(
          r'_session\.leave\(\);\s*(?://[^\n]*\s*)*(\S[^\n]*)',
        ).allMatches(source)) {
          expect(match.group(1), isNot(startsWith('await')), reason: path);
        }
      }
    });
  });

  group('Observation 6 (QA Sprint 5 round 1): each form disposes its '
      'session', () {
    test('Observation 6: the five forms dispose their session', () {
      for (final path in [
        'lib/features/log/entry_form_screen.dart',
        'lib/features/map/feature_form_screen.dart',
        'lib/features/properties/property_form_screen.dart',
        'lib/features/schedule/chore_editor.dart',
        'lib/features/import/practice_editor_screen.dart',
      ]) {
        final source = File(path).readAsStringSync();
        expect(source, contains('_session.dispose();'), reason: path);
      }
    });

    testWidgets('Observation 6: a form closed while its Save writes, its '
        'session disposed: the write landing afterwards throws nothing', (
      tester,
    ) async {
      final writeWaits = Completer<void>();
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, _Form('only', writeWaits: writeWaits));
      await tester.tap(find.text('Save'));
      await tester.pump();
      // The stack is replaced under the busy form (as a cold start would).
      h.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(formShown('only'), findsNothing);
      writeWaits.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(log, ['write only']);
    });
  });
}
