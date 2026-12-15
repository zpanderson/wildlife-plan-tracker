// QA for "Add a measurement" and "Edit measurement"
// (features/map/measurement_editor.dart; S07-6 AC2 to AC5): a link to a
// measurement deleted meanwhile, measurements that can't be read, a stored
// date that isn't a real date kept by a Save of another field, writes that
// fail rather than are refused, and a double tap of Save.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';

import '../../support/feature_helpers.dart';
import '../../support/route_visibility_helpers.dart';

/// Measurements that can't be read.
class _UnreadableMeasurements extends RouteVisibilityRepository {
  _UnreadableMeasurements(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  @override
  Stream<List<RouteVisibilityInfo>> watchMeasurementsFor(String featureId) =>
      Stream.error(StateError('measurements unreadable'));
}

/// A repository whose writes fail as a broken disk's do: not refused, but
/// thrown.
class _FailingWrites extends RouteVisibilityRepository {
  _FailingWrites(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  @override
  Future<RouteVisibilityInfo> add({
    required String propertyId,
    required String featureId,
    required MeasurementFields fields,
  }) async => throw Exception('disk full');

  @override
  Future<RouteVisibilityInfo> update(
    String id, {
    required MeasurementFields opened,
    required MeasurementFields now,
  }) async => throw Exception('disk full');

  @override
  Future<void> softDelete(String id) async => throw Exception('disk full');
}

/// A repository whose `add` waits for [gate] before writing.
class _HeldAdd extends RouteVisibilityRepository {
  _HeldAdd(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  final gate = Completer<void>();
  var adds = 0;

  @override
  Future<RouteVisibilityInfo> add({
    required String propertyId,
    required String featureId,
    required MeasurementFields fields,
  }) async {
    adds++;
    await gate.future;
    return super.add(
      propertyId: propertyId,
      featureId: featureId,
      fields: fields,
    );
  }
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
  group('QA S07-6 AC4 (round 4): what the editor opens', () {
    testWidgets('QA S07-6 AC4 (round 4): a link to a measurement deleted '
        'meanwhile, or to no measurement, opens as "This measurement was '
        'deleted."', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final gone = await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      await ranch.measurements.softDelete(gone.id);
      await ranch.pump(tester);

      await pushTo(
        tester,
        AppRoutes.editRouteMeasurement(ranch.route.id, gone.id),
      );
      expect(measurementEditor, findsOneWidget);
      expect(find.text('Edit measurement'), findsOneWidget);
      expect(find.text('This measurement was deleted.'), findsOneWidget);
      expect(saveButton, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await pushTo(
        tester,
        AppRoutes.editRouteMeasurement(ranch.route.id, 'no-such-id'),
      );
      expect(find.text('This measurement was deleted.'), findsOneWidget);
    });

    testWidgets('QA S07-6 AC2 (round 4): measurements that can\'t be read '
        'say "This feature couldn\'t be loaded." in the editor', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.pump(
        tester,
        overrides: [
          routeVisibilityRepositoryProvider.overrideWithValue(
            _UnreadableMeasurements(ranch.db, clock: ranch.map.app.clock),
          ),
        ],
      );
      await pushTo(
        tester,
        AppRoutes.editRouteMeasurement(ranch.route.id, first.id),
      );
      expect(find.text("This feature couldn't be loaded."), findsOneWidget);
      expect(saveButton, findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await pushTo(tester, AppRoutes.newRouteMeasurement(ranch.route.id));
      expect(find.text("This feature couldn't be loaded."), findsOneWidget);
    });
  });

  group('QA S07-6 AC4 (round 4): a stored date that isn\'t a real date', () {
    testWidgets('QA S07-6 AC4 (round 4, observation 7): a Save of the notes '
        'keeps "2026-02-30" as stored; a Save with nothing changed writes '
        'nothing', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final odd = await ranch.measure(400, from: DateTime.utc(2026, 2, 1));
      await ranch.db.customStatement(
        "UPDATE route_visibility SET effective_from = '2026-02-30' "
        'WHERE id = ?',
        [odd.id],
      );
      await ranch.pump(tester);
      await pushTo(
        tester,
        AppRoutes.editRouteMeasurement(ranch.route.id, odd.id),
      );
      expect(tester.widget<SwitchListTile>(fromStartSwitch).value, isFalse);
      expect(fieldText(tester, measurementDate), '2026-02-30');

      // Nothing changed: Save leaves and writes nothing.
      final before = (await tester.runAsync(
        () => ranch.measurements.measurementsFor(ranch.route.id),
      ))!.firstWhere((row) => row.id == odd.id);
      ranch.map.app.now = ranch.map.app.now.add(const Duration(minutes: 1));
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(measurementEditor, findsNothing);
      var after = (await tester.runAsync(
        () => ranch.measurements.measurementsFor(ranch.route.id),
      ))!.firstWhere((row) => row.id == odd.id);
      expect(after.stamps.updatedAt, before.stamps.updatedAt);

      // The notes changed: written, and the stored date kept.
      await pushTo(
        tester,
        AppRoutes.editRouteMeasurement(ranch.route.id, odd.id),
      );
      await _type(tester, notesField, 'Measured after the fire');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(measurementEditor, findsNothing);
      after = (await tester.runAsync(
        () => ranch.measurements.measurementsFor(ranch.route.id),
      ))!.firstWhere((row) => row.id == odd.id);
      expect(after.notes, 'Measured after the fire');
      expect(after.effectiveFromText, '2026-02-30');
      expect(after.visibleAcres, 400);
    });
  });

