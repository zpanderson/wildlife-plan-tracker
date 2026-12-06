// Matchers for a refused write (D45, S05-21): a `WriteRefused` with its
// reason.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

/// A [WriteRefused] with [reason].
Matcher refusedWith(WriteRefusalReason reason) =>
    isA<WriteRefused>().having((e) => e.reason, 'reason', reason);

/// A future or call that throws a [WriteRefused] with [reason].
Matcher throwsRefused(WriteRefusalReason reason) =>
    throwsA(refusedWith(reason));
