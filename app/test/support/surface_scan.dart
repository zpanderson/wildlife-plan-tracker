// S04-43 AC5: finds, in lib/'s source with the analyzer's parser, every
// surface the user can open: each GoRoute with a builder, the router's
// not-found page (its errorBuilder), each page pushed with Navigator, and
// each call that opens a sheet (showModalBottomSheet, showBottomSheet,
// showCupertinoModalPopup) or a dialog (showDialog, showGeneralDialog,
// showAdaptiveDialog). The guard's list (system_bar_surfaces.dart) must
// name each one.
//
// The parser reads names, not types (S04-35 AC12): a call is matched by
// its name whatever its target, so `m.showDialog` through an import prefix
// is found as `showDialog` is, and so are `m.GoRoute` and
// `m.MaterialPageRoute`. A push is found when its target's source names
// the navigator (`Navigator.of(context)`, `navigator`, `m.Navigator`); a
// route pushed through a variable not named for the navigator stays
// outside the scan, since finding it needs type resolution.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:path/path.dart' as p;

/// What kind of surface a scan key names.
enum SurfaceKind { route, page, sheet, dialog }

/// A surface the scan found: its [key] (what the guard's list names),
/// where it is, and whether it passes `useSafeArea` other than `true`.
class FoundSurface {
  FoundSurface(this.kind, this.key, this.where, {this.unsafeArea});

  final SurfaceKind kind;
  final String key;
  final String where;

  /// The `useSafeArea:` argument's source when it isn't `true`, else null.
  final String? unsafeArea;

  @override
  String toString() => '$key ($where)';
}

/// Page routes a page can be pushed with.
const _pageRoutes = {
  'MaterialPageRoute',
  'CupertinoPageRoute',
  'PageRouteBuilder',
  'MaterialPage',
  'DialogRoute',
  'ModalBottomSheetRoute',
};

/// Navigator's methods that push a route.
const _pushes = {
  'push',
  'pushReplacement',
  'pushAndRemoveUntil',
  'restorablePush',
};

/// Flutter's own pages, opened with a function.
const _pageFunctions = {'showLicensePage'};

/// Apps whose `home:` is a page of its own (the restore's recovery screen).
const _apps = {'MaterialApp', 'WidgetsApp', 'CupertinoApp'};

/// The functions and methods that open a sheet or a dialog, by name.
const _modals = {
  'showModalBottomSheet': SurfaceKind.sheet,
  'showBottomSheet': SurfaceKind.sheet,
  'showCupertinoModalPopup': SurfaceKind.sheet,
  'showDialog': SurfaceKind.dialog,
  'showGeneralDialog': SurfaceKind.dialog,
  'showAdaptiveDialog': SurfaceKind.dialog,
};

/// A router's arguments that build its not-found page.
const _errorPages = {'errorBuilder', 'errorPageBuilder'};

