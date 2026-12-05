// S05-18 AC3 (D44): finds, in a folder's source with the analyzer's parser,
// every wait (`await`) and what runs right after it, and refuses a wait
// whose answer may be used without the one check, `asked.still`.
//
// The rule, per wait, inside its own function (a closure is a function of
// its own):
// - The statements that can run first after the wait are found: the next
//   statement in its block, or after the block (an `if`'s branch, a `case`,
//   a `try`'s body or a `catch`), up to the end of the function. A wait in
//   an `if`'s condition is followed by its branches. A wait in a `try`'s
//   body is also followed by each `catch`'s first statement; a `finally` is
//   cleanup and is skipped.
// - Each of them must be the check, an `if` whose condition reads
//   `….still`, or end the function (`return`, `throw`, `rethrow`, or the
//   function's end).
// - A wait is exempt when a comment starting `// No check:` is on its line
//   or directly above its statement; the rest of that comment is its
//   reason, and the scan lists it.
//
// The parser reads names, not types: any `.still` counts as the check, and
// any `await`, whatever it waits for, as a wait.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:path/path.dart' as p;

/// A wait the scan exempted: where it is and the reason its comment gives.
class LateAnswerExemption {
  LateAnswerExemption(this.key, this.where, this.reason);

  /// `file Class.member`, with ` #2` and so on for a member's later ones.
  final String key;

  /// `file:line`.
  final String where;
  final String reason;

  @override
  String toString() => '$key ($where): $reason';
}

/// What the scan found in some source.
class LateAnswerScan {
  LateAnswerScan(this.waits, this.problems, this.exemptions);

  /// How many waits it read.
  final int waits;

  /// A wait whose answer may be used without the check, one line each.
  final List<String> problems;
  final List<LateAnswerExemption> exemptions;
}

/// Scans each Dart file under [dir] (generated `.g.dart` files aside, and
/// the files named in [skip], by their path under [dir]).
LateAnswerScan scanLateAnswers({
  String dir = 'lib/features/map',
  Set<String> skip = const {},
}) {
  var waits = 0;
  final problems = <String>[];
  final exemptions = <LateAnswerExemption>[];
  final files =
      Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.endsWith('.g.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final path = p.posix.joinAll(p.split(p.relative(file.path, from: dir)));
    if (skip.contains(path)) continue;
    final scan = scanLateAnswerSource(path, file.readAsStringSync());
    waits += scan.waits;
    problems.addAll(scan.problems);
    exemptions.addAll(scan.exemptions);
  }
  return LateAnswerScan(waits, problems, exemptions);
}

/// Scans one file's [source], at [path].
LateAnswerScan scanLateAnswerSource(String path, String source) {
  final unit = parseString(content: source, path: path).unit;
  final visitor = _WaitVisitor(path, unit, source.split('\n'));
  unit.accept(visitor);
  return LateAnswerScan(visitor.waits, visitor.problems, visitor.exemptions);
}

/// The waits in [member] (`Class.method`, as the scan names it) of
/// [source], in order: each await expression's source.
List<String> waitsIn(String source, String member) {
  final unit = parseString(content: source).unit;
  return [
    for (final node in _awaits(unit))
      if (memberOf(node) == member) node.toSource(),
  ];
}

/// [source] with the statement that follows wait [index] of [member]
/// removed: S05-18 AC3's mutations ("the check removed after …"). The
/// wait's awaited expression must contain [waitsFor], so a mutation can't
/// quietly move to another wait.
String withoutCheckAfter(
  String source, {
  required String member,
  required int index,
  required String waitsFor,
}) {
  final unit = parseString(content: source).unit;
  final waits = [
    for (final node in _awaits(unit))
      if (memberOf(node) == member) node,
  ];
  if (index >= waits.length) {
    throw StateError('$member has ${waits.length} waits, not ${index + 1}');
  }
  final wait = waits[index];
  if (!wait.expression.toSource().contains(waitsFor)) {
    throw StateError(
      '$member\'s wait $index is `${wait.toSource()}`, not $waitsFor',
    );
  }
  final statement = _statementOf(wait);
  final statements = switch (statement?.parent) {
    Block(:final statements) || SwitchMember(:final statements) => statements,
    _ => throw StateError('$member\'s wait $index is not in a block'),
  };
  final at = statements.indexOf(statement!);
  if (at + 1 >= statements.length) {
    throw StateError('$member\'s wait $index has no statement after it');
  }
  final next = statements[at + 1];
  return source.replaceRange(next.offset, next.end, '');
}

