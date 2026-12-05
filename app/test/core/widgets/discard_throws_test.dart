// S04-35 AC13 (D31, S04-19 AC5; v0.4.0 observation 77): a tapped
// reminder's `FormGuards.mayReplaceStack()` with every registered form
// answering "Discard", when one form's `discard` throws. The error reaches
// the caller, the forms after it aren't discarded, every form asked is told
// `kept`, and each form still open is usable again.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

import '../../support/discard_helpers.dart';

/// A form named [name] whose discard is logged and, while [throwsLeft] is
/// above 0, throws (counting down).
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

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DiscardGuard(
    inputs: () => [_text.text],
    listenable: _text,
    discard: () async {
      widget.log.add('discard ${widget.name}');
      if (_throwsLeft > 0) {
        _throwsLeft--;
        throw StateError('${widget.name}: a file not deleted');
      }
    },
    child: Scaffold(
      appBar: AppBar(title: Text('Form ${widget.name}')),
      body: TextField(key: ValueKey('field-${widget.name}'), controller: _text),
    ),
  );
}

Finder _form(String name) => find.text('Form $name');
Finder _field(String name) => find.byKey(ValueKey('field-$name'));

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
}

void main() {
  group('S04-35 AC13: FormGuards.mayReplaceStack', () {
    FormGuard logged(String name, List<String> log, {bool throws = false}) =>
        FormGuard(
          ask: () async {
            log.add('ask $name');
            return true;
          },
          discard: () async {
            log.add('discard $name');
            if (throws) throw StateError(name);
          },
          kept: () => log.add('kept $name'),
        );

    test('S04-35 AC13: the top form\'s discard throws: its error reaches '
        'the caller, no other form is discarded, and every form is told '
        'kept, the top first', () async {
      final guards = FormGuards();
      final log = <String>[];
      final error = StateError('top');
      guards
        ..register(Object(), logged('a', log))
        ..register(Object(), logged('b', log))
        ..register(
          Object(),
          FormGuard(
            ask: () async {
              log.add('ask c');
              return true;
            },
            discard: () async {
              log.add('discard c');
              throw error;
            },
            kept: () => log.add('kept c'),
          ),
        );
      await expectLater(guards.mayReplaceStack(), throwsA(same(error)));
      expect(log, [
        'ask c',
        'ask b',
        'ask a',
        'discard c',
        'kept c',
        'kept b',
        'kept a',
      ]);
      expect(guards.count, 3, reason: 'the registry drops no form itself');
    });

    test('S04-35 AC13: a guard with no `kept` (the shape edit) is skipped '
        'quietly', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards
        ..register(Object(), logged('a', log, throws: true))
        ..register(
          Object(),
          FormGuard(
            ask: () async => true,
            discard: () async => log.add('discard edit'),
          ),
        );
      await expectLater(guards.mayReplaceStack(), throwsStateError);
      // The edit, registered last, is asked (unlogged) and discarded first.
      expect(log, ['ask a', 'discard edit', 'discard a', 'kept a']);
    });
  });

  group('S04-35 AC13: guarded forms after a discard that throws', () {
    testWidgets('S04-35 AC13: the form whose discard threw and the one '
        'discarded before it stay open and usable: registered again, Back '
        'asks "Discard changes?" while each has a change, and its own '
        '"Discard" closes it; nothing else happens', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'lower', throwsLeft: 1);
      await h.open(tester, 'upper');
      expect(h.guards.count, 2);

      final failed = expectLater(h.guards.mayReplaceStack(), throwsStateError);
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard')); // The upper form's.
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard')); // The lower form's.
      await tester.pumpAndSettle();
      await failed;
      await tester.pumpAndSettle();
      expect(h.log, ['discard upper', 'discard lower']);

      // Both are open, with their text, and registered again.
      expect(_form('upper'), findsOneWidget);
      expect(find.text('upper 2'), findsOneWidget);
      expect(h.guards.count, 2);

      // The upper form: system back asks, and "Discard" closes it.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(_form('upper'), findsNothing);
      expect(_form('lower'), findsOneWidget);
      expect(find.text('lower 2'), findsOneWidget);
      expect(h.guards.count, 1);

      // The lower form: the app bar's back asks, and "Discard" closes it,
      // its discard no longer throwing.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(_form('lower'), findsNothing);
      expect(find.text('Start'), findsOneWidget);
      expect(h.guards.hasChanges, isFalse);
      expect(h.log, [
        'discard upper',
        'discard lower',
        'discard upper',
        'discard lower',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-35 AC13: a form discarded before the throw, back to '
        'its snapshot, closes at once on Back', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'lower', throwsLeft: 1);
      await h.open(tester, 'upper');
      final failed = expectLater(h.guards.mayReplaceStack(), throwsStateError);
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      await failed;
      await tester.pumpAndSettle();

      await tester.enterText(_field('upper'), 'upper 1');
      await tester.pump();
      expect(h.guards.count, 1, reason: 'only the lower form has a change');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_form('upper'), findsNothing);
      expect(_form('lower'), findsOneWidget);
    });

    testWidgets('S04-35 AC13: a Back that shared the question with the '
        'reminder goes on once the discard throws: it discards and closes '
        'the form', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'only', throwsLeft: 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);

      final failed = expectLater(h.guards.mayReplaceStack(), throwsStateError);
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget, reason: 'one dialog');
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      await failed;
      await tester.pumpAndSettle();
      expect(h.log, ['discard only', 'discard only']);
      expect(_form('only'), findsNothing);
      expect(find.text('Start'), findsOneWidget);
      expect(h.guards.hasChanges, isFalse);
    });

    testWidgets("S04-35 AC13: a Back that shared the upper form's question "
        'goes on when the lower form\'s discard throws: the upper form '
        'closes, the lower stays registered', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'lower', throwsLeft: 1);
      await h.open(tester, 'upper');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);

      final failed = expectLater(h.guards.mayReplaceStack(), throwsStateError);
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard')); // Shared by Back.
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard')); // The lower form's.
      await tester.pumpAndSettle();
      await failed;
      await tester.pumpAndSettle();
      expect(_form('upper'), findsNothing);
      expect(_form('lower'), findsOneWidget);
      expect(h.guards.count, 1);
      expect(h.log, ['discard upper', 'discard lower', 'discard upper']);
    });

    testWidgets('S04-35 AC13: when every discard succeeds, a Back that '
        'shared the question waits for the navigation, which replaces the '
        'form (D04-12, unchanged)', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester, 'only');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final answer = h.guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
      await tester.pumpAndSettle();
      expect(_form('only'), findsOneWidget, reason: "Back didn't pop it");
      expect(h.log, ['discard only']);
      h.navigator.currentState!.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const Text('Home')),
        (_) => false,
      );
      await tester.pumpAndSettle();
      expect(_form('only'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(h.log, ['discard only']);
    });
  });
}
