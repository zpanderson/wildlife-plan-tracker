// QA, S04-9 AC5 (QA round 4's first note): on the analyzer's resolved
// code, no parameter in lib/ whose type is `SymbolChoices` can be left
// out by a caller: none has a default value and none is optional. The
// developer's scan reads the text (`SymbolChoices x =` and
// `this.symbolChoices`); this one also sees `this.choices = …`,
// `super.choices = …`, an optional `SymbolChoices?` and a typedef'd or
// differently spaced declaration, by what each parameter resolves to. A
// probe file in an overlay proves it finds each form.
//
// The analyzer is a dev dependency (publisher tools.dart.dev).
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _probePath = 'lib/core/map/zz_symbol_choices_probe.dart';

const _probe = '''
import '../domain/map/symbol_library.dart';

class _Base {
  _Base({this.choices = SymbolChoices.none});
  final SymbolChoices choices;
}

class BadThis {
  BadThis({this.choices = SymbolChoices.none});
  final SymbolChoices choices;
}

class BadSuper extends _Base {
  BadSuper({super.choices = SymbolChoices.none});
}

class BadPositional {
  BadPositional([this.choices = SymbolChoices.none]);
  final SymbolChoices choices;
}

void badTyped({SymbolChoices   choices  =  SymbolChoices.none}) {}
void badOptionalNullable({SymbolChoices? choices}) {}
void badOptionalPositional([SymbolChoices? choices]) {}

class Good {
  Good({required this.choices});
  final SymbolChoices choices;
}

void goodRequired({required SymbolChoices choices}) {}
void goodPositional(SymbolChoices choices) {}
''';

/// The probe's parameters the scan must find, by enclosing name.
const _probeBad = {
  '_Base',
  'BadThis',
  'BadSuper',
  'BadPositional',
  'badTyped',
  'badOptionalNullable',
  'badOptionalPositional',
};

class _Finder extends RecursiveAstVisitor<void> {
  final found = <String>[];
  var count = 0;

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final parameter in node.parameters) {
      final element = parameter.declaredFragment?.element;
      if (element == null) continue;
      if (element.type.element?.name != 'SymbolChoices') continue;
      count++;
      if (element.hasDefaultValue || element.isOptional) {
        found.add(_owner(node));
      }
    }
    super.visitFormalParameterList(node);
  }

  static String _owner(AstNode node) {
    for (AstNode? n = node; n != null; n = n.parent) {
      if (n is ConstructorDeclaration) {
        final owner = n.thisOrAncestorOfType<ClassDeclaration>();
        return owner?.namePart.typeName.lexeme ?? '?';
      }
      if (n is FunctionDeclaration) return n.name.lexeme;
      if (n is MethodDeclaration) return n.name.lexeme;
    }
    return '?';
  }
}

void main() {
  late Map<String, _Finder> byFile;

  setUpAll(() async {
    final lib = p.normalize(p.absolute('lib'));
    final probe = p.normalize(p.absolute(_probePath));
    final provider = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE)
      ..setOverlay(probe, content: _probe, modificationStamp: 0);
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ??
        p.dirname(p.dirname(p.dirname(Platform.resolvedExecutable)));
    final collection = AnalysisContextCollection(
      includedPaths: [lib],
      resourceProvider: provider,
      sdkPath: p.join(flutterRoot, 'bin', 'cache', 'dart-sdk'),
    );
    byFile = {};
    for (final context in collection.contexts) {
      for (final file in {...context.contextRoot.analyzedFiles(), probe}) {
        if (!file.endsWith('.dart') || file.endsWith('.g.dart')) continue;
        final result = await context.currentSession.getResolvedUnit(file);
        if (result is! ResolvedUnitResult) continue;
        final path = p.posix.joinAll(
          p.split(p.relative(file, from: p.dirname(lib))),
        );
        if (path == _probePath) {
          expect(
            [
              for (final d in result.diagnostics)
                if (d.severity.name == 'ERROR') d.message,
            ],
            isEmpty,
            reason: 'the probe compiles',
          );
        }
        final finder = _Finder();
        result.unit.accept(finder);
        byFile[path] = finder;
      }
    }
  });

  test('QA S04-9 AC5: the scan finds every way to let a caller leave '
      'SymbolChoices out (the probe)', () {
    final probe = byFile[_probePath]!;
    expect(probe.found.toSet(), _probeBad);
    expect(probe.count, _probeBad.length + 3);
  });

  test('QA S04-9 AC5: no SymbolChoices parameter in lib/ has a default value '
      'or is optional, so every caller names the choices', () {
    final files = byFile.keys.where((f) => f != _probePath).toList();
    expect(files.length, greaterThan(50));
    expect({
      for (final f in files)
        if (byFile[f]!.found.isNotEmpty) f: byFile[f]!.found,
    }, isEmpty);
    // The scan sees the real parameters: buildMapScene's, the legend's,
    // the filter sheet's and movingScenePoint's at least.
    final seen = files.where((f) => byFile[f]!.count > 0).toSet();
    expect(
      seen,
      containsAll([
        'lib/core/map/map_scene.dart',
        'lib/features/map/legend_card.dart',
        'lib/features/map/filters_sheet.dart',
        'lib/features/map/move_point.dart',
      ]),
    );
  });
}
