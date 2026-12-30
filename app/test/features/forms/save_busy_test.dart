// S04-34 AC9 and AC10 on the property form, the feature form, the chore
// editor and the practice editor: a failed Save's write says so, and from
// the tap on Save until its save ends the form passes `busy` to its guard,
// so Back and a tapped reminder show "Saving… The form closes when it's
// saved." instead of "Discard changes?". Writes are held, or refused, by
// fake repositories. S04-47 AC2 (added 2026-12-05): a reminder whose route
// is pushed is dropped the same way, Add property's included until it has
// gone Home.
//
// Since S05-19 (2026-12-05) each form's session (D42) is busy instead of
// the form passing `busy`; these tests are unchanged. S05-19 AC9 adds Log
// work for another property, and QA round 27's
// `s04_47_add_property_round27_qa_test.dart` is merged here (review R6,
// merge on touch) as the group "QA S04-47 AC2 (round 27)".
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart'
    show CurrentPropertySelector, currentPropertySelectorProvider;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/property_service.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart'
    show ShownDates;
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/features/import/practice_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart'
    show propertySaveFailedMessage;
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart';

import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/plan_edit_helpers.dart';
import '../../support/property_helpers.dart'
    as property
    show textIn, typeIn, tapHomeMenu, useScreenSize;
import '../../support/schedule_helpers.dart'
    show routerOf, scheduleApp, windowed;
import '../../support/test_app.dart';
import '../import/practice_editor_discard_test.dart'
    as practice
    show textIn, typeIn, waterChecks;
import '../import/practice_years_test.dart' show appWithDraft;
import '../map/add_point_test.dart' show choose, nameField, typeField;
import '../map/feature_form_discard_test.dart' show feederOnPlan, textOf;
import '../map/feature_form_discard_test.dart' as feature show typeIn;
import '../schedule/chore_editor_discard_test.dart'
    show nameText, plannedChores, typeName;
import '../schedule/chores_screen_test.dart' show openChores, storedChores;

/// A write that can be held until [gate] completes, and then refused with
/// [error].
mixin _Hold {
  Completer<void>? gate;
  Object? error;
  var writes = 0;

  Future<void> hold() async {
    writes++;
    final wait = gate;
    if (wait != null) await wait.future;
    final refusal = error;
    if (refusal != null) throw refusal;
  }
}

class _HeldPropertyService extends PropertyService with _Hold {
  _HeldPropertyService(TestApp app)
    : super(
        db: app.db,
        properties: app.properties,
        ownerRepository: app.owners,
        accountRepository: app.accounts,
      );

  @override
  Future<Property> save({
    String? propertyId,
    required PropertyFields fields,
    List<OwnerFields> owners = const [],
    List<AccountFields> accounts = const [],
  }) async {
    await hold();
    return super.save(
      propertyId: propertyId,
      fields: fields,
      owners: owners,
      accounts: accounts,
    );
  }
}

class _HeldReminders extends ReminderRepository with _Hold {
  _HeldReminders(TestApp app)
    : super(
        app.db,
        clock: app.clock,
        currentUserId: app.settings.currentUserId,
      );

  @override
  Future<Reminder> add(ReminderFields fields) async {
    await hold();
    return super.add(fields);
  }

  @override
  Future<Reminder> update(String id, ReminderFields fields) async {
    await hold();
    return super.update(id, fields);
  }
}

class _HeldPlans extends PlanRepository with _Hold {
  _HeldPlans(TestApp app)
    : super(
        app.db,
        clock: app.clock,
        currentUserId: app.settings.currentUserId,
      );

  @override
  Future<PlannedPractice> addPractice(
    String versionId,
    PracticeFields fields, {
    Iterable<String> placeIds = const [],
  }) async {
    await hold();
    return super.addPractice(versionId, fields, placeIds: placeIds);
  }

  @override
  Future<PlannedPractice> updatePractice(
    String id,
    PracticeFields fields, {
    Iterable<String>? placeIds,
  }) async {
    await hold();
    return super.updatePractice(id, fields, placeIds: placeIds);
  }
}

