// S04-19 AC4: the registry of open forms with a change (D31), in
// core/app/, which navigation that replaces the stack asks first.
//
// Merged on 2026-12-05 by S05-19 (review R6, merge on touch): the
// registry's busy query from `form_guards_busy_test.dart` (S04-47) and QA
// round 20's `form_guards_round20_qa_test.dart` (observations 70 and 77)
// are groups here now; those files are gone.
import 'package:flutter/foundation.dart';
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

  // Merged from `form_guards_busy_test.dart` on 2026-12-05 (S05-19). Changed
  // by S05-19 AC4 (D42, observation 111): `refusesPush()`, which asked each
  // form's `busy` and had it say "Saving…", is now the pure queries
  // `isSaving` and `mayPush`, and saying why is `tellSaving()`. Each test
  // keeps its arrangement; where it expected the busy query to be logged
  // (it showed the message), it now expects nothing until `tellSaving()`.
  group('S04-47 AC1 to AC3: whether a push goes on (S05-19 AC4)', () {
    /// A registration that records into [log] under [name] what it is
    /// asked and told; [busy] is its pure answer.
    FormGuard busyGuard(String name, List<String> log, {bool? busy}) =>
        FormGuard(
          ask: () async {
            log.add('ask $name');
            return true;
          },
          discard: () async => log.add('discard $name'),
          kept: () => log.add('kept $name'),
          busy: busy == null ? null : () => busy,
          tellBusy: () => log.add('tell $name'),
        );

    test('S04-47 AC3: with no form registered, a push goes on', () {
      final guards = FormGuards();
      expect(guards.mayPush, isTrue);
      expect(guards.isSaving, isFalse);
    });

    test('S04-47 AC3: a changed form that isn\'t busy lets a push go on and '
        'is never asked to be replaced (no "Discard changes?")', () {
      final guards = FormGuards();
      final log = <String>[];
      guards.register(Object(), busyGuard('changed', log, busy: false));
      expect(guards.mayPush, isTrue);
      expect(log, isEmpty);
    });

    test('S04-47 AC3: a registration with no busy query (a map edit, '
        'S04-33) is never busy and isn\'t asked anything', () {
      final guards = FormGuards();
      final log = <String>[];
      guards.register(Object(), busyGuard('map edit', log));
      expect(guards.mayPush, isTrue);
      guards.tellSaving();
      expect(log, isEmpty);
    });

    test('S04-47 AC1 AC2: a busy form refuses the push; the top busy form '
        'alone says "Saving…" when told; none is asked to be replaced, '
        'discards or is told it was kept', () {
      final guards = FormGuards();
      final log = <String>[];
      guards
        ..register(Object(), busyGuard('under', log, busy: true))
        ..register(Object(), busyGuard('middle', log, busy: true))
        ..register(Object(), busyGuard('top', log, busy: false));
      expect(guards.mayPush, isFalse);
      expect(log, isEmpty, reason: 'a pure query');
      guards.tellSaving();
      expect(log, ['tell middle']);
      expect(guards.count, 3, reason: 'nothing unregistered');
    });

    test('S04-47 AC3: once the busy form is unregistered (its save ended), '
        'a push goes on', () {
      final guards = FormGuards();
      final log = <String>[];
      final form = Object();
      guards.register(form, busyGuard('form', log, busy: true));
      expect(guards.mayPush, isFalse);
      guards.unregister(form);
      expect(guards.mayPush, isTrue);
    });
  });

  group("S05-19 AC4: the registry's answers are pure queries", () {
    test('S05-19 AC4: isSaving, mayPush, hasChanges, count and isRegistered '
        'call no question and tell nothing, however often they are asked', () {
      final guards = FormGuards();
      final log = <String>[];
      final form = Object();
      guards.register(
        form,
        FormGuard(
          ask: () async {
            log.add('ask');
            return true;
          },
          discard: () async => log.add('discard'),
          kept: () => log.add('kept'),
          busy: () => true,
          tellBusy: () => log.add('tell'),
        ),
      );
      for (var i = 0; i < 5; i++) {
        expect(guards.isSaving, isTrue);
        expect(guards.mayPush, isFalse);
        expect(guards.hasChanges, isTrue);
        expect(guards.count, 1);
        expect(guards.isRegistered(form), isTrue);
      }
      expect(log, isEmpty);
    });

    test('S05-19 AC4: while a form is busy, the registry asks no form to be '
        'replaced: the busy form says why, and the form over it is never '
        'asked', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards
        ..register(
          Object(),
          FormGuard(
            ask: () async {
              log.add('ask busy');
              return true;
            },
            busy: () => true,
            tellBusy: () => log.add('tell busy'),
          ),
        )
        ..register(
          Object(),
          FormGuard(
            ask: () async {
              log.add('ask top');
              return true;
            },
            busy: () => false,
          ),
        );
      expect(await guards.mayReplaceStack(), isFalse);
      expect(log, ['tell busy']);
    });

    test('S05-19 AC4: a form that closes itself (Back\'s "Discard" runs) '
        'refuses a push with nothing said, but not a replacement', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards.register(
        Object(),
        FormGuard(
          ask: () async {
            log.add('ask');
            return true;
          },
          busy: () => false,
          closing: () => true,
          tellBusy: () => log.add('tell'),
        ),
      );
      expect(guards.mayPush, isFalse);
      expect(guards.isSaving, isFalse);
      guards.tellSaving();
      expect(log, isEmpty);
      expect(await guards.mayReplaceStack(), isTrue);
      expect(log, ['ask']);
    });

    test(
      'S05-19: a registration whose `holds` is false (a form with no '
      'change and no Save running) counts for nothing and isn\'t asked',
      () async {
        final guards = FormGuards();
        final log = <String>[];
        var holds = false;
        final form = Object();
        guards.register(
          form,
          FormGuard(
            ask: () async {
              log.add('ask');
              return true;
            },
            busy: () => true,
            holds: () => holds,
          ),
        );
        expect(guards.isRegistered(form), isFalse);
        expect(guards.count, 0);
        expect(guards.hasChanges, isFalse);
        expect(guards.mayPush, isTrue);
        expect(await guards.mayReplaceStack(), isTrue);
        expect(log, isEmpty);
        holds = true;
        expect(guards.isRegistered(form), isTrue);
        expect(guards.count, 1);
        expect(guards.mayPush, isFalse);
      },
    );
  });

  group('S05-19 AC3 (D42): a discard is cleanup', () {
    /// Collects what the registry reports while [body] runs.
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

    test('S05-19 AC3: every form answered "Discard" and one form\'s discard '
        'throws: the other forms\' discards still run, the navigation goes '
        'on, no form is told "kept", and the error is reported once', () async {
      final guards = FormGuards();
      final log = <String>[];
      final error = StateError('file not deleted');
      guards
        ..register(Object(), guard('a', log))
        ..register(
          Object(),
          FormGuard(
            ask: () async {
              log.add('ask b');
              return true;
            },
            discard: () async {
              log.add('discard b');
              throw error;
            },
            kept: () => log.add('kept b'),
          ),
        )
        ..register(Object(), guard('c', log));
      var answer = false;
      final reported = await reportedWhile(
        () async => answer = await guards.mayReplaceStack(),
      );
      expect(answer, isTrue);
      expect(log, [
        'ask c',
        'ask b',
        'ask a',
        'discard c',
        'discard b',
        'discard a',
      ]);
      expect(reported, [same(error)]);
    });

    test('S05-19 AC3: a discard that throws synchronously is handled the '
        'same way', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards
        ..register(Object(), guard('a', log))
        ..register(
          Object(),
          FormGuard(
            ask: () async => true,
            discard: () => throw StateError('b'),
          ),
        );
      var answer = false;
      final reported = await reportedWhile(
        () async => answer = await guards.mayReplaceStack(),
      );
      expect(answer, isTrue);
      expect(log, ['ask a', 'discard a']);
      expect(reported, hasLength(1));
    });

    test(
      'S05-19 AC3 (observation 135): when a form\'s "kept" throws, the '
      'others asked are still told, and the error is reported once',
      () async {
        final guards = FormGuards();
        final log = <String>[];
        guards
          ..register(Object(), guard('a', log, answer: false))
          ..register(
            Object(),
            FormGuard(
              ask: () async {
                log.add('ask b');
                return true;
              },
              kept: () => throw StateError('kept b'),
            ),
          )
          ..register(Object(), guard('c', log));
        var answer = true;
        final reported = await reportedWhile(
          () async => answer = await guards.mayReplaceStack(),
        );
        expect(answer, isFalse);
        expect(log, ['ask c', 'ask b', 'ask a', 'kept c', 'kept a']);
        expect(reported, [isA<StateError>()]);
      },
    );
  });

  // Merged from QA round 20's `form_guards_round20_qa_test.dart` on
  // 2026-12-05 (S05-19). Its third test, "QA observation 77 (S04-35 AC13): a
  // `discard` that throws after every form answered "Discard" is rethrown,
  // the forms below it aren't dropped, and every form asked is told it was
  // kept", is replaced by S05-19 AC3's above (D42 reverses S04-35 AC13).
  group('QA round 20: observation 70', () {
    test(
      'QA observation 70: the top form\'s question throwing is rethrown '
      'as is; only that form is told it was kept; nothing is dropped',
      () async {
        final guards = FormGuards();
        final log = <String>[];
        final (a, b) = (Object(), Object());
        final error = StateError('no dialog');
        guards
          ..register(a, guard('a', log))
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
        ..register(Object(), guard('a', log))
        ..register(Object(), guard('b', log));
      expect(await guards.mayReplaceStack(), isTrue);
      expect(log, ['ask b', 'ask a', 'discard b', 'discard a']);
    });
  });

  group('D05-1: a form that has left and whose route hasn\'t gone', () {
    test('D05-1: a registration that no longer counts (`holds` false) but '
        'closes itself refuses a push with nothing said; it is neither '
        'counted, saving nor asked', () async {
      final guards = FormGuards();
      final log = <String>[];
      var closing = true;
      guards.register(
        Object(),
        FormGuard(
          ask: () async {
            log.add('ask');
            return true;
          },
          busy: () => false,
          closing: () => closing,
          tellBusy: () => log.add('tell'),
          holds: () => false,
        ),
      );
      expect(guards.count, 0);
      expect(guards.hasChanges, isFalse);
      expect(guards.isSaving, isFalse);
      expect(guards.mayPush, isFalse);
      guards.tellSaving();
      expect(await guards.mayReplaceStack(), isTrue);
      expect(log, isEmpty);

      // Its route has gone.
      closing = false;
      expect(guards.mayPush, isTrue);
    });
  });

  group('S05-20: the map\'s tools (D43)', () {
    /// A tool on [property] that holds unsaved work while [holds] says so,
    /// answering [answer] and ending (holding nothing) on "Discard".
    ({ToolGuard guard, void Function(bool) hold}) tool(
      String name,
      List<String> log, {
      String property = 'home',
      bool holds = true,
      bool answer = true,
    }) {
      var holding = holds;
      return (
        guard: ToolGuard(
          propertyId: () => property,
          holds: () => holding,
          ask: () async {
            log.add('ask $name');
            if (answer) holding = false;
            return answer;
          },
        ),
        hold: (value) => holding = value,
      );
    }

    test('S05-20 AC1, AC4, AC5: another property asks a tool that holds '
        'unsaved work; its own property, or a tool with nothing unsaved, '
        'asks nothing (null)', () async {
      final tools = ToolGuards();
      final log = <String>[];
      final drawing = tool('drawing', log);
      tools.register(Object(), drawing.guard);

      expect(tools.asksFor('creek'), isTrue);
      expect(tools.asksFor('home'), isFalse, reason: 'its own property');
      expect(tools.askBefore('home'), isNull);
      drawing.hold(false);
      expect(tools.asksFor('creek'), isFalse, reason: 'nothing unsaved');
      expect(tools.askBefore('creek'), isNull);
      expect(log, isEmpty);

      drawing.hold(true);
      expect(await tools.askBefore('creek'), isTrue);
      expect(log, ['ask drawing']);
      expect(tools.asksFor('creek'), isFalse, reason: 'ended on "Discard"');
    });

    test('S05-20 AC2: "Keep editing" is false, and the tool still holds its '
        'work', () async {
      final tools = ToolGuards();
      final log = <String>[];
      tools.register(Object(), tool('move', log, answer: false).guard);
      expect(await tools.askBefore('creek'), isFalse);
      expect(log, ['ask move']);
      expect(tools.asksFor('creek'), isTrue);
    });

    test('S05-20: two registered, the last first; the first "Keep editing" '
        'stops, and one an earlier answer emptied isn\'t asked', () async {
      final log = <String>[];
      final tools = ToolGuards();
      final a = tool('a', log);
      tools
        ..register(Object(), a.guard)
        ..register(Object(), tool('b', log, answer: false).guard);
      expect(await tools.askBefore('creek'), isFalse);
      expect(log, ['ask b']);

      log.clear();
      final both = ToolGuards();
      final c = tool('c', log);
      final d = tool('d', log);
      final owner = Object();
      both
        ..register(Object(), c.guard)
        ..register(owner, d.guard);
      final asking = both.askBefore('creek')!;
      // "c" has nothing to lose by the time it would be asked.
      c.hold(false);
      expect(await asking, isTrue);
      expect(log, ['ask d']);
      both.unregister(owner);
      expect(both.asksFor('creek'), isFalse);
    });

    test('S05-20: the tools\' registry is a provider in core/app/, one per '
        'container', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        identical(
          container.read(toolGuardsProvider),
          container.read(toolGuardsProvider),
        ),
        isTrue,
      );
      expect(container.read(toolGuardsProvider).asksFor('any'), isFalse);
    });
  });

  group('S05-20 AC7: what a replaced stack ends besides the forms', () {
    test('S05-20 AC7: `then` is asked once every form has answered '
        '"Discard" and before any is discarded; its "Discard" lets the '
        'forms be discarded', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards
        ..register(Object(), guard('a', log))
        ..register(Object(), guard('b', log));
      final answer = await guards.mayReplaceStack(
        then: () async {
          log.add('ask tools');
          return true;
        },
      );
      expect(answer, isTrue);
      expect(log, ['ask b', 'ask a', 'ask tools', 'discard b', 'discard a']);
    });

    test('S05-20 AC7: `then`\'s "Keep editing" drops the navigation: every '
        'form asked is told it was kept, and none is discarded', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards
        ..register(Object(), guard('a', log))
        ..register(Object(), guard('b', log));
      final answer = await guards.mayReplaceStack(
        then: () async {
          log.add('ask tools');
          return false;
        },
      );
      expect(answer, isFalse);
      expect(log, ['ask b', 'ask a', 'ask tools', 'kept b', 'kept a']);
    });

    test('S05-20 AC7: a form\'s "Keep editing" asks no tool', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards.register(Object(), guard('a', log, answer: false));
      final answer = await guards.mayReplaceStack(
        then: () async {
          log.add('ask tools');
          return true;
        },
      );
      expect(answer, isFalse);
      expect(log, ['ask a', 'kept a']);
    });

    test('S05-20 AC7: with no form, `then` alone is asked; null asks '
        'nothing; a `then` that throws tells the forms they were kept and '
        'rethrows', () async {
      final guards = FormGuards();
      final log = <String>[];
      expect(
        await guards.mayReplaceStack(
          then: () async {
            log.add('ask tools');
            return false;
          },
        ),
        isFalse,
      );
      expect(log, ['ask tools']);
      log.clear();
      guards.register(Object(), guard('a', log));
      expect(await guards.mayReplaceStack(then: () => null), isTrue);
      expect(log, ['ask a', 'discard a']);
      log.clear();
      await expectLater(
        guards.mayReplaceStack(
          then: () async => throw StateError('a question that throws'),
        ),
        throwsStateError,
      );
      expect(log, ['ask a', 'kept a']);
    });

    test('S05-20 AC7: while a Save runs, neither the forms nor the tools '
        'are asked', () async {
      final guards = FormGuards();
      final log = <String>[];
      guards.register(
        Object(),
        FormGuard(
          ask: () async => true,
          busy: () => true,
          tellBusy: () => log.add('saving'),
        ),
      );
      final answer = await guards.mayReplaceStack(
        then: () async {
          log.add('ask tools');
          return true;
        },
      );
      expect(answer, isFalse);
      expect(log, ['saving']);
    });
  });
}
