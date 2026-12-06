// S05-21 AC4 (D45): a scan of lib/features/ and lib/core/widgets/ (the
// analyzer's parser, as the other source scans use it) finds every place
// that tests an error's class: `error is ArgumentError`, `is!`, `as`, a
// pattern such as `StateError()`, a `catch` on an `Error` class, and any
// read of `runtimeType`. A
// screen chooses a refusal's message by its reason (`refusalReason`) and
// what shows a message by the one rule (`isWriteRefusal`,
// `writeSucceeded`), never by the class, so the scan fails when one does.
//
// The parser reads names, not types: a class named `Error`, `Exception` or
// `WriteRefused`, or ending in `Error`, `Exception` or `Refused`, is an
// error's class. Riverpod's `AsyncError` is an `AsyncValue`, not an error,
// and isn't. A `catch` on an `Exception` class is a failed write (D45) or
// an existing type whose throws convert before sync (review L2), so only a
// `catch` on an `Error` class counts.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The folders the scan reads, from app/.
const _scanned = ['lib/features', 'lib/core/widgets'];

/// Names that end like an error's class but aren't one.
const _notErrors = {'AsyncError'};

bool _errorName(String name) =>
    !_notErrors.contains(name) && (name == 'Error' || name.endsWith('Error'));

bool _errorClass(String name) =>
    _errorName(name) ||
    name == 'Exception' ||
    name.endsWith('Exception') ||
    name.endsWith('Refused');

/// Each place in [source] (at [path]) that tests an error's class, as
/// `path:line: source`.
List<String> classTestsIn(String path, String source) {
  final result = parseString(content: source, path: path);
  final found = <String>[];
  result.unit.accept(
    _ClassTests((node) {
      final line = result.lineInfo.getLocation(node.offset).lineNumber;
      found.add('$path:$line: ${node.toSource()}');
    }),
  );
  return found;
}

/// [classTestsIn] for every Dart file under [_scanned] (generated
/// `.g.dart` files aside), with paths under lib/; and the files read.
({List<String> found, List<String> files}) scanClassTests() {
  final found = <String>[];
  final read = <String>[];
  for (final dir in _scanned) {
    final files =
        Directory(dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.endsWith('.g.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final path = p.posix.joinAll(p.split(p.relative(file.path, from: 'lib')));
      read.add(path);
      found.addAll(classTestsIn(path, file.readAsStringSync()));
    }
  }
  return (found: found, files: read);
}

class _ClassTests extends RecursiveAstVisitor<void> {
  _ClassTests(this.found);

  final void Function(AstNode node) found;

  void _check(AstNode node, TypeAnnotation? type) {
    if (type is NamedType && _errorClass(type.name.lexeme)) found(node);
  }

  @override
  void visitIsExpression(IsExpression node) {
    _check(node, node.type);
    super.visitIsExpression(node);
  }

  @override
  void visitAsExpression(AsExpression node) {
    _check(node, node.type);
    super.visitAsExpression(node);
  }

  @override
  void visitObjectPattern(ObjectPattern node) {
    _check(node, node.type);
    super.visitObjectPattern(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    _check(node, node.type);
    super.visitDeclaredVariablePattern(node);
  }

  @override
  void visitWildcardPattern(WildcardPattern node) {
    _check(node, node.type);
    super.visitWildcardPattern(node);
  }

  @override
  void visitCatchClause(CatchClause node) {
    final type = node.exceptionType;
    if (type is NamedType && _errorName(type.name.lexeme)) {
      found(type);
    }
    super.visitCatchClause(node);
  }

  // `error.runtimeType`: any read of a class at run time (none is in the
  // scanned folders).
  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name == 'runtimeType') found(node);
    super.visitPropertyAccess(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name == 'runtimeType') found(node);
    super.visitPrefixedIdentifier(node);
  }
}

/// A source with each kind of class test, and the forms that aren't one.
const _sample = '''
Future<void> save(Future<void> Function() write) async {
  try {
    await write();
  } on Object catch (error) {
    if (error is ArgumentError) say('limit');
    if (error is! StateError) say('other');
    final refused = error as WriteRefused;
    final text = switch (error) {
      RangeError() => 'range',
      final FormatException e => e.message,
      _ => refusalReason(error) == WriteRefusalReason.limit ? 'a' : 'b',
    };
    if (error case UnsupportedError _) say(text);
    if (error.runtimeType == TypeError) say(text);
    if ((error).runtimeType == TypeError) say(text);
  }
  try {
    await write();
  } on ArgumentError catch (error) {
    say('\$error');
  } on Exception {
    say('failed');
  } on PlanFileRefused catch (e) {
    say(e.message);
  }
  final shown = switch (value) {
    AsyncError() => 'error',
    AsyncData(:final value) => value,
    _ => '',
  };
  if (value is AsyncError) say(shown);
}
''';

/// [source] with [from] replaced by [to], once; it must be there.
String _mutated(String source, String from, String to) {
  expect(source.contains(from), isTrue, reason: 'the mutation finds $from');
  return source.replaceFirst(from, to);
}