/// S15-5 (2026-12-25): the feature form writes through the service, in one
/// transaction with what the place is used for, so the hold is before that:
/// inside it, every other read of the database would wait too. Was a
/// `MapFeatureRepository`.
class _HeldFeatures extends FeatureService with _Hold {
  _HeldFeatures(TestApp app)
    : super(
        db: app.db,
        features: MapFeatureRepository(
          app.db,
          clock: app.clock,
          currentUserId: app.settings.currentUserId,
        ),
        photos: PhotoRepository(
          app.db,
          clock: app.clock,
          currentUserId: app.settings.currentUserId,
        ),
      );

  @override
  Future<StoredMapFeature> add(
    String propertyId,
    MapFeatureFields fields, {
    DateTime? since,
    DateTime? takenDown,
    Set<String> usedFor = const {},
    Map<String, String?> facts = const {},
  }) async {
    await hold();
    return super.add(
      propertyId,
      fields,
      since: since,
      takenDown: takenDown,
      usedFor: usedFor,
      facts: facts,
    );
  }

  @override
  Future<StoredMapFeature> update(
    String featureId,
    MapFeatureFields fields, {
    ShownDates? firstPlace,
    DateTime? since,
    Set<String>? usedFor,
    Map<String, String?> facts = const {},
  }) async {
    await hold();
    return super.update(
      featureId,
      fields,
      firstPlace: firstPlace,
      since: since,
      usedFor: usedFor,
      facts: facts,
    );
  }
}

/// One form open with a change, its write held or refused by [held].
class _Open {
  _Open({
    required this.app,
    required this.held,
    required this.current,
    required this.other,
    required this.text,
    required this.change,
    required this.isSaved,
    this.result,
  });

  final TestApp app;
  final _Hold held;

  /// The current property, and another one a reminder can name.
  final String current;
  final String other;

  /// The changed field's text now, and a change to it.
  final String Function(WidgetTester tester) text;
  final Future<void> Function(WidgetTester tester, String text) change;

  /// Whether the change typed when the form opened is stored.
  final Future<bool> Function() isSaved;

  /// What the form's route returned, for the feature form.
  final Future<Object?>? result;
}

/// How each form is opened, and what it shows.
class _Form {
  const _Form({
    required this.name,
    required this.screen,
    required this.typed,
    required this.failed,
    required this.under,
    required this.open,
  });

  final String name;
  final Type screen;

  /// The text typed when it opens.
  final String typed;

  /// AC9's message.
  final String failed;

  /// What shows once the form has closed.
  final Finder Function() under;

  final Future<_Open> Function(WidgetTester tester) open;
}

/// Pumps [app] with [extra] overrides.
Future<void> _pump(
  WidgetTester tester,
  TestApp app,
  List<Override> extra,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...app.overrides, ...extra],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

