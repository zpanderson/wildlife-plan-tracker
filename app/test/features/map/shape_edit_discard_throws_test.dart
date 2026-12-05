// S04-35 AC13 (S04-33 AC4; v0.4.0 observation 95): "Edit shape", discarded
// by a tapped reminder before a form under it whose `discard` throws,
// stays ended, with its shape back and nothing written, as the user's
// "Discard" asked; it isn't asked again or registered again. The form under
// it is told it was kept.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import 'draw_shapes_test.dart' show editBar;
import 'shape_edit_discard_test.dart' show editingPlot, guardsOf;

void main() {
  testWidgets('S04-35 AC13: the shape edit discarded before a form whose '
      'discard throws stays ended, its shape back and nothing written, and '
      'is neither asked nor registered again', (tester) async {
    final (map, id, _) = await editingPlot(tester);
    final before = await map.row(id);
    final guards = guardsOf(tester);
    final lower = Object();
    final log = <String>[];
    var throwsLeft = 1;
    guards.register(
      lower,
      FormGuard(
        ask: () async {
          log.add('ask form');
          return true;
        },
        discard: () async {
          log.add('discard form');
          if (throwsLeft-- > 0) throw StateError('a discard that throws');
        },
        kept: () => log.add('kept form'),
      ),
    );
    map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
    await tester.pump();
    expect(guards.count, 2);

    final asking = expectLater(guards.mayReplaceStack(), throwsStateError);
    await tester.pumpAndSettle();
    expect(discardShapeDialog, findsOneWidget);
    await tester.tap(dialogButton(DiscardTexts.discard));
    await tester.pumpAndSettle();
    await asking;
    await tester.pumpAndSettle();
    expect(log, ['ask form', 'discard form', 'kept form']);

    // Ended, with its shape back and nothing written.
    expect(editBar, findsNothing);
    expect(map.surface.scene.handles, isEmpty);
    final after = await map.row(id);
    expect(after.geometry, before.geometry);
    expect(after.updatedAt, before.updatedAt);
    // Not registered again, and not asked again.
    expect(guards.isRegistered(lower), isTrue);
    expect(guards.count, 1);
    expect(await guards.mayReplaceStack(), isTrue);
    await tester.pumpAndSettle();
    expect(discardShapeDialog, findsNothing);
    expect(log, [
      'ask form',
      'discard form',
      'kept form',
      'ask form',
      'discard form',
    ]);
    expect((await map.row(id)).updatedAt, before.updatedAt);
    guards.unregister(lower);
  });
}
