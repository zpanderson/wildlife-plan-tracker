// QA round 20 (S04-22, observation 70's change to `mayReplaceStack`): a
// question that throws, and (as built) a `discard` that throws, which the
// new `try` doesn't cover.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';

FormGuard logged(String name, List<String> log, {bool answer = true}) =>
    FormGuard(
      ask: () async {
        log.add('ask $name');
        return answer;
      },
      discard: () async => log.add('discard $name'),
      kept: () => log.add('kept $name'),
    );

void main() {
  test(
    'QA observation 70: the top form\'s question throwing is rethrown '
    'as is; only that form is told it was kept; nothing is dropped',
    () async {
      final guards = FormGuards();
      final log = <String>[];
      final (a, b) = (Object(), Object());
      final error = StateError('no dialog');
      guards
        ..register(a, logged('a', log))
        ..register(
          b,
          FormGuard(
            ask: () async {
              log.add('ask b');
              throw error;
            },
            discard: () async => log.add('discard b'),
            kept: () => log.add('kept b'),
          ),
        );
      await expectLater(guards.mayReplaceStack(), throwsA(same(error)));
      expect(log, ['ask b', 'kept b']);
      expect(guards.count, 2);
    },
  );

  test('QA observation 70: with no form registered, true at once; with '
      'every answer "Discard", each form drops what it holds, top first, '
      'and none is told it was kept', () async {
    expect(await FormGuards().mayReplaceStack(), isTrue);
    final guards = FormGuards();
    final log = <String>[];
    guards
      ..register(Object(), logged('a', log))
      ..register(Object(), logged('b', log));
    expect(await guards.mayReplaceStack(), isTrue);
    expect(log, ['ask b', 'ask a', 'discard b', 'discard a']);
  });

  test('QA observation 77 (as built): a `discard` that throws after every '
      'form answered "Discard" is rethrown, the forms below it are neither '
      'dropped nor told they were kept, and no form is told kept', () async {
    final guards = FormGuards();
    final log = <String>[];
    final (a, b, c) = (Object(), Object(), Object());
    guards
      ..register(a, logged('a', log))
      ..register(
        b,
        FormGuard(
          ask: () async {
            log.add('ask b');
            return true;
          },
          discard: () async {
            log.add('discard b');
            throw StateError('file not deleted');
          },
          kept: () => log.add('kept b'),
        ),
      )
      ..register(c, logged('c', log));
    await expectLater(guards.mayReplaceStack(), throwsStateError);
    expect(log, ['ask c', 'ask b', 'ask a', 'discard c', 'discard b']);
  });
}