List<AwaitExpression> _awaits(CompilationUnit unit) {
  final found = <AwaitExpression>[];
  unit.accept(_AwaitCollector(found));
  return found;
}

class _AwaitCollector extends RecursiveAstVisitor<void> {
  _AwaitCollector(this.found);

  final List<AwaitExpression> found;

  @override
  void visitAwaitExpression(AwaitExpression node) {
    found.add(node);
    super.visitAwaitExpression(node);
  }
}

class _WaitVisitor extends RecursiveAstVisitor<void> {
  _WaitVisitor(this.path, this.unit, this.lines);

  final String path;
  final CompilationUnit unit;
  final List<String> lines;
  var waits = 0;
  final problems = <String>[];
  final exemptions = <LateAnswerExemption>[];
  final _exemptCounts = <String, int>{};

  int _line(int offset) => unit.lineInfo.getLocation(offset).lineNumber;

  @override
  void visitAwaitExpression(AwaitExpression node) {
    waits++;
    final member = memberOf(node);
    final where = '$path:${_line(node.offset)}';
    final statement = _statementOf(node);
    final reason = _exemption(node, statement);
    if (reason != null) {
      final base = '$path $member';
      final n = (_exemptCounts[base] ?? 0) + 1;
      _exemptCounts[base] = n;
      exemptions.add(
        LateAnswerExemption(n == 1 ? base : '$base #$n', where, reason),
      );
    } else if (statement != null) {
      for (final next in _after(node, statement)) {
        if (!_endsOrChecks(next)) {
          problems.add(
            '$where ($member): `${_short(node)}` is followed by '
            '`${_short(next)}`, not by `if (!asked.still) …` (D44)',
          );
        }
      }
    }
    super.visitAwaitExpression(node);
  }

  /// The reason of a `// No check:` comment on [node]'s line, or in the
  /// comment lines directly above [statement].
  String? _exemption(AwaitExpression node, Statement? statement) {
    const marker = '// No check:';
    final own = lines[_line(node.offset) - 1];
    final at = own.indexOf(marker);
    if (at >= 0) return own.substring(at + marker.length).trim();
    final first = _line((statement ?? node).offset) - 1;
    final comment = <String>[];
    for (var i = first - 1; i >= 0; i--) {
      final line = lines[i].trim();
      if (!line.startsWith('//')) break;
      comment.insert(0, line);
    }
    final start = comment.indexWhere((line) => line.startsWith(marker));
    if (start < 0) return null;
    return [
      comment[start].substring(marker.length).trim(),
      for (final line in comment.skip(start + 1)) line.substring(2).trim(),
    ].join(' ');
  }

  static String _short(AstNode node) {
    final text = node.toSource().replaceAll(RegExp(r'\s+'), ' ');
    return text.length > 60 ? '${text.substring(0, 57)}...' : text;
  }
}

/// The statement [node] is in, directly in a block or a `case`; null when
/// it is in an expression body (`=> await …`), which ends its function.
Statement? _statementOf(AstNode node) {
  for (AstNode? at = node.parent; at != null; at = at.parent) {
    if (at is FunctionBody) return null;
    if (at is Statement && (at.parent is Block || at.parent is SwitchMember)) {
      return at;
    }
  }
  return null;
}