/// Scans each Dart file under [libDir] (generated `.g.dart` files aside).
List<FoundSurface> scanSurfaces({String libDir = 'lib'}) {
  final found = <FoundSurface>[];
  final files =
      Directory(libDir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.endsWith('.g.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final path = p.posix.joinAll(p.split(p.relative(file.path, from: libDir)));
    found.addAll(scanSource(path, file.readAsStringSync()));
  }
  return found;
}

/// What AC5 refuses in [found], against the guard's [listed] scan keys: a
/// surface that isn't listed, a sheet or dialog that passes `useSafeArea`
/// other than `true`, and a listed key the scan no longer finds (so the
/// list can't keep a row for a surface that has gone or been renamed).
List<String> surfaceProblems(
  List<FoundSurface> found,
  Iterable<String> listed,
) {
  final keys = listed.toSet();
  return [
    for (final surface in found)
      if (!keys.contains(surface.key))
        '$surface is not on the guard\'s list (system_bar_surfaces.dart)',
    for (final surface in found)
      if (surface.unsafeArea case final value?)
        '$surface passes useSafeArea: $value',
    for (final key in keys)
      if (!found.any((s) => s.key == key))
        '"$key" is on the guard\'s list, but the scan finds no such surface',
  ];
}

/// The surfaces in one file's [source], at [path] under lib/.
List<FoundSurface> scanSource(String path, String source) {
  final unit = parseString(content: source, path: path).unit;
  final visitor = _SurfaceVisitor(path, unit);
  unit.accept(visitor);
  return visitor.found;
}

class _SurfaceVisitor extends RecursiveAstVisitor<void> {
  _SurfaceVisitor(this.path, this.unit);

  final String path;
  final CompilationUnit unit;
  final found = <FoundSurface>[];
  final _counts = <String, int>{};

  String _where(AstNode node) =>
      '$path:${unit.lineInfo.getLocation(node.offset).lineNumber}';

  void _add(SurfaceKind kind, String base, AstNode node, {String? unsafe}) {
    final n = (_counts[base] ?? 0) + 1;
    _counts[base] = n;
    found.add(
      FoundSurface(
        kind,
        n == 1 ? base : '$base #$n',
        _where(node),
        unsafeArea: unsafe,
      ),
    );
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // By name, whatever the target: `m.showDialog` through an import
    // prefix is `showDialog` (S04-35 AC12).
    final name = node.methodName.name;
    final args = node.argumentList;
    if (name == 'GoRoute') {
      _goRoute(node, args);
    } else if (name == 'GoRouter') {
      _router(node, args);
    } else if (_pageRoutes.contains(name)) {
      _page(node);
    } else if (_pushes.contains(name) && _onNavigator(node.target)) {
      // A push of a route built in the call is found as that route.
      final built = args.arguments.any(
        (arg) => _buildsPageRoute(arg.argumentExpression),
      );
      if (!built) _page(node);
    } else if (_pageFunctions.contains(name)) {
      _page(node);
    } else if (_apps.contains(name) && _named(args).containsKey('home')) {
      _page(node);
    } else if (_modals[name] case final kind?) {
      _add(
        kind,
        '${kind.name} $path ${_member(node)}',
        node,
        unsafe: _unsafeArea(args),
      );
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final name = node.constructorName.type.name.lexeme;
    if (name == 'GoRoute') {
      _goRoute(node, node.argumentList);
    } else if (name == 'GoRouter') {
      _router(node, node.argumentList);
    } else if (_pageRoutes.contains(name) ||
        (_apps.contains(name) &&
            _named(node.argumentList).containsKey('home'))) {
      _page(node);
    }
    super.visitInstanceCreationExpression(node);
  }

  void _page(AstNode node) =>
      _add(SurfaceKind.page, 'page $path ${_member(node)}', node);

  /// A router's not-found page (S04-35 AC12): `route errorBuilder`, then
  /// the file and the declaration the router is built in.
  void _router(AstNode node, ArgumentList args) {
    final named = _named(args);
    for (final builder in _errorPages) {
      final page = named[builder];
      if (page != null) {
        _add(
          SurfaceKind.route,
          'route errorBuilder $path ${_member(node)}',
          page,
        );
      }
    }
  }

  void _goRoute(AstNode node, ArgumentList args) {
    final named = _named(args);
    if (!named.containsKey('builder') && !named.containsKey('pageBuilder')) {
      return;
    }
    _add(SurfaceKind.route, 'route ${_routePath(node)}', node);
  }

  /// The route's path, after the paths of the GoRoutes it is nested in.
  String _routePath(AstNode node) {
    final paths = <String>[];
    AstNode? at = node;
    while (at != null) {
      final args = switch (at) {
        MethodInvocation(methodName: SimpleIdentifier(name: 'GoRoute')) =>
          at.argumentList,
        InstanceCreationExpression()
            when at.constructorName.type.name.lexeme == 'GoRoute' =>
          at.argumentList,
        _ => null,
      };
      if (args != null) {
        paths.insert(0, _named(args)['path']?.toSource() ?? '?');
      }
      at = at.parent;
    }
    return paths.join(' > ');
  }

  static Map<String, Expression> _named(ArgumentList args) => {
    for (final arg in args.arguments)
      if (arg is NamedArgument) arg.name.lexeme: arg.argumentExpression,
  };

  static String? _unsafeArea(ArgumentList args) {
    final value = _named(args)['useSafeArea'];
    if (value == null) return null;
    return value is BooleanLiteral && value.value ? null : value.toSource();
  }

  static bool _onNavigator(Expression? target) =>
      target != null && target.toSource().toLowerCase().contains('navigator');

  static bool _buildsPageRoute(Expression arg) {
    final name = switch (arg) {
      MethodInvocation() => arg.methodName.name,
      InstanceCreationExpression() => arg.constructorName.type.name.lexeme,
      _ => null,
    };
    return _pageRoutes.contains(name);
  }

  /// The declaration [node] is in: `function`, `Class.method`,
  /// `Class.field` or `variable`.
  static String _member(AstNode node) {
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
}