final _forms = [
  _Form(
    name: 'the property form (Edit)',
    screen: PropertyFormScreen,
    typed: 'Home Ranch East',
    failed: propertySaveFailedMessage,
    under: () => appBarText('Home Ranch East'),
    open: (tester) async {
      final app = TestApp();
      final home = await app.propertyService.save(
        fields: const PropertyFields(name: 'Home Ranch', totalAcres: 1250),
      );
      final creek = await app.addProperty('Creek Place');
      await app.setLastProperty(home.id);
      final held = _HeldPropertyService(app);
      property.useScreenSize(tester, height: 3000);
      await _pump(tester, app, [
        propertyServiceProvider.overrideWithValue(held),
      ]);
      await property.tapHomeMenu(tester, 'Edit property');
      await property.typeIn(tester, 'Name', 'Home Ranch East');
      return _Open(
        app: app,
        held: held,
        current: home.id,
        other: creek.id,
        text: (tester) => property.textIn(tester, 'Name'),
        change: (tester, text) => property.typeIn(tester, 'Name', text),
        isSaved: () async =>
            (await app.properties.getById(home.id))!.name == 'Home Ranch East',
      );
    },
  ),
  _Form(
    name: 'the feature form',
    screen: FeatureFormScreen,
    typed: 'Feeder 5',
    failed: FeatureFormTexts.saveFailed,
    under: () => find.widgetWithText(FloatingActionButton, 'Log work'),
    open: (tester) async {
      final (map, home, feeder) = await feederOnPlan();
      final app = map.app;
      final creek = await app.addProperty('Creek Place');
      final held = _HeldFeatures(app);
      await _pump(tester, app, [
        ...mapOverrides(
          tiles: map.tiles,
          surface: map.surface,
          location: map.location,
        ),
        featureServiceProvider.overrideWithValue(held),
      ]);
      final result = routerOf(tester)
          .push<Object?>(AppRoutes.editMapFeature(feeder.id));
      await tester.pumpAndSettle();
      await feature.typeIn(tester, nameField, 'Feeder 5');
      return _Open(
        app: app,
        held: held,
        current: home.id,
        other: creek.id,
        text: (tester) => textOf(tester, nameField),
        change: (tester, text) => feature.typeIn(tester, nameField, text),
        isSaved: () async =>
            (await map.stored()).singleWhere((f) => f.id == feeder.id).name ==
            'Feeder 5',
        result: result,
      );
    },
  ),
  _Form(
    name: 'the chore editor',
    screen: ChoreEditorScreen,
    typed: 'Fill troughs',
    failed: choreSaveFailedMessage,
    under: () => appBarText('Repeating chores'),
    open: (tester) async {
      final (plan, custom, _) = await plannedChores();
      final app = plan.app;
      final creek = await app.addProperty('Creek Place');
      final held = _HeldReminders(app);
      useTallScreen(tester);
      await _pump(tester, app, [
        reminderRepositoryProvider.overrideWithValue(held),
      ]);
      await openChores(tester);
      await tapVisible(tester, find.text('Fill feeders'));
      await typeName(tester, 'Fill troughs');
      return _Open(
        app: app,
        held: held,
        current: plan.property.id,
        other: creek.id,
        text: nameText,
        change: typeName,
        isSaved: () async =>
            (await storedChores(app))
                .singleWhere((c) => c.id == custom.id)
                .title ==
            'Fill troughs',
      );
    },
  ),
  _Form(
    name: 'the practice editor (import wizard)',
    screen: PracticeEditorScreen,
    typed: 'Trough checks',
    failed: practiceSaveFailedMessage,
    under: () => find.text('Step 4 of 5: Practices'),
    open: (tester) async {
      final (app, home, draft) = await appWithDraft(
        practices: [practice.waterChecks()],
      );
      final creek = await app.addProperty('Creek Place');
      final held = _HeldPlans(app);
      useTallScreen(tester);
      await _pump(tester, app, [
        planRepositoryProvider.overrideWithValue(held),
      ]);
      await tapVisible(tester, find.text('Continue'));
      await tapVisible(tester, find.text('Water checks'));
      expect(appBarText('Edit practice'), findsOneWidget);
      await practice.typeIn(tester, 'Description', 'Trough checks');
      return _Open(
        app: app,
        held: held,
        current: home.id,
        other: creek.id,
        text: (tester) => practice.textIn(tester, 'Description'),
        change: (tester, text) => practice.typeIn(tester, 'Description', text),
        isSaved: () async =>
            (await app.plans.getPractices(draft.id)).single.description ==
            'Trough checks',
      );
    },
  ),
];

Finder get _save => find.widgetWithText(FilledButton, 'Save');

Finder get _saving => find.text(DiscardTexts.saving);

bool _registered(WidgetTester tester) => formGuardsOf(tester).hasChanges;

/// Taps Save with the write held, and lets it reach the write.
Future<void> _saveHeld(WidgetTester tester, _Open open) async {
  open.held.gate = Completer<void>();
  await tester.ensureVisible(_save);
  await tester.pumpAndSettle();
  await tester.tap(_save);
  await tester.pumpAndSettle();
  expect(open.held.writes, 1, reason: 'Save waits on the write');
}

/// Taps Save, catching what reaches the zone.
Future<List<Object>> _tapSave(WidgetTester tester) =>
    tapCatchingErrors(tester, _save);

/// QA round 27: whether the held selection ends with an error.
var _r27SelectionFails = false;

