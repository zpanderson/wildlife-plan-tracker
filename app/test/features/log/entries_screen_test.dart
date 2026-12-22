// S09-5 (ux-review.md E1): the Entries list in months, each row the
// practice, one gray line of date and activity, and a camera or paperclip
// mark with its count. The months come from date-only values, so they are
// the same in every zone (D2).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_tile.dart';

import '../../support/home_helpers.dart';

Finder _row(String id) => find.byKey(ValueKey('entry-$id'));

void main() {
  testWidgets('S09-5 E1: entries under their month, newest month first; '
      'each row the practice, then "Mar 14 · Habitat control"; a camera '
      'and a paperclip with their counts where the entry has them', (
    tester,
  ) async {
    useTallScreen(tester);
    final (app, property, practices) = await appWithPlan(fourPractices());
    final [brush, _, water, _] = practices;
    final march = await app.logWork(
      propertyId: property.id,
      practice: brush,
      date: DateTime.utc(2026, 3, 14),
      amount: 10,
    );
    final august = await app.logWork(
      propertyId: property.id,
      practice: water,
      date: DateTime.utc(2026, 8, 1),
    );
    final augustEnd = await app.logWork(
      propertyId: property.id,
      practice: water,
      date: DateTime.utc(2026, 8, 31),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          entryPhotoCountsProvider.overrideWith(
            (ref, id) => Stream.value({march.id: 2}),
          ),
          entryDocumentCountsProvider.overrideWith(
            (ref, id) => Stream.value({march.id: 1, august.id: 3}),
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(navTab('Entries'));
    await tester.pumpAndSettle();

    final aug = find.byKey(const ValueKey('entries-month-August 2026'));
    final mar = find.byKey(const ValueKey('entries-month-March 2026'));
    expect(aug, findsOneWidget);
    expect(mar, findsOneWidget);
    double top(Finder f) => tester.getTopLeft(f).dy;
    expect(top(aug), lessThan(top(_row(augustEnd.id))));
    expect(top(_row(augustEnd.id)), lessThan(top(_row(august.id))));
    expect(top(_row(august.id)), lessThan(top(mar)));
    expect(top(mar), lessThan(top(_row(march.id))));

    expect(
      tester.widget<Text>(find.byKey(ValueKey('tile-detail-${march.id}'))).data,
      'Mar 14 · Habitat control',
    );
    Finder mark(String kind, String id) =>
        find.byKey(ValueKey('tile-$kind-$id'));
    expect(
      find.descendant(of: mark('photos', march.id), matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: mark('photos', march.id),
        matching: find.byIcon(Icons.photo_camera_outlined),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: mark('documents', march.id),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(mark('photos', august.id), findsNothing);
    expect(
      find.descendant(
        of: mark('documents', august.id),
        matching: find.byIcon(Icons.attach_file),
      ),
      findsOneWidget,
    );
    expect(mark('photos', augustEnd.id), findsNothing);
    expect(mark('documents', augustEnd.id), findsNothing);

    final handle = tester.ensureSemantics();
    // Read with the row (its tap target merges them).
    expect(find.bySemanticsLabel(RegExp(r'\b2 photos\b')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('3 receipts or documents')),
      findsOneWidget,
    );
    handle.dispose();
  });

  test('S09-5: the marks\' spoken words', () {
    expect(photosMarkLabel(1), '1 photo');
    expect(photosMarkLabel(4), '4 photos');
    expect(documentsMarkLabel(1), '1 receipt or document');
    expect(documentsMarkLabel(2), '2 receipts or documents');
  });
}
