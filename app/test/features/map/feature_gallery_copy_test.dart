// S03-33 AC3 on a map feature's sheet: the viewer's "Delete this photo?"
// and the feature's delete dialog say a gallery copy stays only when one
// was saved there.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';

Finder _inSheet(Finder finder) =>
    find.descendant(of: find.byType(FeatureSheet), matching: finder);

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

void main() {
  group('S03-33 AC3: a feature\'s dialogs with only failed copies', () {
    Future<(PhotoTestApp, List<String>, String)> feederWithPhotos(
      WidgetTester tester,
    ) async {
      final photos = PhotoTestApp();
      final property = await photos.map.property('Home Ranch');
      final feeder = await photos.map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.751024, -98.675413),
      );
      final rows = await photos.photos.addAll([
        preparedPhoto(
          property.id,
          origin: PhotoOrigin.camera,
          galleryCopy: GalleryCopyState.failed,
        ),
        preparedPhoto(property.id),
      ], featureId: feeder.id);
      await photos.pump(tester);
      await openMapTab(tester);
      photos.map.surface.tapFeature(feeder.id);
      await tester.pumpAndSettle();
      return (photos, [for (final row in rows) row.id], feeder.id);
    }

    testWidgets(
      'S03-33 AC3: the viewer\'s "Delete this photo?", a camera photo whose '
      'copy failed: no gallery sentence',
      (tester) async {
        final (_, ids, _) = await feederWithPhotos(tester);
        await tester.scrollUntilVisible(
          _inSheet(thumbnail(ids.first)),
          100,
          scrollable: _inSheet(find.byType(Scrollable)).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(thumbnail(ids.first));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        expect(_inDialog('Delete this photo?'), findsOneWidget);
        expect(_inDialog('It will be removed from Feeder 4.'), findsOneWidget);
      },
    );

    testWidgets(
      'S03-33 AC3: deleting the feature, a camera photo whose copy failed '
      'and a gallery photo: no gallery sentence',
      (tester) async {
        await feederWithPhotos(tester);
        // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box, opens
        // today's dialog, unchanged.
        final delete = _inSheet(find.widgetWithText(OutlinedButton, 'Remove'));
        await tester.ensureVisible(delete);
        await tester.pumpAndSettle();
        await tester.tap(delete);
        await tester.pumpAndSettle();
        await chooseDeleteInRemoveBox(tester);
        expect(
          _inDialog(
            'It will be removed from the map. Its 2 photos are deleted with '
            'it.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
