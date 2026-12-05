// QA round 17 (v0.4.0): S04-14, "All properties", entering and leaving the
// Map tab's overview (D28). What the developer's tests in
// map_overview_test.dart and current_property_selector_test.dart leave
// open: a scan of every form of `lastPropertyId` in lib/, a restore's
// "already asked" clearing, a failed write, the order of the write and the
// overview's end when the stored id comes back late (as on a phone, where
// drift answers from another isolate), a tapped reminder over a changed
// form, system back on other tabs, properties down to one, and a link to
// another property's feature.
import 'dart:async';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_switcher_sheet.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/schedule_helpers.dart' show windowed;
import '../../support/system_bar_checks.dart';
import '../../support/system_bar_surfaces.dart' show GuardWorld;
import '../../support/test_app.dart';
import 'map_overview_test.dart'
    show
        allRow,
        enterOverview,
        expectPropertyMap,
        openSwitcher,
        overview,
        overviewFlag,
        sheetChecks,
        startA,
        startB,
        systemBack;
import 'property_picker_test.dart'
    show lastPropertyId, openHomeTab, placedB, sheetRow, twoRanches;

/// One identifier `lastPropertyId` in lib/'s code: the file and the
/// declaration it is in (`Class.member` or a top-level name).
typedef IdentifierUse = ({String path, String enclosing});

/// Every identifier named `lastPropertyId` in [unit], however it is
/// reached: `SettingKeys.lastPropertyId`, `keys.SettingKeys.lastPropertyId`
/// (an import prefix), plain `lastPropertyId` inside `SettingKeys`, or the
/// declaration itself. Comments are not code.
class _IdentifierFinder extends RecursiveAstVisitor<void> {
  _IdentifierFinder(this.path);

