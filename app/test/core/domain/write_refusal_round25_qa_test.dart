// QA round 25 (S04-34): the shared rule for a refused or failed write,
// `isWriteRefusal` and `writeSucceeded`, which had no unit test of its own.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

class _Refused implements Exception {}

void main() {
  group('QA S04-34: isWriteRefusal', () {
    test('QA S04-34: an Exception, an ArgumentError and a StateError are '
        'refusals', () {
      expect(isWriteRefusal(Exception('disk full')), isTrue);
      expect(isWriteRefusal(_Refused()), isTrue);
      expect(isWriteRefusal(const FormatException('bad')), isTrue);
      expect(isWriteRefusal(ArgumentError('refused')), isTrue);
      expect(isWriteRefusal(StateError('gone')), isTrue);
    });

    test('QA S04-34: other errors are bugs and aren\'t refusals', () {
      expect(isWriteRefusal(UnsupportedError('x')), isFalse);
      expect(isWriteRefusal(UnimplementedError()), isFalse);
      expect(isWriteRefusal(AssertionError('x')), isFalse);
      expect(isWriteRefusal(ConcurrentModificationError()), isFalse);
      expect(isWriteRefusal(TypeError()), isFalse);
      expect(
        isWriteRefusal(
          NoSuchMethodError.withInvocation(
            null,
            Invocation.method(#x, const []),
          ),
        ),
        isFalse,
      );
      expect(isWriteRefusal('a thrown string'), isFalse);
    });

    test('QA S04-34 (as built, observation 100): the subtypes of '
        'ArgumentError (RangeError, IndexError) and the collections\' '
        'StateErrors ("No element", "Too many elements") count as refusals '
        'too, so a bug of that kind in a write path says "couldn\'t be '
        'saved" instead of surfacing', () {
      expect(isWriteRefusal(RangeError.range(5, 0, 2)), isTrue);
      expect(isWriteRefusal(IndexError.withLength(3, 2)), isTrue);
      Object? noElement;
      try {
        <int>[].single;
      } catch (error) {
        noElement = error;
      }
      expect(noElement, isStateError);
      expect(isWriteRefusal(noElement!), isTrue);
    });
  });

  group('QA S04-34: writeSucceeded', () {
    test(
      'QA S04-34: a write that completes is true, and it ran once',
      () async {
        var runs = 0;
        expect(await writeSucceeded(() async => runs++), isTrue);
        expect(runs, 1);
      },
    );

    test(
      'QA S04-34: a refusal, thrown at once or after an await, is false',
      () async {
        expect(await writeSucceeded(() => throw StateError('gone')), isFalse);
        expect(
          await writeSucceeded(() async {
            await Future<void>.delayed(Duration.zero);
            throw ArgumentError('refused');
          }),
          isFalse,
        );
        expect(await writeSucceeded(() async => throw _Refused()), isFalse);
      },
    );

    test('QA S04-34: any other error is rethrown as it was', () async {
      final bug = UnsupportedError('a bug');
      await expectLater(
        writeSucceeded(() async => throw bug),
        throwsA(same(bug)),
      );
      await expectLater(
        writeSucceeded(() async => throw AssertionError('x')),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