String _r27Payload(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

/// QA round 27: Home Ranch, current, and the app pumped with the new
/// property's selection held until [selecting] completes. Returns Home
/// Ranch and the number of selections made so far.
Future<(TestApp, String, int Function())> _r27App(
  WidgetTester tester,
  Completer<void> selecting,
) async {
  final app = TestApp();
  final home = await app.propertyService.save(
    fields: const PropertyFields(name: 'Home Ranch', totalAcres: 1250),
  );
  await app.setLastProperty(home.id);
  var reads = 0;
  property.useScreenSize(tester, height: 3000);
  await _pump(tester, app, [
    currentPropertySelectorProvider.overrideWith(
      (ref) => CurrentPropertySelector(
        settings: app.settings,
        endOverview: () => () {},
        readBack: (_) {
          reads++;
          // Made here, in the zone that selects, so that an error it
          // completes with reaches that zone (a test's guarded tap).
          final held = Completer<void>();
          unawaited(
            selecting.future.then((_) {
              if (_r27SelectionFails) {
                held.completeError(StateError('QA: selection failed'));
              } else {
                held.complete();
              }
            }),
          );
          return held.future;
        },
      ),
    ),
  ]);
  return (app, home.id, () => reads);
}

/// QA round 27: opens Add property and types the name.
Future<void> _r27OpenAdd(WidgetTester tester) async {
  unawaited(routerOf(tester).push<Object?>(AppRoutes.newProperty));
  await tester.pumpAndSettle();
  await property.typeIn(tester, 'Name', 'Creek Place');
  await tester.ensureVisible(_save);
  await tester.pumpAndSettle();
}

void main() {
  for (final form in _forms) {
    group('S04-34 on ${form.name}', () {
      for (final (name, error) in [
        ('an ArgumentError', ArgumentError('refused')),
        ('a StateError', StateError('changed meanwhile')),
      ]) {
        testWidgets('S04-34 AC9: on ${form.name}, Save\'s write refused with '
            '$name shows "${form.failed}"; nothing goes unhandled, the form '
            'stays open with its values, Save can be tapped again, and Back '
            'asks', (tester) async {
          final open = await form.open(tester);
          open.held.error = error;
          expect(await _tapSave(tester), isEmpty);
          expect(find.widgetWithText(SnackBar, form.failed), findsOneWidget);
          expect(find.byType(form.screen), findsOneWidget);
          expect(open.text(tester), form.typed);
          expect(await open.isSaved(), isFalse);

          expect(await _tapSave(tester), isEmpty);
          expect(open.held.writes, 2, reason: 'Save could be tapped again');
          expect(find.byType(form.screen), findsOneWidget);

          await systemBackSettled(tester);
          expect(discardChangesDialog, findsOneWidget);
          await keepEditing(tester);
          expect(open.text(tester), form.typed);
        });
      }

      for (final (backName, back) in backs) {
        testWidgets('S04-34 AC10: on ${form.name}, $backName while the write '
            'is held shows "Saving… The form closes when it\'s saved." with '
            'no dialog, twice without queuing it; the form stays; once '
            'saved it closes once, with no dialog left and no other route '
            'closed', (tester) async {
          final open = await form.open(tester);
          await _saveHeld(tester, open);
          expect(_registered(tester), isTrue);

          await back(tester);
          expect(_saving, findsOneWidget);
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.byType(form.screen), findsOneWidget);
          await back(tester);
          expect(_saving, findsOneWidget);
          expect(find.byType(SnackBar), findsOneWidget);
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.byType(form.screen), findsOneWidget);

          open.held.gate!.complete();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(form.screen), findsNothing);
          expect(find.byType(AlertDialog), findsNothing);
          expect(_saving, findsNothing);
          expect(form.under(), findsOneWidget);
          expect(_registered(tester), isFalse);
          expect(await open.isSaved(), isTrue);
          if (open.result case final result?) {
            expect(await result, 'Feeder 5', reason: 'its result');
          }
        });
      }

      testWidgets('S04-34 AC10, AC9: on ${form.name}, Back while the write '
          'is held, then the write fails: "${form.failed}" shows at once '
          '("Saving…" goes), the fields change again with their values, the '
          'form is registered only while changed, and Back asks', (
        tester,
      ) async {
        final open = await form.open(tester);
        await _saveHeld(tester, open);
        await systemBackSettled(tester);
        expect(_saving, findsOneWidget);

        open.held.error = Exception('disk full');
        open.held.gate!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_saving, findsNothing);
        expect(find.widgetWithText(SnackBar, form.failed), findsOneWidget);
        expect(find.byType(form.screen), findsOneWidget);
        expect(open.text(tester), form.typed);
        expect(_registered(tester), isTrue);

        await open.change(tester, '${form.typed} 2');
        expect(open.text(tester), '${form.typed} 2');
        await systemBackSettled(tester);
        expect(discardChangesDialog, findsOneWidget);
        await keepEditing(tester);
        expect(find.byType(form.screen), findsOneWidget);
        expect(open.text(tester), '${form.typed} 2');
      });

      testWidgets('S04-34 AC10: a reminder\'s Home route for another '
          'property while ${form.name}\'s write is held shows the message '
          'with no dialog; the tap is dropped and the current property '
          'stays', (tester) async {
        final open = await form.open(tester);
        await _saveHeld(tester, open);
        open.app.notifications.tap(
          notificationPayload(
            route: '/home?propertyId=${open.other}',
            fireAt: DateTime.utc(2026, 12, 10, 8),
          ),
        );
        await tester.pumpAndSettle();
        expect(_saving, findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(form.screen), findsOneWidget);
        expect(
          await open.app.settings.getValue(SettingKeys.lastPropertyId),
          open.current,
        );

        open.held.gate!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(form.screen), findsNothing);
        expect(await open.isSaved(), isTrue);
        expect(
          await open.app.settings.getValue(SettingKeys.lastPropertyId),
          open.current,
        );
      });

      // S04-47 AC2: the forms take turns with the two pushed routes that
      // name only a property (the chore's `/log/new` is the entry form's
      // test, S04-47 AC1).
      final (routeName, pushed, pushedScreen) = _forms.indexOf(form).isEven
          ? (
              'an Agenda reminder (/schedule)',
              (String other) => '/schedule?propertyId=$other&month=2026-12',
              () => appBarText('Agenda'),
            )
          : (
              'the report reminder (/properties/<id>)',
              (String other) => AppRoutes.propertyDetails(other),
              () => appBarText('Creek Place'),
            );
      testWidgets('S04-47 AC2: $routeName while ${form.name}\'s write is '
          'held shows "Saving… The form closes when it\'s saved." with no '
          'dialog, twice without queuing it; nothing is pushed and the '
          'current property stays; once saved the form closes once, with no '
          'other route closed', (tester) async {
        final open = await form.open(tester);
        await _saveHeld(tester, open);
        for (var tap = 0; tap < 2; tap++) {
          open.app.notifications.tap(
            notificationPayload(
              route: pushed(open.other),
              fireAt: DateTime.utc(2026, 12, 10, 8),
            ),
          );
          await tester.pumpAndSettle();
          expect(_saving, findsOneWidget);
          expect(find.byType(SnackBar), findsOneWidget);
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.byType(form.screen), findsOneWidget);
          expect(pushedScreen(), findsNothing, reason: 'dropped');
        }
        expect(
          await open.app.settings.getValue(SettingKeys.lastPropertyId),
          open.current,
        );

        open.held.gate!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(form.screen), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(pushedScreen(), findsNothing);
        expect(form.under(), findsOneWidget, reason: 'no other route closed');
        expect(_registered(tester), isFalse);
        expect(await open.isSaved(), isTrue);
        if (open.result case final result?) {
          expect(await result, 'Feeder 5', reason: 'its result');
        }
      });
    });
  }

  group('S04-47 AC2: Add property until Home shows the new property', () {
    testWidgets('S04-47 AC2 (observation 103): Add property stays busy and '
        'registered after its write until it has gone Home: a reminder\'s '
        'pushed route while the new property is made current is dropped '
        'with "Saving…", and Home then shows the new property', (tester) async {
      final app = TestApp();
      final home = await app.propertyService.save(
        fields: const PropertyFields(name: 'Home Ranch', totalAcres: 1250),
      );
      await app.setLastProperty(home.id);
      final selecting = Completer<void>();
      var reads = 0;
      property.useScreenSize(tester, height: 3000);
      await _pump(tester, app, [
        currentPropertySelectorProvider.overrideWith(
          (ref) => CurrentPropertySelector(
            settings: app.settings,
            endOverview: () => () {},
            readBack: (_) {
              reads++;
              return selecting.future;
            },
          ),
        ),
      ]);
      unawaited(routerOf(tester).push<Object?>(AppRoutes.newProperty));
      await tester.pumpAndSettle();
      await property.typeIn(tester, 'Name', 'Creek Place');
      await tester.ensureVisible(_save);
      await tester.pumpAndSettle();
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(reads, 1, reason: 'written; the new property is being selected');
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      expect(_registered(tester), isTrue, reason: 'still busy');

      app.notifications.tap(
        notificationPayload(
          route: AppRoutes.propertyDetails(home.id),
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(_saving, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      expect(appBarText('Home Ranch'), findsNothing, reason: 'not pushed');

      selecting.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Home');
      expect(_registered(tester), isFalse);
      final creek = (await app.properties.getAll()).singleWhere(
        (p) => p.name == 'Creek Place',
      );
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });
  });

  group('S05-19 AC9: a form that saved goes Home after a wait', () {
    testWidgets('S05-19 AC9 (observation 103): Log work for another property, '
        'opened on its own, stays busy after its write until it has gone '
        'Home: a reminder\'s pushed route while its property is made '
        'current is dropped with "Saving…", and Home then shows that '
        'property', (tester) async {
      final (app, home, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      final (_, [fence]) = await app.addPlan(
        creek.id,
        practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
      );
      Completer<void>? selecting;
      var reads = 0;
      await _pump(tester, app, [
        currentPropertySelectorProvider.overrideWith(
          (ref) => CurrentPropertySelector(
            settings: app.settings,
            endOverview: () => () {},
            readBack: (_) {
              reads++;
              return selecting?.future ?? Future<void>.value();
            },
          ),
        ),
      ]);
      routerOf(tester)
          .go(AppRoutes.logPractice(fence.practiceKey, propertyId: creek.id));
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(routerOf(tester).canPop(), isFalse, reason: 'opened on its own');
      final before = reads;

      selecting = Completer<void>();
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(reads, before + 1, reason: 'written; Creek Place is selected');
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(_registered(tester), isTrue, reason: 'still busy');

      app.notifications.tap(_r27Payload(AppRoutes.propertyDetails(home.id)));
      await tester.pumpAndSettle();
      expect(find.text(EntryTexts.savingWait), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(appBarText('Home Ranch'), findsNothing, reason: 'not pushed');

      selecting.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Home');
      expect(_registered(tester), isFalse);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      expect(await app.db.select(app.db.logEntries).get(), hasLength(1));
    });
  });

  // Merged from QA round 27's `s04_47_add_property_round27_qa_test.dart` on
  // 2026-12-05 by S05-19 (merge on touch). "Add property after its write,
  // while the new property is made current (`selectCurrentProperty` held by
  // a fake read-back). The developer's test covers a pushed route; these
  // cover Home's route, the selection failing, and the form disposed while
  // it runs."
  group('QA S04-47 AC2 (round 27): Add property until it has gone Home', () {
    setUp(() => _r27SelectionFails = false);

    testWidgets('QA S04-47 AC2: a Home route reminder while the new property '
        'is made current shows "Saving…" with no dialog and is dropped; '
        'Home then shows the new property', (tester) async {
      final selecting = Completer<void>();
      final (app, homeId, reads) = await _r27App(tester, selecting);
      await _r27OpenAdd(tester);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(reads(), 1);
      expect(formGuardsOf(tester).hasChanges, isTrue, reason: 'still busy');

      for (var tap = 0; tap < 2; tap++) {
        app.notifications.tap(_r27Payload('/home?propertyId=$homeId'));
        await tester.pumpAndSettle();
        expect(_saving, findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget, reason: 'once');
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(PropertyFormScreen), findsOneWidget);
      }

      selecting.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(formGuardsOf(tester).hasChanges, isFalse);
      final creek = (await app.properties.getAll()).singleWhere(
        (p) => p.name == 'Creek Place',
      );
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });

    // Changed on 2026-12-05 by S05-19 AC2 (D42): `refusesPush()` is gone;
    // the same check is the pure query `mayPush` (true here).
    testWidgets('QA S04-47 AC2: when making the new property current throws, '
        'the error goes on as before (no `go`); the form is unregistered, '
        'so a pushed reminder then opens, and Back leaves with no question; '
        'the property is saved once', (tester) async {
      final selecting = Completer<void>();
      final (app, homeId, reads) = await _r27App(tester, selecting);
      await _r27OpenAdd(tester);
      // Only the app's work runs in the guarded zone; a failed expect
      // there would never reach the test.
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tester.tap(_save);
        await tester.pumpAndSettle();
      }, (error, _) => errors.add(error));
      expect(reads(), 1);
      expect(formGuardsOf(tester).hasChanges, isTrue, reason: 'still busy');

      _r27SelectionFails = true;
      selecting.complete();
      await tester.pumpAndSettle();
      expect(errors, [isA<StateError>()], reason: 'as before');
      expect(find.byType(PropertyFormScreen), findsOneWidget, reason: 'no go');
      expect(formGuardsOf(tester).hasChanges, isFalse, reason: 'left');
      expect(formGuardsOf(tester).mayPush, isTrue);

      app.notifications.tap(_r27Payload(AppRoutes.propertyDetails(homeId)));
      await tester.pumpAndSettle();
      expect(_saving, findsNothing);
      expect(appBarText('Home Ranch'), findsWidgets, reason: 'pushed');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(
        (await app.properties.getAll()).where((p) => p.name == 'Creek Place'),
        hasLength(1),
      );
    });

    testWidgets('QA S04-47 AC2: the form disposed while the new property is '
        'made current (the stack replaced directly): no exception, and Home '
        'then shows the new property', (tester) async {
      final selecting = Completer<void>();
      final (app, _, reads) = await _r27App(tester, selecting);
      await _r27OpenAdd(tester);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(reads(), 1);

      routerOf(tester).go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(formGuardsOf(tester).hasChanges, isFalse, reason: 'disposed');

      selecting.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      final creek = (await app.properties.getAll()).singleWhere(
        (p) => p.name == 'Creek Place',
      );
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });
  });

  group('S04-34 AC10: the check of the fields', () {
    testWidgets('S04-34 AC10: on the property form, Back while Save checks '
        'the fields (bringing the first error into view) shows "Saving…" '
        'with no dialog; when the check fails Save ends there: the error '
        'shows, nothing is written, and Back asks while the form has a '
        'change', (tester) async {
      final open = await _forms.first.open(tester);
      await property.typeIn(tester, 'Name', '');
      // A phone-sized screen, scrolled to the bottom of the form, so the
      // check scrolls back to Name.
      property.useScreenSize(tester, height: 800);
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .descendant(
              of: find.byType(PropertyFormScreen),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      expect(find.text('Enter a name').hitTestable(), findsNothing);
      await tester.tap(_save);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(_saving, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsOneWidget);
      expect(open.held.writes, 0);
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      expect(_registered(tester), isTrue);
      await systemBackSettled(tester);
      expect(discardChangesDialog, findsOneWidget);
      await keepEditing(tester);
      expect(find.byType(PropertyFormScreen), findsOneWidget);
    });

    testWidgets('S04-34 AC10: an unchanged chore whose Save writes is '
        'registered while it writes, and not before or after', (tester) async {
      final (plan, _, _) = await plannedChores();
      final held = _HeldReminders(plan.app);
      useTallScreen(tester);
      await _pump(tester, plan.app, [
        reminderRepositoryProvider.overrideWithValue(held),
      ]);
      await openChores(tester);
      await tapVisible(tester, find.text('Fill feeders'));
      expect(_registered(tester), isFalse);
      held.gate = Completer<void>();
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(_registered(tester), isTrue, reason: 'busy: registered');
      held.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ChoreEditorScreen), findsNothing);
      expect(_registered(tester), isFalse);
    });
  });

  group('S04-34 AC9: Add property, a new chore, a new point and the "Edit '
      'plan" practice editor', () {
    testWidgets('S04-34 AC9: Add property whose write fails says "The '
        'property couldn\'t be saved." and stays open with its name', (
      tester,
    ) async {
      final app = TestApp();
      property.useScreenSize(tester, height: 3000);
      await app.pump(tester);
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Add property'),
      );
      await refuseWrites(app.db, 'properties');
      await property.typeIn(tester, 'Name', 'Creek Place');
      expect(await _tapSave(tester), isEmpty);
      expect(
        find.widgetWithText(SnackBar, propertySaveFailedMessage),
        findsOneWidget,
      );
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      expect(property.textIn(tester, 'Name'), 'Creek Place');
      expect(await app.properties.getAll(), isEmpty);
    });

    testWidgets('S04-34 AC10: Back while Add property\'s write is held says '
        '"Saving…"; once saved, Home opens with the new property current', (
      tester,
    ) async {
      final app = TestApp();
      final held = _HeldPropertyService(app);
      property.useScreenSize(tester, height: 3000);
      await _pump(tester, app, [
        propertyServiceProvider.overrideWithValue(held),
      ]);
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Add property'),
      );
      await property.typeIn(tester, 'Name', 'Creek Place');
      held.gate = Completer<void>();
      await tester.tap(_save);
      await tester.pumpAndSettle();
      await systemBackSettled(tester);
      expect(_saving, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(PropertyFormScreen), findsOneWidget);

      held.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      final creek = (await app.properties.getAll()).single;
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });

    testWidgets('S04-34 AC9: a new chore whose write fails says "The chore '
        'couldn\'t be saved." and stays open with its name', (tester) async {
      final (plan, _, _) = await plannedChores();
      final before = await storedChores(plan.app);
      useTallScreen(tester);
      await plan.app.pump(tester);
      await openChores(tester);
      await tapVisible(tester, find.text('Add chore'));
      await refuseWrites(plan.app.db, 'reminders');
      await typeName(tester, 'Check fences');
      await tapVisible(tester, find.text('Mon'));
      expect(await _tapSave(tester), isEmpty);
      expect(
        find.widgetWithText(SnackBar, choreSaveFailedMessage),
        findsOneWidget,
      );
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      expect(nameText(tester), 'Check fences');
      expect(await storedChores(plan.app), hasLength(before.length));
    });

    testWidgets('S04-34 AC9: a new point whose write fails with a StateError '
        'says "The feature couldn\'t be saved." and stays open with its '
        'name', (tester) async {
      final (map, home, _) = await feederOnPlan();
      final held = _HeldFeatures(map.app)..error = StateError('gone');
      await _pump(tester, map.app, [
        ...mapOverrides(
          tiles: map.tiles,
          surface: map.surface,
          location: map.location,
        ),
        featureServiceProvider.overrideWithValue(held),
      ]);
      unawaited(
        routerOf(tester).push<Object?>(
          AppRoutes.newMapFeature(
            home.id,
            geometry: '{"type":"Point","coordinates":[-98.68,30.75]}',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await feature.typeIn(tester, nameField, 'Feeder 9');
      expect(await _tapSave(tester), isEmpty);
      expect(held.writes, 1);
      expect(
        find.widgetWithText(SnackBar, FeatureFormTexts.saveFailed),
        findsOneWidget,
      );
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(textOf(tester, nameField), 'Feeder 9');
    });

    testWidgets('S04-34 AC9: in "Edit plan", the practice editor whose write '
        'fails says "The practice couldn\'t be saved." and stays open with '
        'its values', (tester) async {
      final plan = await appWithSavedPlan(startYear: 2024, endYear: 2028);
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      for (var i = 1; i < 4; i++) {
        await nextStep(tester);
      }
      await tapVisible(tester, find.text('Prescribed burning'));
      expect(appBarText('Edit practice'), findsOneWidget);
      await refuseWrites(plan.app.db, 'planned_practices');
      await practice.typeIn(tester, "In the plan's words", 'East pasture');
      expect(await _tapSave(tester), isEmpty);
      expect(
        find.widgetWithText(SnackBar, practiceSaveFailedMessage),
        findsOneWidget,
      );
      expect(find.byType(PracticeEditorScreen), findsOneWidget);
      expect(practice.textIn(tester, "In the plan's words"), 'East pasture');
    });
  });
}
