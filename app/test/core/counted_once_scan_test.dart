// S13-1 (D91, W2): a place counts once in every total. This scan of lib/
// (the analyzer's parser, as the other source scans use it) finds every
// call that works out a practice's progress from entries, and holds it to
// one of two shapes:
// - the entries come from `countedOnce` (or `countedWork` or
//   `countedYearProvider`, which call it), directly, through a local
//   variable or through a function of the same file;
// - the file only passes on entries it was given, and is listed in
//   [_passOn] with where they come from.
// So a new reader of progress can't skip the rule.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The functions that make progress out of entries.
const _evaluators = {
  'evaluatePractice',
  'evaluatePractices',
  'buildYearDashboard',
  'scheduleProgress',
  'retiredProgressLabel',
};

/// The calls that pass on entries already counted: `file function`.
const _passOn = {
  // The evaluators themselves: their callers are held to the rule.
  'core/domain/practice_progress.dart evaluatePractice',
  'core/domain/dashboard.dart evaluatePractice',
  'core/domain/retired_practices.dart evaluatePractice',
  'core/domain/reminders/schedule_progress.dart evaluatePractices',
  // The entries of a dashboard's retired groups (`YearDashboard.retired`).
  'features/home/retired_section.dart retiredProgressLabel',
  'core/domain/report/report_layout.dart retiredProgressLabel',
};

final _counts = RegExp(r'\b(countedOnce|countedWork|countedYearProvider)\(');

class _Calls extends RecursiveAstVisitor<void> {
  _Calls(this.path, this.unit);

  final String path;
  final CompilationUnit unit;

  /// Every call as `file function`.
  final calls = <String>[];

  /// Those whose entries don't come from the rule.
  final uncounted = <String>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    final name = node.methodName.name;
    if (node.target != null || !_evaluators.contains(name)) return;
    final call = '$path $name';
    calls.add(call);
    final entries = _entriesOf(node);
    if (entries == null) {
      uncounted.add(call);
      return;
    }
    // No entries at all is nothing to count.
    if (entries.toSource() == 'const []') return;
    if (!_counts.hasMatch(_source(entries, node))) uncounted.add(call);
  }

  /// The `entries:` argument, or the last one of `retiredProgressLabel`.
  static AstNode? _entriesOf(MethodInvocation node) {
    final arguments = node.argumentList.arguments;
    for (final argument in arguments) {
      if (argument is NamedArgument && argument.name.lexeme == 'entries') {
        return argument.argumentExpression;
      }
    }
    return node.methodName.name == 'retiredProgressLabel'
        ? arguments.lastOrNull
        : null;
  }

  /// [entries]'s source, with those of the local variables and the file's
  /// functions it names.
  String _source(AstNode entries, AstNode call) {
    final names = <String>{};
    entries.accept(_Names(names));
    final body = call.thisOrAncestorOfType<FunctionBody>();
    final found = _Declared(names);
    body?.accept(found);
    unit.accept(_Functions(names, found.sources));
    return [entries.toSource(), ...found.sources].join('\n');
  }
}

class _Names extends RecursiveAstVisitor<void> {
  _Names(this.names);

  final Set<String> names;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) => names.add(node.name);
}

class _Declared extends RecursiveAstVisitor<void> {
  _Declared(this.names);

  final Set<String> names;
  final sources = <String>[];

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    super.visitVariableDeclaration(node);
    if (names.contains(node.name.lexeme)) sources.add(node.toSource());
  }
}

class _Functions extends RecursiveAstVisitor<void> {
  _Functions(this.names, this.sources);

  final Set<String> names;
  final List<String> sources;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (names.contains(node.name.lexeme)) sources.add(node.toSource());
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (names.contains(node.name.lexeme)) sources.add(node.toSource());
  }
}

_Calls _scan(String path, String source) {
  final unit = parseString(content: source, path: path).unit;
  final calls = _Calls(path, unit);
  unit.accept(calls);
  return calls;
}

void main() {
  test('S13-1: every reader of progress gets its entries from countedOnce, '
      'or passes on ones that did', () {
    final calls = <String>[];
    final uncounted = <String>[];
    final files =
        Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.endsWith('.g.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final path = p.posix.joinAll(p.split(p.relative(file.path, from: 'lib')));
      final scan = _scan(path, file.readAsStringSync());
      calls.addAll(scan.calls);
      uncounted.addAll(scan.uncounted);
    }
    expect(uncounted.toSet(), _passOn);
    expect(calls.toSet().difference(_passOn), {
      'core/app/year_providers.dart buildYearDashboard',
      'core/data/reminder_sync.dart scheduleProgress',
      'core/domain/report/year_report.dart buildYearDashboard',
      'core/domain/report/form_values.dart evaluatePractice',
      // "Nothing logged": no entries.
      'core/domain/schedule.dart evaluatePractice',
    }, reason: 'the readers the scan knows');
  });

  test('S13-1: the scan fails a reader that skips the rule', () {
    List<String> uncounted(String source) => _scan('x.dart', source).uncounted;
    expect(
      uncounted('''
void f(rows) {
  final entries = [for (final e in rows) e.toInfo()];
  evaluatePractices(practices: a, year: 2026, entries: entries);
}'''),
      ['x.dart evaluatePractices'],
    );
    expect(
      uncounted('''
void f(rows) {
  final counted = countedOnce(rows, picked, year: 2026);
  evaluatePractices(practices: a, year: 2026, entries: counted.entries);
}'''),
      isEmpty,
    );
    expect(
      uncounted('''
once(e) => countedOnce(e, picked, year: 2026).entries;
f(rows) => evaluatePractice(practice: a, year: 2026, entries: once(rows));
'''),
      isEmpty,
    );
  });
}
