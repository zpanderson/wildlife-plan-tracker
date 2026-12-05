// D04-19 (S04-35 AC13): `DiscardGuard.onKept`. When a tapped reminder's
// navigation ran the form's `discard` and was then dropped (a form under
// it whose own discard threw), the guard tells the form, so the form can
// undo what its discard set (the Log work form's own "discarding", Add
// property's stopped lookups). It isn't told when its discard never ran, or
// after Back's own "Discard".
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

import '../../support/discard_helpers.dart';

/// A form named [name] that logs its discard and its `onKept`, and whose
/// discard throws while [throwsLeft] is above 0 (counting down). Like the
/// Log work form, its discard sets its own "discarding", which disables
/// its Save until `onKept` clears it.
class _Form extends StatefulWidget {
  const _Form(this.name, this.log, {this.throwsLeft = 0});

  final String name;
  final List<String> log;
  final int throwsLeft;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _text = TextEditingController(text: '${widget.name} 1');
  late var _throwsLeft = widget.throwsLeft;
  var _discarding = false;

  @override
  void dispose() {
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
      if (_throwsLeft > 0) {
        _throwsLeft--;
        throw StateError('${widget.name}: a file not deleted');
      }
    },
    onKept: () {
      widget.log.add('kept ${widget.name}');
      setState(() => _discarding = false);
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text('Form ${widget.name}'),
        actions: [
          TextButton(
            key: ValueKey('save-${widget.name}'),
            onPressed: _discarding ? null : () {},
            child: const Text('Save'),
          ),
        ],
      ),
      body: TextField(key: ValueKey('field-${widget.name}'), controller: _text),
    ),
  );
}

Finder _form(String name) => find.text('Form $name');
Finder _field(String name) => find.byKey(ValueKey('field-$name'));

bool _saveEnabled(WidgetTester tester, String name) =>
    tester.widget<TextButton>(find.byKey(ValueKey('save-$name'))).onPressed !=
    null;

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

  /// A guard registered now, which answers "Discard" and whose discard
  /// waits for [gate] (if any), then throws ([throws]) or not.
  Object under({bool throws = true, Completer<void>? gate}) {
    final owner = Object();
    guards.register(
      owner,
      FormGuard(
        ask: () async => true,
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
    int throwsLeft = 0,
  }) async {
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => _Form(name, log, throwsLeft: throwsLeft),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(_field(name), '$name 2');
    await tester.pump();
  }

  /// Asks the registry as a tapped Home reminder does, answers "Discard"
  /// to each question, and expects its error.
  Future<void> discardThrowing(WidgetTester tester, {int questions = 1}) async {
    final failed = expectLater(guards.mayReplaceStack(), throwsStateError);
    for (var i = 0; i < questions; i++) {
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
    }
    await tester.pumpAndSettle();
    await failed;
    await tester.pumpAndSettle();
  }
}

void main() {
  group('D04-19: DiscardGuard.onKept', () {
    testWidgets('D04-19: the form discarded before a guard whose discard '
        'throws is told onKept once, after its discard: its Save is enabled '
        'and Back asks "Discard changes?" again', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      final under = h.under();
      await h.open(tester, 'top');
      expect(h.guards.count, 2);

      await h.discardThrowing(tester);
      expect(h.log, ['discard top', 'discard under', 'kept top', 'kept under']);
      expect(_form('top'), findsOneWidget);
      expect(_saveEnabled(tester, 'top'), isTrue);
      h.guards.unregister(under);
      expect(h.guards.count, 1, reason: 'registered again: it has a change');

      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(_form('top'), findsNothing);
      expect(h.log.where((e) => e == 'kept top'), hasLength(1));
    });

    testWidgets('D04-19: a form whose own discard throws is told onKept too '
        '(its discard ran, partly)', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'only', throwsLeft: 1);

      await h.discardThrowing(tester);
      expect(h.log, ['discard only', 'kept only']);
      expect(_saveEnabled(tester, 'only'), isTrue);
      expect(h.guards.count, 1);
    });

    testWidgets('D04-19: a form under the one whose discard throws is never '
        'discarded, so it isn\'t told onKept', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'lower');
      await h.open(tester, 'upper', throwsLeft: 1);

      await h.discardThrowing(tester, questions: 2);
      expect(h.log, ['discard upper', 'kept upper']);
      expect(h.guards.count, 2);
    });

    testWidgets('D04-19: "Keep editing" in the registry\'s question tells '
        'the form nothing: no discard ran', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      h.under(throws: false);
      await h.open(tester, 'top');

      final asked = h.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(await asked, isFalse);
      // The form, asked first, said "Keep editing": the guard under it was
      // never asked, and nothing was discarded.
      expect(h.log, isEmpty);
      expect(_saveEnabled(tester, 'top'), isTrue);
    });

    testWidgets('D04-19: Back\'s own "Discard" never tells onKept: the form '
        'closes', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'only');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(h.log, ['discard only']);
      expect(_form('only'), findsNothing);
    });

    testWidgets('D04-19: a Back that shared the question goes on after '
        'onKept: it discards the form again and closes it', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      h.under();
      await h.open(tester, 'top');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);

      await h.discardThrowing(tester);
      expect(h.log, [
        'discard top',
        'discard under',
        'kept top',
        'kept under',
        'discard top',
      ]);
      expect(_form('top'), findsNothing);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('D04-19: a Back that shared the question goes on with the '
        'form as onKept left it, even when the form was rebuilt discarding '
        '(busy) while the discard under it waited', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      final gate = Completer<void>();
      h.under(gate: gate);
      await h.open(tester, 'top');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final failed = expectLater(h.guards.mayReplaceStack(), throwsStateError);
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(h.log, ['discard top', 'discard under']);
      expect(_saveEnabled(tester, 'top'), isFalse, reason: 'rebuilt busy');

      gate.complete();
      await tester.pumpAndSettle();
      await failed;
      await tester.pumpAndSettle();
      expect(h.log, [
        'discard top',
        'discard under',
        'kept top',
        'kept under',
        'discard top',
      ]);
      expect(_form('top'), findsNothing);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('D04-19: when every discard succeeds, onKept isn\'t told: '
        'the form waits to be replaced', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      h.under(throws: false);
      await h.open(tester, 'top');

      final asked = h.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(await asked, isTrue);
      expect(h.log, ['discard top', 'discard under']);
      expect(_saveEnabled(tester, 'top'), isFalse);
    });
  });
}