/// The statements that can run first after the wait [node], in
/// [statement]; empty when the function ends.
List<Statement> _after(AwaitExpression node, Statement statement) {
  final next = <Statement>[];
  if (statement is ReturnStatement) return next;
  if (statement is IfStatement && _contains(statement.expression, node)) {
    next.addAll(_first(statement.thenStatement));
    final orElse = statement.elseStatement;
    next.addAll(orElse == null ? _continuation(statement) : _first(orElse));
  } else if (statement is SwitchStatement ||
      statement is ForStatement ||
      statement is WhileStatement ||
      statement is DoStatement) {
    // A wait in a loop's or a switch's head: read as unchecked, so it is
    // written another way or marked.
    next.add(statement);
  } else {
    next.addAll(_continuation(statement));
  }
  // A wait in a `try`'s body: each `catch` may run next.
  for (AstNode? at = statement.parent; at != null; at = at.parent) {
    if (at is FunctionBody) break;
    if (at is TryStatement && _contains(at.body, statement)) {
      for (final clause in at.catchClauses) {
        next.addAll(
          clause.body.statements.isEmpty
              ? _continuation(at)
              : _first(clause.body),
        );
      }
      break;
    }
  }
  return next;
}

bool _contains(AstNode outer, AstNode inner) =>
    inner.offset >= outer.offset && inner.end <= outer.end;

/// The first statement [statement] runs: itself, or a block's first.
List<Statement> _first(Statement statement) {
  if (statement is Block) {
    return statement.statements.isEmpty
        ? _continuation(statement)
        : _first(statement.statements.first);
  }
  return [statement];
}

/// What runs after [statement] ends normally, up to its function's end.
List<Statement> _continuation(Statement statement) {
  final parent = statement.parent;
  if (parent is Block) {
    final at = parent.statements.indexOf(statement);
    if (at + 1 < parent.statements.length) {
      return _first(parent.statements[at + 1]);
    }
    final owner = parent.parent;
    return switch (owner) {
      FunctionBody() => const [],
      // A loop runs its body again: read as unchecked.
      ForStatement() ||
      WhileStatement() ||
      DoStatement() => [owner as Statement],
      // A `catch`: after its `try`.
      CatchClause(:final parent?) => _continuation(parent as Statement),
      // A block of its own: after it.
      Block() || SwitchMember() => _continuation(parent),
      // An `if`'s branch, a `try`'s body or `finally`: after the statement.
      Statement() => _continuation(owner),
      _ => const [],
    };
  }
  if (parent is SwitchMember) {
    final at = parent.statements.indexOf(statement);
    if (at + 1 < parent.statements.length) {
      return _first(parent.statements[at + 1]);
    }
    return _continuation(parent.parent! as Statement);
  }
  return switch (parent) {
    ForStatement() ||
    WhileStatement() ||
    DoStatement() => [parent as Statement],
    Statement() => _continuation(parent),
    _ => const [],
  };
}

/// Whether [statement] is the check (an `if` whose condition reads
/// `….still`) or ends the function.
bool _endsOrChecks(Statement statement) {
  if (statement is ReturnStatement) return true;
  if (statement is ExpressionStatement &&
      (statement.expression is ThrowExpression ||
          statement.expression is RethrowExpression)) {
    return true;
  }
  if (statement is IfStatement) {
    var reads = false;
    statement.expression.accept(_StillFinder(() => reads = true));
    return reads;
  }
  return false;
}

class _StillFinder extends RecursiveAstVisitor<void> {
  _StillFinder(this.found);

  final void Function() found;

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name == 'still') found();
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name == 'still') found();
    super.visitPropertyAccess(node);
  }
}

/// The declaration [node] is in: `function`, `Class.method` or
/// `Mixin.method`.
String memberOf(AstNode node) {
  String? member;
  String? owner;
  for (AstNode? at = node.parent; at != null; at = at.parent) {
    switch (at) {
      case FunctionDeclaration() when at.parent is CompilationUnit:
        member ??= at.name.lexeme;
      case MethodDeclaration():
        member ??= at.name.lexeme;
      case ConstructorDeclaration():
        member ??= at.name?.lexeme ?? 'new';
      case VariableDeclaration()
          when at.parent?.parent is TopLevelVariableDeclaration ||
              at.parent?.parent is FieldDeclaration:
        member ??= at.name.lexeme;
      case ClassDeclaration():
        owner ??= at.namePart.typeName.lexeme;
      case MixinDeclaration():
        owner ??= at.name.lexeme;
      case ExtensionDeclaration():
        owner ??= at.name?.lexeme;
      default:
    }
  }
  return [?owner, member ?? '?'].join('.');
}