  group('QA S07-6 AC5 (round 4): writes that fail', () {
    testWidgets('QA S07-6 AC5 (round 4): a Save that fails (not refused) '
        'says "The measurement couldn\'t be saved." and keeps the values', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(
        tester,
        overrides: [
          routeVisibilityRepositoryProvider.overrideWithValue(
            _FailingWrites(ranch.db, clock: ranch.map.app.clock),
          ),
        ],
      );
      await pushTo(tester, AppRoutes.newRouteMeasurement(ranch.route.id));
      await _type(tester, acresField, '420');
      await _type(tester, milesField, '7.42');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text("The measurement couldn't be saved."), findsOneWidget);
      expect(measurementEditor, findsOneWidget);
      expect(fieldText(tester, acresField), '420');
      expect(fieldText(tester, milesField), '7.42');
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S07-6 AC5 (round 4): a delete that fails (not refused) '
        'says "The measurement couldn\'t be deleted." and keeps the editor, '
        'which can still save', (tester) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.pump(
        tester,
        overrides: [
          routeVisibilityRepositoryProvider.overrideWithValue(
            _FailingWrites(ranch.db, clock: ranch.map.app.clock),
          ),
        ],
      );
      await pushTo(
        tester,
        AppRoutes.editRouteMeasurement(ranch.route.id, first.id),
      );
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('measurement-delete-confirm')),
      );
      await tester.pumpAndSettle();

      expect(find.text("The measurement couldn't be deleted."), findsOneWidget);
      expect(measurementEditor, findsOneWidget);
      expect(tester.widget<OutlinedButton>(deleteButton).onPressed, isNotNull);
      expect(tester.widget<TextButton>(saveButton).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S07-6 AC3 (round 4): Save once', () {
    testWidgets('QA S07-6 AC3 (round 4): two taps of Save, the second while '
        'the first write waits, add one measurement', (tester) async {
      final ranch = await RouteRanch.make();
      final held = _HeldAdd(ranch.db, clock: ranch.map.app.clock);
      await ranch.pump(
        tester,
        overrides: [routeVisibilityRepositoryProvider.overrideWithValue(held)],
      );
      await pushTo(tester, AppRoutes.newRouteMeasurement(ranch.route.id));
      await _type(tester, acresField, '420');

      await tester.tap(saveButton);
      await tester.tap(saveButton, warnIfMissed: false);
      await tester.pump();
      await tester.tap(saveButton, warnIfMissed: false);
      await tester.pump();
      expect(held.adds, 1);
      held.gate.complete();
      await tester.pumpAndSettle();

      expect(measurementEditor, findsNothing);
      expect(
        await tester.runAsync(
          () => ranch.measurements.measurementsFor(ranch.route.id),
        ),
        hasLength(1),
      );
    });
  });
}
