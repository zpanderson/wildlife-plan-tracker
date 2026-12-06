// S04-14 AC1 and AC6 (unit): `lastPropertyId` has one writer, which ends
// the Map tab's overview (D28, overview design 4.1, finding V1), and the
// overview is never stored. The screens' side is in
// test/features/map/map_overview_test.dart.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/current_property.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';

import '../../support/test_app.dart';

/// One use of `SettingKeys.lastPropertyId` in lib/'s code (comments
/// aside): the file, the function or method it is in (`Class.method`), and
/// how it is used: the name of the call it is an argument of, or the kind
/// of node it sits in.
typedef KeyUse = ({String path, String enclosing, String use});

/// The calls that only read a setting.
const readCalls = {'getValue', 'watchValue'};

/// Every use of `SettingKeys.lastPropertyId` in lib/, and every string
/// literal 'lastPropertyId', by a parse (no resolving).
({List<KeyUse> uses, List<String> literals}) scanLastPropertyId() {
  final uses = <KeyUse>[];
  final literals = <String>[];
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
    final unit = parseString(
      content: file.readAsStringSync(),
      path: file.absolute.path,
      throwIfDiagnostics: false,
    ).unit;
    final finder = _KeyFinder(path);
    unit.accept(finder);
    uses.addAll(finder.uses);
    literals.addAll(finder.literals);
  }
  return (uses: uses, literals: literals);
}

class _KeyFinder extends RecursiveAstVisitor<void> {
  _KeyFinder(this.path);

  final String path;
  final uses = <KeyUse>[];
  final literals = <String>[];

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.prefix.name == 'SettingKeys' &&
        node.identifier.name == 'lastPropertyId' &&
        node.thisOrAncestorOfType<CommentReference>() == null) {
      uses.add((path: path, enclosing: _enclosing(node), use: _use(node)));
    }
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (node.value == 'lastPropertyId') {
      literals.add('$path ${_enclosing(node)}');
    }
    super.visitSimpleStringLiteral(node);
  }

  /// The call [node] is an argument of, or the kind of node it is in.
  static String _use(AstNode node) {
    final parent = node.parent;
    if (parent is ArgumentList) {
      final call = parent.parent;
      if (call is MethodInvocation) return call.methodName.name;
      return 'another call';
    }
    if (parent is MapLiteralEntry) return 'a map entry';
    if (parent is VariableDeclaration) return 'a variable';
    return 'another use';
  }

  static String _enclosing(AstNode node) {
    String? member;
    for (AstNode? at = node.parent; at != null; at = at.parent) {
      if (member == null) {
        if (at is FunctionDeclaration && at.parent is CompilationUnit) {
          return at.name.lexeme;
        }
        if (at is MethodDeclaration) member = at.name.lexeme;
        if (at is FieldDeclaration || at is ConstructorDeclaration) {
          member = '(field or constructor)';
        }
        if (at is TopLevelVariableDeclaration) {
          return at.variables.variables.first.name.lexeme;
        }
      }
      if (at is ClassDeclaration) {
        return '${at.namePart.typeName.lexeme}.${member ?? '?'}';
      }
    }
    return member ?? '(top level)';
  }
}

/// Every row of every table, by table name.
Future<Map<String, List<Map<String, Object?>>>> snapshot(
  AppDatabase db,
) async => {
  for (final table in db.allTables)
    table.actualTableName: [
      for (final row
          in await db
              .customSelect('SELECT * FROM "${table.actualTableName}"')
              .get())
        row.data,
    ],
};

