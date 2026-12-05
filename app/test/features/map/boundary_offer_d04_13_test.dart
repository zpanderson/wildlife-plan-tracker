// D04-13 (S03-12 AC3 and AC6's offer, fixed in S04-34's batch): when
// another property becomes current while the boundary's write is in
// flight, nothing is offered to it, by either route, and a boundary drawn
// anew doesn't fit that property's map either. QA's own test (Home
// reminder, "Edit shape") is in `shape_edit_round24_qa_test.dart`.
import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';

import '../../support/test_app.dart' show appBarText;
import 'boundary_test.dart' show boundaryArea, stored;
import 'draw_shapes_test.dart' show rectangleTaps, startDrawing, tapBar, tapMap;
import 'shape_edit_round24_qa_test.dart'
    show frames, gatedHilltop, offerTitle, savingBoundary;

void main() {
  group('D04-13: the boundary\'s acreage after its write', () {
    testWidgets('D04-13: when Creek Place becomes current by S04-5\'s route '
        'during "Edit shape"\'s write, nothing is offered to it, and '
        'Hilltop\'s boundary is saved', (tester) async {
      final (map, hilltop, creek, properties, _) = await gatedHilltop(tester);
      await savingBoundary(tester, map, properties);
      await map.app.setLastProperty(creek.id);
      await frames(tester);
      expect(appBarText('Creek Place'), findsOneWidget);

      properties.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text(offerTitle), findsNothing);
      expect((await stored(map, creek.id)).totalAcres, 100);
      expect((await stored(map, hilltop.id)).totalAcres, 264.3);
      expect(
        (await stored(map, hilltop.id)).boundary,
        isNot(toGeoJson(boundaryArea)),
        reason: "Hilltop's boundary is saved",
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('D04-13: a boundary drawn anew whose write lands after '
        'Creek Place became current offers nothing to Creek Place and '
        'doesn\'t move its map; Hilltop\'s boundary is saved', (tester) async {
      final (map, hilltop, creek, properties, _) = await gatedHilltop(tester);
      await map.db.customUpdate(
        'UPDATE properties SET boundary = NULL WHERE id = ?',
        variables: [Variable.withString(hilltop.id)],
        updates: {map.db.properties},
      );
      await tester.pumpAndSettle();
      await startDrawing(tester, 'Property boundary');
      await tapMap(tester, map, rectangleTaps);
      await tapBar(tester, 'Finish');
      properties.gate = Completer<void>();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await frames(tester);
      await map.app.setLastProperty(creek.id);
      await frames(tester);
      expect(appBarText('Creek Place'), findsOneWidget);
      final moves = map.surface.camera!.moves.length;

      properties.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text(offerTitle), findsNothing);
      expect((await stored(map, creek.id)).totalAcres, 100);
      expect(
        map.surface.camera!.moves.length,
        moves,
        reason: "Creek Place's map isn't fitted to Hilltop's boundary",
      );
      expect((await stored(map, hilltop.id)).boundary, toGeoJson(boundaryArea));
      expect(tester.takeException(), isNull);
    });

    testWidgets('D04-13: with the same property still current, the offer '
        'after "Edit shape" names it as before', (tester) async {
      final (map, hilltop, _, properties, _) = await gatedHilltop(tester);
      await savingBoundary(tester, map, properties);
      properties.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text(offerTitle), findsOneWidget);
      expect(
        find.text(
          "Hilltop Ranch's total acres is 264.3. The boundary measures "
          '396.4 acres.',
        ),
        findsOneWidget,
      );
      expect((await stored(map, hilltop.id)).totalAcres, 264.3);
    });
  });
}
