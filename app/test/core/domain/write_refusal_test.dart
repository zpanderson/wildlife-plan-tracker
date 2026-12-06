// S05-21 AC1 (D45): a refused write is one type, `WriteRefused`, an
// `Exception` with a reason; `isWriteRefusal` is as S04-34 left it. QA's
// S04-34 tests of `isWriteRefusal` and `writeSucceeded` are in
// `write_refusal_round25_qa_test.dart`.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

void main() {
  group('S05-21 AC1: WriteRefused', () {
    test('S05-21 AC1: it is an Exception with its reason, for each reason', () {
      for (final reason in WriteRefusalReason.values) {
        final refused = WriteRefused(reason);
        expect(refused, isA<Exception>(), reason: reason.name);
        expect(refused, isNot(isA<Error>()), reason: reason.name);
        expect(refused.reason, reason);
        expect(refused.detail, isNull);
      }
    });

    test('S05-21 AC1: the reasons include invalid, gone, changed and limit '
        '(the list can grow)', () {
      expect(
        WriteRefusalReason.values.map((r) => r.name),
        containsAll(['invalid', 'gone', 'changed', 'limit']),
      );
    });

    test('S05-21 AC1: its text names the reason and the detail, for a '
        'developer', () {
      expect(
        const WriteRefused(WriteRefusalReason.limit).toString(),
        'WriteRefused(limit)',
      );
      expect(
        const WriteRefused(WriteRefusalReason.gone, 'No feature f1').toString(),
        'WriteRefused(gone): No feature f1',
      );
    });

    test('S05-21 AC1: refusalReason reads the reason from a WriteRefused '
        'and from nothing else, whatever its class', () {
      for (final reason in WriteRefusalReason.values) {
        expect(refusalReason(WriteRefused(reason)), reason);
      }
      for (final error in <Object>[
        ArgumentError('over the limit'),
        RangeError.range(21, 0, 20),
        StateError('gone'),
        Exception('disk full'),
        const FormatException('bad'),
        UnsupportedError('a bug'),
        'a thrown string',
      ]) {
        expect(refusalReason(error), isNull, reason: '$error');
      }
    });
  });

  group('S05-21 AC1: isWriteRefusal is unchanged', () {
    test('S05-21 AC1: a WriteRefused is a refusal, for each reason', () {
      for (final reason in WriteRefusalReason.values) {
        expect(isWriteRefusal(WriteRefused(reason)), isTrue);
      }
    });

    test('S05-21 AC1: an Exception, an ArgumentError and a StateError still '
        'are, so nothing that shows a message today stops showing it '
        '(review L2 narrows it before sync)', () {
      expect(isWriteRefusal(Exception('disk full')), isTrue);
      expect(isWriteRefusal(ArgumentError('refused')), isTrue);
      expect(isWriteRefusal(RangeError.range(5, 0, 2)), isTrue);
      expect(isWriteRefusal(StateError('gone')), isTrue);
    });

    test('S05-21 AC1: any other error still is not', () {
      expect(isWriteRefusal(UnsupportedError('a bug')), isFalse);
      expect(isWriteRefusal(AssertionError('x')), isFalse);
      expect(isWriteRefusal('a thrown string'), isFalse);
    });

    test('S05-21 AC1: writeSucceeded gives false for a WriteRefused and '
        'rethrows a bug', () async {
      expect(
        await writeSucceeded(
          () async => throw const WriteRefused(WriteRefusalReason.changed),
        ),
        isFalse,
      );
      await expectLater(
        writeSucceeded(() async => throw UnsupportedError('a bug')),
        throwsUnsupportedError,
      );
    });
  });
}