void main() {
  final scan = scanClassTests();

  group('S05-21 AC4: the scan of lib/features/ and lib/core/widgets/', () {
    test('S05-21 AC4: no file tests an error\'s class to choose a message', () {
      expect(scan.found, isEmpty);
    });

    test('S05-21 AC4: it reads every file there, the five places with the '
        'one rule and feature_sheet.dart among them', () {
      expect(scan.files.length, greaterThan(100));
      expect(
        scan.files,
        containsAll([
          'features/map/feature_sheet.dart',
          'features/map/map_icons_screen.dart',
          'features/properties/place_on_map_screen.dart',
          'features/properties/map_point_row.dart',
          'features/properties/property_documents_section.dart',
          'core/widgets/form_session.dart',
        ]),
      );
      expect(scan.files.where((f) => f.endsWith('.g.dart')), isEmpty);
    });

    test('S05-21 AC4: it finds each kind of class test, and not a catch on '
        'an Exception, AsyncError or the reason', () {
      expect(classTestsIn('sample.dart', _sample), [
        'sample.dart:5: error is ArgumentError',
        'sample.dart:6: error is! StateError',
        'sample.dart:7: error as WriteRefused',
        'sample.dart:9: RangeError()',
        'sample.dart:10: final FormatException e',
        'sample.dart:13: UnsupportedError _',
        'sample.dart:14: error.runtimeType',
        'sample.dart:15: (error).runtimeType',
        'sample.dart:19: ArgumentError',
      ]);
    });

    test('S05-21 AC4: feature_sheet.dart\'s onPrepared as built (`error is '
        'ArgumentError`) fails the scan', () {
      const path = 'features/map/feature_sheet.dart';
      final source = _mutated(
        File('lib/$path').readAsStringSync(),
        'refusalReason(error) == WriteRefusalReason.limit',
        'error is ArgumentError',
      );
      final found = classTestsIn(path, source);
      expect(found, hasLength(1));
      expect(found.single, endsWith(': error is ArgumentError'));
    });

    test('S05-21 AC4: property_documents_section.dart as built (its own '
        'rule and `error is ArgumentError`) fails the scan', () {
      const path = 'features/properties/property_documents_section.dart';
      var source = File('lib/$path').readAsStringSync();
      source = _mutated(
        source,
        'if (!isWriteRefusal(error)) rethrow;',
        'if (error is! Exception && error is! ArgumentError) rethrow;',
      );
      source = _mutated(
        source,
        'refusalReason(error) == WriteRefusalReason.limit',
        'error is ArgumentError',
      );
      expect(classTestsIn(path, source).map((line) => line.split(': ').last), [
        'error is! Exception',
        'error is! ArgumentError',
        'error is ArgumentError',
      ]);
    });

    test('S05-21 AC4: a catch on StateError in a screen fails the scan', () {
      const path = 'features/map/map_icons_screen.dart';
      final source = _mutated(
        File('lib/$path').readAsStringSync(),
        '} on Object catch (error) {',
        '} on StateError catch (error) {',
      );
      expect(classTestsIn(path, source), [endsWith(': StateError')]);
    });
  });

  group('QA S05-21 AC4 (round 8): what the name rule reaches', () {
    test('QA S05-21 AC4 (round 8): it also finds a class through an import '
        'prefix, a nullable type, a closure, a switch statement\'s case with '
        'a guard and a catch on Error', () {
      const source = '''
import 'dart:core' as core;

void save(Future<void> write) {
  if (error is core.ArgumentError) say('a');
  if (error is StateError?) say('b');
  write.catchError((e) => e is ArgumentError ? say('c') : say('d'));
  switch (error) {
    case StateError(:final message) when message.isNotEmpty:
      say(message);
    case final UnsupportedError e:
      say('\$e');
  }
  try {
    say('e');
  } on Error catch (e) {
    say('\$e');
  } on core.StateError {
    say('f');
  }
}
''';
      expect(
        classTestsIn(
          'qa.dart',
          source,
        ).map((line) => line.substring(line.indexOf(': ') + 2)),
        [
          'error is core.ArgumentError',
          'error is StateError?',
          'e is ArgumentError',
          'StateError(: final message)',
          'final UnsupportedError e',
          'Error',
          'core.StateError',
        ],
      );
    });

    test('QA S05-21 AC4 (round 8, as built, observation 43): it doesn\'t see '
        'a choice made by an Exception class\'s catch, a type argument, the '
        'error\'s text, an alias, or a class not named for an error', () {
      const source = '''
typedef Refusal = ArgumentError;

void save(Future<void> write) async {
  try {
    await write;
  } on PlanFileRefused catch (e) {
    say(e.message);
  } on TimeoutException {
    say('slow');
  } on Exception {
    say('failed');
  }
  await write.onError<ArgumentError>((e, s) => say('limit'));
  if (errors.whereType<StateError>().isNotEmpty) say('gone');
  if ('\$error'.contains('limit')) say('limit');
  if (error.toString().startsWith('StateError')) say('gone');
  if (error is Refusal) say('limit');
  if (error is LocationFailure) say('no fix');
}
''';
      expect(classTestsIn('qa.dart', source), isEmpty);
    });
  });
}
