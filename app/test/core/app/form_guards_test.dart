// S04-19 AC4: the registry of open forms with a change (D31), in
// core/app/, which navigation that replaces the stack asks first.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';

/// A form's registration that answers [answer] and records what it was
/// asked into [log] under [name].
FormGuard guard(String name, List<String> log, {bool answer = true}) =>
    FormGuard(
      ask: () async {
        log.add('ask $name');
        return answer;
      },
      discard: () async => log.add('discard $name'),
      kept: () => log.add('kept $name'),
    );

void main() {
  group('S04-19 AC4: the registry', () {
    test('S04-19 AC4: it is a provider in core/app/, empty at first, one per '
        'container', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final guards = container.read(formGuardsProvider);
      expect(guards.hasChanges, isFalse);
      expect(guards.count, 0);
      expect(container.read(formGuardsProvider), same(guards));
    });

    test('S04-19 AC4: a form is registered while it has a change and not '
        'once it has none', () {
      final guards = FormGuards();
      final form = Object();
      final log = <String>[];
      guards.register(form, guard('form', log));
      expect(guards.isRegistered(form), isTrue);
      expect(guards.hasChanges, isTrue);
      // Registering again (a rebuild) keeps one registration.
      guards.register(form, guard('form', log));
      expect(guards.count, 1);
      guards.unregister(form);
      expect(guards.isRegistered(form), isFalse);
      expect(guards.hasChanges, isFalse);
      // Removing what isn't there does nothing.
      guards.unregister(form);
      guards.unregister(Object());
      expect(guards.count, 0);
    });

    test(
      'S04-19 AC4: with no form registered, navigation goes on at once',
      () async {
        expect(await FormGuards().mayReplaceStack(), isTrue);
      },
    );

    test('S04-19 AC5: "Discard" from every form lets navigation go on; each '
        'is asked, the last registered first, and then each drops what it '
        'holds', () async {
      final guards = FormGuards();
      final log = <String>[];
      final (a, b) = (Object(), Object());
      guards
        ..register(a, guard('a', log))
        ..register(b, guard('b', log));
      expect(await guards.mayReplaceStack(), isTrue);
      expect(log, ['ask b', 'ask a', 'discard b', 'discard a']);
    });

    test('S04-19 AC5: "Keep editing" from any form drops the navigation, and '
        'nothing is dropped from any form', () async {
      final guards = FormGuards();
      final log = <String>[];
      final (a, b) = (Object(), Object());
      guards
        ..register(a, guard('a', log, answer: false))
        ..register(b, guard('b', log));
      expect(await guards.mayReplaceStack(), isFalse);
      // No discard; each form asked is told it was kept (D04-12).
      expect(log, ['ask b', 'ask a', 'kept b', 'kept a']);
      expect(guards.count, 2, reason: 'both still have their changes');
    });

    test('S04-19 AC4: a form registered again after it had no change is '
        'asked first', () async {
      final guards = FormGuards();
      final log = <String>[];
      final (a, b) = (Object(), Object());
      guards
        ..register(a, guard('a', log))
        ..register(b, guard('b', log))
        ..unregister(a)
        ..register(a, guard('a', log));
      await guards.mayReplaceStack();
      expect(log.take(2), ['ask a', 'ask b']);
    });

    test(
      'D04-12: when navigation is dropped, each form asked so far is told '
      'it was kept; one never asked and every form on "Discard" are not',
      () async {
        final guards = FormGuards();
        final log = <String>[];
        final (a, b, c) = (Object(), Object(), Object());
        guards
          ..register(a, guard('a', log))
          ..register(b, guard('b', log, answer: false))
          ..register(c, guard('c', log));
        expect(await guards.mayReplaceStack(), isFalse);
        expect(log, ['ask c', 'ask b', 'kept c', 'kept b']);

        log.clear();
        guards.unregister(b);
        expect(await guards.mayReplaceStack(), isTrue);
        expect(log, ['ask c', 'ask a', 'discard c', 'discard a']);
      },
    );

    test(
      'Observation 70 (S04-22): when a lower form\'s question throws, the '
      'error reaches the caller, every form asked so far (that one too) is '
      'told it was kept, so none stays waiting, and nothing is dropped',
      () async {
        final guards = FormGuards();
        final log = <String>[];
        final (a, b, c) = (Object(), Object(), Object());
        guards
          ..register(a, guard('a', log))
          ..register(
            b,
            FormGuard(
              ask: () async {
                log.add('ask b');
                throw StateError('no dialog');
              },
              discard: () async => log.add('discard b'),
              kept: () => log.add('kept b'),
            ),
          )
          ..register(c, guard('c', log));
        await expectLater(guards.mayReplaceStack(), throwsStateError);
        expect(log, ['ask c', 'ask b', 'kept c', 'kept b']);
        expect(guards.count, 3, reason: 'each still has its changes');

        // A question that throws synchronously is handled the same way.
        log.clear();
        guards.register(
          b,
          FormGuard(
            ask: () => throw StateError('no dialog'),
            kept: () => log.add('kept b'),
          ),
        );
        await expectLater(guards.mayReplaceStack(), throwsStateError);
        expect(log, ['ask c', 'kept c', 'kept b']);
      },
    );
  });
}
