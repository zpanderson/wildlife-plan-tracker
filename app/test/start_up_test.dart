// S03-22 and S03-23 AC3: the start-up work runs after the first frame,
// without holding it up.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import 'support/test_app.dart';

void main() {
  test('S03-22 AC1 S03-23 AC3: the start-up tasks make the device id, then sweep the files', () async {
    final app = TestApp();
    final stray = 'documents/${newId()}/${newId()}.pdf';
    app.store.files[stray] = 1;
    app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(container.dispose);

    await runStartUpTasks(container);

    expect(app.deviceIds.id, isNotNull);
    expect(await app.settings.getValue(SettingKeys.deviceId), app.deviceIds.id);
    expect(app.store.files, isEmpty);
    expect(app.store.deleted, [stray]);
  });

  test(
    'S03-23 AC3: a failure in the device id step doesn\'t stop the sweep',
    () async {
      final app = TestApp();
      final stray = 'photos/${newId()}/${newId()}.jpg';
      app.store.files[stray] = 1;
      app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
      app.deviceIds.error = StateError('no folder');
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);

      await runStartUpTasks(container);

      expect(app.store.deleted, [stray]);
    },
  );

  testWidgets(
    'S03-22 AC1 S03-23 AC3: AppStartUp shows its child first, and runs the tasks after the first frame',
    (tester) async {
      final app = TestApp();
      final stray = 'documents/${newId()}/${newId()}.pdf';
      app.store.files[stray] = 1;
      app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
      final seenAtBuild = <String?>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: AppStartUp(
            child: Builder(
              builder: (context) {
                seenAtBuild.add(app.deviceIds.id);
                return const Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('First screen'),
                );
              },
            ),
          ),
        ),
      );
      // The first frame was built before any start-up work ran.
      expect(find.text('First screen'), findsOneWidget);
      expect(seenAtBuild, [null]);

      await tester.runAsync(() async {
        for (var i = 0; i < 50 && app.store.deleted.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();

      expect(app.deviceIds.id, isNotNull);
      expect(app.store.deleted, [stray]);
    },
  );
}
