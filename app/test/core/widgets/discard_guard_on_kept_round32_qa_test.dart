// QA round 32 (v0.4.0): D04-19's `DiscardGuard.onKept` and the one-frame
// wait of a Back that shared a tapped reminder's question, on test forms.
// The developer's discard_guard_on_kept_test.dart covers when onKept is
// told; these add the form gone before it would be told, a Back whose form
// goes during the frame it waits for, "Keep editing" under a shared
// question, a second Back during that frame, and an onKept that throws.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

import '../../support/discard_helpers.dart';

/// A form named [name] that logs its discard and its onKept. Like the Log
/// work form, its discard sets its own "discarding" (busy), which onKept
/// clears. With [keptThrows], its onKept throws after logging.
class _Form extends StatefulWidget {
  const _Form(this.name, this.log, {this.keptThrows = false});

  final String name;
  final List<String> log;
  final bool keptThrows;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _text = TextEditingController(text: '${widget.name} 1');
  var _discarding = false;

  @override
  void dispose() {
    widget.log.add('disposed ${widget.name}');
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DiscardGuard(
    inputs: () => [_text.text],
    listenable: _text,
    busy: _discarding,
    discard: () async {
      widget.log.add('discard ${widget.name}');
      setState(() => _discarding = true);
    },
    onKept: () {
      widget.log.add('kept ${widget.name}');
      if (widget.keptThrows) throw StateError('onKept ${widget.name}');
      setState(() => _discarding = false);
    },
    child: Scaffold(
      appBar: AppBar(title: Text('Form ${widget.name}')),
      body: TextField(key: ValueKey('field-${widget.name}'), controller: _text),
    ),
  );
}

Finder _form(String name) => find.text('Form $name');

class _Harness {
  final container = ProviderContainer();
  final navigator = GlobalKey<NavigatorState>();
  final log = <String>[];

  FormGuards get guards => container.read(formGuardsProvider);

  Future<void> pump(WidgetTester tester) async {
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navigator,
          home: const Scaffold(body: Text('Start')),
        ),
      ),
    );
  }

  /// A guard registered now: it answers [answer] (true: "Discard"); its
  /// discard waits for [gate] (if any), then throws ([throws]) or not.
  Object under({
    bool answer = true,
    bool throws = true,
    Completer<void>? gate,
  }) {
    final owner = Object();
    guards.register(
      owner,
      FormGuard(
        ask: () async {
          log.add('ask under');
          return answer;
        },
        discard: () async {
          log.add('discard under');
          if (gate != null) await gate.future;
          if (throws) throw StateError('under');
        },
        kept: () => log.add('kept under'),
      ),
    );
    return owner;
  }

  /// Opens form [name] over what shows, and changes its text.
  Future<void> open(
    WidgetTester tester,
    String name, {
    bool keptThrows = false,
  }) async {
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => _Form(name, log, keptThrows: keptThrows),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ValueKey('field-$name')), '$name 2');
    await tester.pump();
  }
}

void main() {
  group('QA round 32: DiscardGuard.onKept and the shared Back', () {
    testWidgets('QA D04-19: a form gone while the discard under it waits is '
        'never told onKept, and nothing throws; the guard under it is still '
        'told kept', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      final gate = Completer<void>();
      h.under(gate: gate);
      await h.open(tester, 'top');

      Object? error;
      final asked = h.guards.mayReplaceStack().then<void>(
        (_) {},
        onError: (Object e) => error = e,
      );
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(h.log, ['ask under', 'discard top', 'discard under']);

      // The form goes (its route removed) before the discard under it ends.
      h.navigator.currentState!.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
      expect(_form('top'), findsNothing);
      expect(h.log.last, 'disposed top');

      gate.complete();
      await tester.pumpAndSettle();
      await asked;
      expect(error, isA<StateError>());
      expect(h.log, [
        'ask under',
        'discard top',
        'discard under',
        'disposed top',
        'kept under',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA D04-19: a Back that shared the question, when the form '
        'goes during the frame it waits for after onKept, does nothing more: '
        'no second discard, nothing popped, no exception', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      final gate = Completer<void>();
      h.under(gate: gate);
      await h.open(tester, 'top');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);

      Object? error;
      final asked = h.guards.mayReplaceStack().then<void>(
        (_) {},
        onError: (Object e) => error = e,
      );
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(h.log, ['ask under', 'discard top', 'discard under']);

      // The throw tells the form kept, and Back waits for the end of the
      // next frame; that frame removes the whole app, the form with it.
      gate.complete();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await asked;
      expect(error, isA<StateError>());
      expect(h.log, [
        'ask under',
        'discard top',
        'discard under',
        'kept top',
        'kept under',
        'disposed top',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA D04-19: a Back that shared the question, with "Keep '
        'editing" under it: no discard ran, so onKept isn\'t told; Back goes '
        'on after one frame, discards once and closes the form', (
      tester,
    ) async {
      final h = _Harness();
      await h.pump(tester);
      h.under(answer: false);
      await h.open(tester, 'top');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);

      final asked = h.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      // The answer reaches Back only through the registry's kept: before
      // the next frame, nothing is discarded and the form stays.
      expect(await asked, isFalse);
      expect(h.log, ['ask under', 'kept under']);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(h.log, ['ask under', 'kept under', 'discard top', 'disposed top']);
      expect(_form('top'), findsNothing);
      expect(find.text('Start'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA observation 134 (as built): a second Back in the frame a '
        'shared Back waits for asks "Discard changes?" again; the first '
        'Back then discards and its close pops that question instead of the '
        'form, which stays, discarded, until a third Back closes it at once', (
      tester,
    ) async {
      final h = _Harness();
      await h.pump(tester);
      h.under(answer: false);
      await h.open(tester, 'top');
      await tester.pageBack();
      await tester.pumpAndSettle();
      final asked = h.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      expect(await asked, isFalse);

      // A second system back before the frame the first Back waits for.
      await tester.binding.handlePopRoute();
      expect(h.log, ['ask under', 'kept under'], reason: 'nothing discarded');
      await tester.pump();
      // The first Back went on and discarded; the second's question opened
      // (the first question is still closing).
      expect(h.log, ['ask under', 'kept under', 'discard top']);
      expect(discardChangesDialog, findsNWidgets(2));
      await tester.pumpAndSettle();
      // The first Back's close popped the second question, not the form.
      expect(discardChangesDialog, findsNothing);
      expect(_form('top'), findsOneWidget);
      expect(find.text('Start'), findsNothing);
      expect(h.log, ['ask under', 'kept under', 'discard top']);

      // Back now closes it at once: no question, no second discard.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(_form('top'), findsNothing);
      expect(find.text('Start'), findsOneWidget);
      expect(h.log, ['ask under', 'kept under', 'discard top', 'disposed top']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA observation 135 (as built): an onKept that throws ends '
        'the registry\'s "kept" round: its error replaces the discard\'s, and '
        'the forms asked after it aren\'t told kept (no onKept in the app '
        'throws)', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      h.under();
      await h.open(tester, 'top', keptThrows: true);
      Object? error;
      final asked = h.guards.mayReplaceStack().then<void>(
        (_) {},
        onError: (Object e) => error = e,
      );
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      await asked;
      expect(error, isA<StateError>());
      expect((error! as StateError).message, 'onKept top');
      expect(h.log, ['ask under', 'discard top', 'discard under', 'kept top']);
      expect(tester.takeException(), isNull);
    });
  });
}