  final String path;
  final uses = <IdentifierUse>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'lastPropertyId' &&
        node.thisOrAncestorOfType<CommentReference>() == null) {
      uses.add((path: path, enclosing: _enclosing(node)));
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (node.name.lexeme == 'lastPropertyId') {
      uses.add((path: path, enclosing: '${_enclosing(node)} (declared)'));
    }
    super.visitVariableDeclaration(node);
  }

  static String _enclosing(AstNode node) {
    String? member;
    for (AstNode? at = node.parent; at != null; at = at.parent) {
      if (member == null) {
        if (at is FunctionDeclaration && at.parent is CompilationUnit) {
          return at.name.lexeme;
        }
        if (at is MethodDeclaration) member = at.name.lexeme;
        if (at is FieldDeclaration) {
          member = at.fields.variables.first.name.lexeme;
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

List<IdentifierUse> _scan(String path, String content) {
  final unit = parseString(content: content, throwIfDiagnostics: false).unit;
  final finder = _IdentifierFinder(path);
  unit.accept(finder);
  return finder.uses;
}

/// A local settings store whose writes fail, as a full disk would.
class _FailingSettings extends LocalSettingsRepository {
  _FailingSettings(super.db, {required super.clock});

  @override
  Future<void> setValues(Map<String, String> values) async =>
      throw StateError('disk full');
}

/// A local settings store whose writes wait for [gate].
class _GatedSettings extends LocalSettingsRepository {
  _GatedSettings(super.db, {required super.clock});

  final gate = Completer<void>();

  @override
  Future<void> setValues(Map<String, String> values) async {
    await gate.future;
    return super.setValues(values);
  }
}

/// [f]'s app with `lastPropertyId` coming back [delay] after each write,
/// as on a phone, where drift answers its watches from another isolate.
Future<void> pumpWithLateId(
  WidgetTester tester,
  FeatureTestApp f,
  Duration delay,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(
          tiles: f.tiles,
          surface: f.surface,
          location: f.location,
        ),
        lastPropertyIdProvider.overrideWith(
          (ref) => ref
              .watch(localSettingsRepositoryProvider)
              .watchValue(SettingKeys.lastPropertyId)
              .asyncMap((id) async {
                await Future<void>.delayed(delay);
                return id;
              }),
        ),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// What the Map tab shows this frame: "overview", a property's name, or
/// "spinner".
String mapShows(WidgetTester tester) {
  if (overview.evaluate().isNotEmpty) return 'overview';
  final name = find.descendant(
    of: find.byType(MapScreen),
    matching: find.byType(PropertyTitle),
  );
  if (name.evaluate().isEmpty) return 'spinner';
  return tester.widget<PropertyTitle>(name.first).name;
}

Finder get logForm => find.byType(EntryFormScreen);

/// The overview flag, read from the app's root, with a screen pushed over
/// the shell (its NavigationBar offstage).
bool anyFlag(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
        .read(mapOverviewProvider);

void main() {
  group('QA S04-14 AC1: one writer of lastPropertyId', () {
    test('QA S04-14 AC1: every identifier lastPropertyId in lib/ (any '
        'form: prefixed, import-prefixed or plain inside SettingKeys) is '
        'the declaration, the one write in CurrentPropertySelector.select '
        'and the read in watch_providers.dart', () {
      final files =
          Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      final uses = [
        for (final file in files)
          ..._scan(file.path.substring('lib/'.length), file.readAsStringSync()),
      ];
      expect(uses, [
        (
          path: 'core/app/current_property.dart',
          enclosing: 'CurrentPropertySelector.select',
        ),
        (
          path: 'core/data/repositories/local_settings_repository.dart',
          enclosing: 'SettingKeys.lastPropertyId (declared)',
        ),
        (
          path: 'core/data/watch_providers.dart',
          enclosing: 'lastPropertyIdProvider',
        ),
      ]);
    });

    test('QA S04-14 AC1: this scan sees the forms the developer\'s scan '
        '(SettingKeys.lastPropertyId as a PrefixedIdentifier) can\'t: an '
        'import prefix, and the key named plainly inside SettingKeys (for '
        'example added to clearedByRestore, which a restore removes)', () {
      final uses = _scan('x.dart', '''
import 'local_settings_repository.dart' as keys;
abstract final class SettingKeys {
  static const lastPropertyId = 'lastPropertyId';
  static const clearedByRestore = <String>[lastPropertyId];
}
Future<void> a(s) => s.remove(keys.SettingKeys.lastPropertyId);
/// Not code: [SettingKeys.lastPropertyId].
void b() {}
''');
      expect(uses, [
        (path: 'x.dart', enclosing: 'SettingKeys.lastPropertyId (declared)'),
        (path: 'x.dart', enclosing: 'SettingKeys.clearedByRestore'),
        (path: 'x.dart', enclosing: 'a'),
      ]);
    });

    test(
      'QA S04-14 AC1: a restore (S04-21) clears the phone\'s settings '
      'but never lastPropertyId: it isn\'t in clearedByRestore, and '
      'DeviceIdentity.renew leaves it as the restored database has it',
      () async {
        expect(SettingKeys.clearedByRestore, isNot(contains('lastPropertyId')));
        final app = TestApp();
        final a = await app.addProperty('Home Ranch');
        await app.setLastProperty(a.id);
        await DeviceIdentity(
          store: FakeDeviceIdStore(),
          settings: app.settings,
        ).renew();
        expect(await app.settings.getValue(SettingKeys.lastPropertyId), a.id);
      },
    );

    test('QA S04-14 AC1: a write that fails leaves the overview on and the '
        'current property as it was: nothing is half chosen', () async {
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      final b = await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          localSettingsRepositoryProvider.overrideWithValue(
            _FailingSettings(app.db, clock: app.clock),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(mapOverviewProvider.notifier).show();

      await expectLater(
        container.read(currentPropertySelectorProvider).select(b.id),
        throwsStateError,
      );
      expect(container.read(mapOverviewProvider), isTrue);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), a.id);
    });

    test('QA S04-14 AC1 (restore): the overview is not the database\'s: '
        'reopening the database, as a restore does, leaves the flag as it '
        'was', () async {
      final app = TestApp();
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      container.read(mapOverviewProvider.notifier).show();
      container
        ..invalidate(databaseProvider)
        ..invalidate(localSettingsRepositoryProvider)
        ..invalidate(lastPropertyIdProvider);
      expect(container.read(mapOverviewProvider), isTrue);
    });

    // Changed on 2026-12-04 for S04-16 AC9 (v0.4.0 observation 64): as
    // built, select threw Riverpod's UnmountedRefException ("after it has
    // been disposed") after the write and left the overview on. The
    // selector now takes the overview's notifier before the write and
    // skips the read-back when its provider was disposed meanwhile, so
    // select writes, ends the overview and returns.
    test('QA S04-14 AC1 (observation 64, changed for S04-16 AC9): when the '
        'selector\'s provider is rebuilt while select waits for its write '
        '(the settings provider changes, as a restore reopening the database '
        'makes it), select writes, ends the overview and returns with no '
        'exception', () async {
      final app = TestApp();
      final a = await app.addProperty('Home Ranch');
      final b = await app.addProperty('Bar B');
      await app.setLastProperty(a.id);
      final slow = _GatedSettings(app.db, clock: app.clock);
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          localSettingsRepositoryProvider.overrideWithValue(slow),
        ],
      );
      addTearDown(container.dispose);
      container.read(mapOverviewProvider.notifier).show();

      final selecting = container
          .read(currentPropertySelectorProvider)
          .select(b.id);
      container.invalidate(currentPropertySelectorProvider);
      container.read(currentPropertySelectorProvider);
      expect(container.read(mapOverviewProvider), isTrue);
      slow.gate.complete();
      await expectLater(selecting, completes);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), b.id);
      expect(container.read(mapOverviewProvider), isFalse);
    });
  });

  group('QA S04-14 AC4: the order of the write and the end', () {
    testWidgets('QA S04-14 AC4 (developer\'s reading 5, fixed in S04-15 '
        'for observation 63): when the stored id comes back 40 ms after the '
        'write, as on a phone, choosing Bar B from the overview keeps the '
        'overview until it is back, never shows Home Ranch\'s map, and ends '
        'on Bar B where mapStart says, with no error and no return to the '
        'overview', (tester) async {
      final (f, _, b, _, _) = await twoRanches();
      await pumpWithLateId(tester, f, const Duration(milliseconds: 40));
      await openMapTab(tester);
      await enterOverview(tester);
      final built = f.surface.built.length;

      await openSwitcher(tester);
      await tester.tap(sheetRow('Bar B'));
      final frames = <String>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 8));
        frames.add(mapShows(tester));
      }
      await tester.pumpAndSettle();

      // Was (as built, observation 63): Home Ranch's map first. Since
      // S04-15 the overview ends once the id is read back: the overview,
      // then Bar B, and never Home Ranch.
      expect(frames.first, 'overview');
      expect(frames.last, 'Bar B');
      expect(frames, isNot(contains('Home Ranch')));
      expect(frames.skipWhile((s) => s == 'overview'), everyElement('Bar B'));
      // Home Ranch's scene was never drawn on the way (its boundary).
      final drawn = f.surface.built.skip(built).map((s) => s.scene).toList();
      expect(drawn, isNotEmpty);
      expect(drawn.every((scene) => scene.boundary.isEmpty), isTrue);
      // Bar B ends where mapStart says.
      expect(f.surface.camera!.moves, [startB]);
      expect(overviewFlag(tester), isFalse);
      expect(await lastPropertyId(f.app), b.id);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-14 AC4: with the id back at once (drift in the '
        'test isolate), choosing Bar B from the overview never shows Home '
        'Ranch\'s map', (tester) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      await openSwitcher(tester);
      await tester.tap(sheetRow('Bar B'));
      final frames = <String>[];
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 8));
        frames.add(mapShows(tester));
      }
      await tester.pumpAndSettle();
      expect(frames, everyElement('Bar B'));
    });
  });

  group('QA S04-14 AC4: a tapped reminder over a changed form', () {
    Future<(FeatureTestApp, Property, Property, String)>
    ranchesWithPlan() async {
      final (f, a, b, _, _) = await twoRanches();
      final (_, [practice]) = await f.app.addPlan(
        a.id,
        practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
      );
      return (f, a, b, practice.practiceKey);
    }

    Future<void> changedLogForm(WidgetTester tester, String key) async {
      // Home's "Log work": no propertyId, so nothing is selected.
      await pushTo(tester, AppRoutes.logPractice(key));
      expect(logForm, findsOneWidget);
      final notes = find.widgetWithText(TextFormField, 'Notes');
      await tester.ensureVisible(notes);
      await tester.pumpAndSettle();
      await tester.enterText(notes, 'Half done');
      await tester.pump();
    }

    String payload(String propertyId) => notificationPayload(
      route: '/home?propertyId=$propertyId',
      fireAt: DateTime.utc(2026, 12, 10, 8),
    );

    testWidgets('QA S04-14 AC4: overview on, a changed "Log work" form open, '
        'a reminder for Bar B tapped: "Keep editing" keeps the form, the '
        'current property and the overview', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      addTearDown(tester.view.reset);
      final (f, a, b, key) = await ranchesWithPlan();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      await openHomeTab(tester);
      await changedLogForm(tester, key);
      expect(anyFlag(tester), isTrue);

      f.app.notifications.tap(payload(b.id));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(logForm, findsOneWidget);
      expect(anyFlag(tester), isTrue);
      expect(await lastPropertyId(f.app), a.id);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-14 AC4: the same, "Discard": Home opens for Bar B '
        'and the overview ends; the Map tab shows Bar B where mapStart '
        'says', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      addTearDown(tester.view.reset);
      final (f, _, b, key) = await ranchesWithPlan();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      final overviewCamera = f.surface.camera;
      await openHomeTab(tester);
      await changedLogForm(tester, key);

      f.app.notifications.tap(payload(b.id));
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(logForm, findsNothing);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(await lastPropertyId(f.app), b.id);
      expect(anyFlag(tester), isFalse);
      await openMapTab(tester);
      expectPropertyMap(
        tester,
        f,
        name: 'Bar B',
        start: startB,
        overviewCamera: overviewCamera,
      );
    });
  });

  group('QA S04-14 AC4: system back on the other tabs', () {
    for (final tab in ['Home', 'Entries', 'Properties']) {
      testWidgets('QA S04-14 AC4 (developer\'s reading 3): on $tab, system '
          'back does what it does without the overview, and the overview '
          'stays', (tester) async {
        final popped = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'SystemNavigator.pop') popped.add(call.method);
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        final (f, _, _, _, _) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);

        // Without the overview.
        await tester.tap(navTab(tab));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        final without = [...popped];
        final indexWithout = tester
            .widget<NavigationBar>(find.byType(NavigationBar))
            .selectedIndex;
        popped.clear();

        await openMapTab(tester);
        await enterOverview(tester);
        await tester.tap(navTab(tab));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(popped, without);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          indexWithout,
        );
        expect(overviewFlag(tester), isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('QA S04-14 AC4: on the Map tab, the first system back ends '
        'the overview and the next does what it did before S04-14', (
      tester,
    ) async {
      final popped = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') popped.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await systemBack(tester);
      final before = [...popped];
      popped.clear();

      await openMapTab(tester);
      await enterOverview(tester);
      await systemBack(tester);
      expect(popped, isEmpty);
      expect(overview, findsNothing);
      await systemBack(tester);
      expect(popped, before);
    });
  });

  group('QA S04-14 AC2, AC3: properties down to one while it shows', () {
    testWidgets('QA S04-14 AC2 (developer\'s reading 2): Bar B deleted while '
        'the overview shows: the overview stays, its sheet has no "All '
        'properties" and its check is on Home Ranch; choosing Home Ranch '
        'ends it', (tester) async {
      final (f, a, b, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);

      await (f.db.update(
        f.db.properties,
      )..where((row) => row.id.equals(b.id))).write(
        PropertiesCompanion(deletedAt: Value(DateTime.utc(2026, 12, 4))),
      );
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      expect(appBarText(allPropertiesLabel), findsOneWidget);

      await openSwitcher(tester);
      expect(allRow, findsNothing);
      expect(sheetChecks, findsOneWidget);
      expect(
        find.descendant(
          of: sheetRow('Home Ranch'),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      await tester.tap(sheetRow('Home Ranch'));
      await tester.pumpAndSettle();
      expectPropertyMap(tester, f, name: 'Home Ranch', start: startA);
      expect(await lastPropertyId(f.app), a.id);
    });
  });

  group('QA S04-14 AC5: a link to another property\'s feature', () {
    testWidgets('QA S04-14 AC5: from the overview (Home Ranch current), an '
        'entry of Bar B\'s "Location on map" opens Bar B\'s map with the '
        'feature\'s sheet; the overview ends and Bar B is current', (
      tester,
    ) async {
      final (f, _, b, _, _) = await twoRanches();
      final well = await f.feeder(b.id, 'Well 2', at: placedB);
      final entry = await f.app.logWork(
        propertyId: b.id,
        activity: Activity.supplementalWater,
        description: 'Checked the well',
        date: DateTime.utc(2026, 7, 1),
      );
      await f.links.setFeatures(entry.id, [well.id]);
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Well 2'));
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      expect(overviewFlag(tester), isFalse);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FeatureSheet),
          matching: find.text('Well 2'),
        ),
        findsOneWidget,
      );
      expect(await lastPropertyId(f.app), b.id);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-14 AC3: the title with a very long property name', () {
    testWidgets('QA S04-14 AC3: Home Ranch renamed to 120 characters: the '
        'overview\'s title still reads "All properties", the sheet opens '
        'with no overflow, and choosing Bar B ends the overview', (
      tester,
    ) async {
      final (f, a, _, _, _) = await twoRanches();
      final long = 'Long ' * 24;
      await (f.db.update(f.db.properties)..where((row) => row.id.equals(a.id)))
          .write(PropertiesCompanion(name: Value(long.trim())));
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      expect(appBarText(allPropertiesLabel), findsOneWidget);
      await openSwitcher(tester);
      expect(allRow, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(sheetRow('Bar B'));
      await tester.pumpAndSettle();
      expect(overviewFlag(tester), isFalse);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-14 and S04-43: the sheet over the overview', () {
    testWidgets('QA S04-14 AC3, S04-43 AC1: "Switch property" opened from '
        'the overview\'s title (two properties, "All properties" first and '
        'checked): its controls lie above the 48 dp system bar and a tap '
        'reaches the last', (tester) async {
      const view = GuardView.phone;
      await view.apply(tester);
      final world = await GuardWorld.seed();
      await world.pump(tester);
      await tester.tap(navTab('Map'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PropertyTitle).first);
      await tester.pumpAndSettle();
      await tester.tap(allRow);
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      await tester.tap(find.byType(PropertyTitle).first);
      await tester.pumpAndSettle();
      expect(find.byType(PropertySwitcherSheet), findsOneWidget);
      expect(
        find.descendant(of: allRow, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
      await expectClearOfBar(
        tester,
        view,
        surface: 'Switch property over the overview',
      );
    });
  });
}