void main() {
  group('S04-14 AC1: one writer of lastPropertyId', () {
    test('S04-14 AC1: lib/ writes SettingKeys.lastPropertyId in one file, '
        'by one function: CurrentPropertySelector.select in '
        'core/app/current_property.dart; every other use only reads it', () {
      final (:uses, :literals) = scanLastPropertyId();
      // The scan finds the uses it should: the write and the read.
      expect(uses, isNotEmpty);
      final writes = [
        for (final use in uses)
          if (!readCalls.contains(use.use)) use,
      ];
      expect(writes, [
        (
          path: 'core/app/current_property.dart',
          enclosing: 'CurrentPropertySelector.select',
          use: 'setValue',
        ),
      ]);
      final reads = uses.where((use) => readCalls.contains(use.use));
      expect(
        {for (final read in reads) read.path},
        {'core/data/watch_providers.dart'},
      );
      // No one writes the key by its text: it is spelled once, where
      // SettingKeys declares it.
      expect(literals, [
        'core/data/repositories/local_settings_repository.dart '
            'SettingKeys.(field or constructor)',
      ]);
    });

    test('S04-14 AC1: the scan sees a write hidden in a map, a variable or '
        'a raw call, so the check above would fail on one', () {
      final unit = parseString(
        content: '''
Future<void> a(s) => s.setValues({SettingKeys.lastPropertyId: 'x'});
Future<void> b(s) { final key = SettingKeys.lastPropertyId; return s.setValue(key, 'x'); }
Future<void> c(s) => s.remove(SettingKeys.lastPropertyId);
Future<void> d(s) => s.getValue(SettingKeys.lastPropertyId);
/// Not code: [SettingKeys.lastPropertyId].
class E { Future<void> f(s) => s.setValue('lastPropertyId', 'x'); }
''',
        throwIfDiagnostics: false,
      ).unit;
      final finder = _KeyFinder('x.dart');
      unit.accept(finder);
      expect(finder.uses, [
        (path: 'x.dart', enclosing: 'a', use: 'a map entry'),
        (path: 'x.dart', enclosing: 'b', use: 'a variable'),
        (path: 'x.dart', enclosing: 'c', use: 'remove'),
        (path: 'x.dart', enclosing: 'd', use: 'getValue'),
      ]);
      expect(finder.literals, ['x.dart E.f']);
    });

    test('S04-14 AC1: every way of choosing a property goes through it: the '
        'switcher sheet, the Properties tab, a new property saved, the entry '
        "form's save, the Agenda's route and OpensForProperty call "
        "selectCurrentProperty, and the router's /home?propertyId= calls the "
        'selector', () {
      String code(String path) =>
          File('lib/$path').readAsStringSync().replaceAll(RegExp(r'//.*'), '');
      for (final path in [
        'core/widgets/property_switcher_sheet.dart',
        'features/properties/properties_screen.dart',
        'features/properties/property_form_screen.dart',
        'features/log/entry_form_screen.dart',
        'features/schedule/agenda_screen.dart',
        'core/app/property_route.dart',
      ]) {
        expect(
          code(path),
          contains('selectCurrentProperty(ref, '),
          reason: path,
        );
      }
      final app = code('app.dart');
      expect(
        app,
        contains(
          'await ref.read(currentPropertySelectorProvider).select(propertyId);',
        ),
      );
      expect(app, isNot(contains('lastPropertyId')));
      // selectCurrentProperty is the selector for a WidgetRef.
      expect(
        code('core/app/current_property.dart'),
        contains('ref.read(currentPropertySelectorProvider).select(id)'),
      );
    });

    test('S04-14 AC1: the selector writes the id first, then ends the '
        'overview', () async {
      final db = newTestDatabase();
      final settings = LocalSettingsRepository(
        db,
        clock: () => DateTime.utc(2026, 12, 4),
      );
      final storedWhenEnded = <String?>[];
      // Changed on 2026-12-04 for S04-16 AC9 (QA observations 64 and 71):
      // `endOverview` now gives the function that ends the overview, which
      // `select` takes before the write; what is checked is unchanged.
      final selector = CurrentPropertySelector(
        settings: settings,
        endOverview: () =>
            () async =>
                storedWhenEnded.add(await settings.getValue('lastPropertyId')),
      );
      await selector.select('property-b');
      await pumpEventQueue();
      expect(storedWhenEnded, ['property-b']);
      await selector.select('property-b');
      await pumpEventQueue();
      expect(storedWhenEnded, ['property-b', 'property-b']);
    });

    test('S04-14 AC1: with the overview on, selecting a property ends it, '
        'the one already current included', () async {
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      final b = await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      final selector = container.read(currentPropertySelectorProvider);

      for (final id in [a.id, b.id, b.id]) {
        container.read(mapOverviewProvider.notifier).show();
        expect(container.read(mapOverviewProvider), isTrue);
        await selector.select(id);
        expect(container.read(mapOverviewProvider), isFalse, reason: id);
        expect(await app.settings.getValue(SettingKeys.lastPropertyId), id);
      }
    });
  });

  group('S04-14 AC6: nothing about the overview is stored', () {
    test('S04-14 AC6: the flag starts off; showing and ending it writes '
        'nothing to local_settings or any other table; a new run starts '
        'off again', () async {
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final before = await snapshot(app.db);
      expect(before['local_settings'], isNotEmpty);

      final run = ProviderContainer(overrides: app.overrides);
      expect(run.read(mapOverviewProvider), isFalse);
      run.read(mapOverviewProvider.notifier).show();
      expect(run.read(mapOverviewProvider), isTrue);
      await pumpEventQueue();
      expect(await snapshot(app.db), before);
      run.dispose();

      // The app restarted while the overview showed.
      final next = ProviderContainer(overrides: app.overrides);
      addTearDown(next.dispose);
      expect(next.read(mapOverviewProvider), isFalse);
      expect(await snapshot(app.db), before);
    });
  });

  group('S05-20: D25\'s one function asks the map\'s tools (D43)', () {
    /// The app's selector, with a tool on [toolOn] holding unsaved work
    /// while `holding` is true, answering [answer]; [log] records its
    /// questions.
    Future<
      ({
        TestApp app,
        ProviderContainer container,
        String a,
        String b,
        List<String> log,
      })
    >
    world({required bool answer}) async {
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      final b = await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      final log = <String>[];
      var holding = true;
      container
          .read(toolGuardsProvider)
          .register(
            Object(),
            ToolGuard(
              propertyId: () => a.id,
              holds: () => holding,
              ask: () async {
                log.add('ask');
                if (answer) holding = false;
                return answer;
              },
            ),
          );
      return (app: app, container: container, a: a.id, b: b.id, log: log);
    }

    test('S05-20 AC1, AC3: select asks first; "Discard" writes the choice '
        'and ends the overview, and is true', () async {
      final w = await world(answer: true);
      w.container.read(mapOverviewProvider.notifier).show();
      final selector = w.container.read(currentPropertySelectorProvider);
      expect(await selector.select(w.b), isTrue);
      expect(w.log, ['ask']);
      expect(await w.app.settings.getValue(SettingKeys.lastPropertyId), w.b);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('S05-20 AC2: "Keep editing" writes nothing, leaves the overview as '
        'it was, and is false', () async {
      final w = await world(answer: false);
      w.container.read(mapOverviewProvider.notifier).show();
      final selector = w.container.read(currentPropertySelectorProvider);
      expect(await selector.select(w.b), isFalse);
      expect(w.log, ['ask']);
      expect(await w.app.settings.getValue(SettingKeys.lastPropertyId), w.a);
      expect(w.container.read(mapOverviewProvider), isTrue);
    });

    test('S05-20 AC4: the property the tool runs on asks nothing', () async {
      final w = await world(answer: false);
      final selector = w.container.read(currentPropertySelectorProvider);
      expect(selector.askBefore(w.a), isNull);
      expect(await selector.select(w.a), isTrue);
      expect(w.log, isEmpty);
    });

    test('S05-20 AC7: once asked by `askBefore` ("Discard"), select asks '
        'nothing more', () async {
      final w = await world(answer: true);
      final selector = w.container.read(currentPropertySelectorProvider);
      expect(await selector.askBefore(w.b), isTrue);
      expect(selector.askBefore(w.b), isNull);
      expect(await selector.select(w.b), isTrue);
      expect(w.log, ['ask']);
    });

    test('S05-20: a selector made without the tools (tests\' overrides) '
        'asks nothing', () async {
      final db = newTestDatabase();
      final settings = LocalSettingsRepository(
        db,
        clock: () => DateTime.utc(2026, 12, 6),
      );
      final selector = CurrentPropertySelector(
        settings: settings,
        endOverview: () => () {},
      );
      expect(selector.askBefore('property-b'), isNull);
      expect(await selector.select('property-b'), isTrue);
      expect(await settings.getValue('lastPropertyId'), 'property-b');
    });
  });
}
