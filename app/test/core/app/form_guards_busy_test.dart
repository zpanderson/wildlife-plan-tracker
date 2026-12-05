// S04-47: the registry's second question, asked before a notification's
// route is pushed: is a registered form's Save running? It never asks the
// user, drops nothing and tells no form it was kept.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';

/// A registration that records into [log] under [name] whatever it is
/// asked, and answers [busy] when asked whether its Save runs.
FormGuard _guard(String name, List<String> log, {bool? busy}) => FormGuard(
  ask: () async {
    log.add('ask $name');
    return true;
  },
  discard: () async => log.add('discard $name'),
  kept: () => log.add('kept $name'),
  busy: busy == null
      ? null
      : () {
          log.add('busy $name');
          return busy;
        },
);

void main() {
  group('S04-47 AC1 to AC3: FormGuards.refusesPush', () {
    test('S04-47 AC3: with no form registered, a push goes on', () {
      expect(FormGuards().refusesPush(), isFalse);
    });

    test('S04-47 AC3: a changed form that isn\'t busy lets a push go on and '
        'is never asked to be replaced (no "Discard changes?")', () {
      final guards = FormGuards();
      final log = <String>[];
      guards.register(Object(), _guard('changed', log, busy: false));
      expect(guards.refusesPush(), isFalse);
      expect(log, ['busy changed']);
    });

    test('S04-47 AC3: a registration with no busy query (a map edit, '
        'S04-33) is never busy and isn\'t asked anything', () {
      final guards = FormGuards();
      final log = <String>[];
      guards.register(Object(), _guard('map edit', log));
      expect(guards.refusesPush(), isFalse);
      expect(log, isEmpty);
    });

    test('S04-47 AC1 AC2: a busy form refuses the push; forms are asked the '
        'last registered first and the first busy one ends it, so it alone '
        'says "Saving…"; none is asked to be replaced, discards or is told '
        'it was kept', () {
      final guards = FormGuards();
      final log = <String>[];
      guards
        ..register(Object(), _guard('under', log, busy: true))
        ..register(Object(), _guard('middle', log, busy: true))
        ..register(Object(), _guard('top', log, busy: false));
      expect(guards.refusesPush(), isTrue);
      expect(log, ['busy top', 'busy middle']);
      expect(guards.count, 3, reason: 'nothing unregistered');
    });

    test('S04-47 AC3: once the busy form is unregistered (its save ended), '
        'a push goes on', () {
      final guards = FormGuards();
      final log = <String>[];
      final form = Object();
      guards.register(form, _guard('form', log, busy: true));
      expect(guards.refusesPush(), isTrue);
      guards.unregister(form);
      expect(guards.refusesPush(), isFalse);
    });
  });
}
