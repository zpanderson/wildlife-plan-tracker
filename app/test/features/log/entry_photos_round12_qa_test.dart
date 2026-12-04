// QA round 12 (v0.4.0): S04-39 AC6. The entry form passes no
// `onPrepared`, so a camera photo whose gallery copy was refused or failed
// reaches the form, and its gallery message shows once while the form is
// open, in the app's messenger over the form (D04-10), as before S04-39.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/photo_widget_helpers.dart';
import 'entry_photos_test.dart' show openLogForm, ranch;

Finder _overForm(String text) => find.descendant(
  of: find.byType(EntryFormScreen),
  matching: find.text(text),
);

Future<void> _snackGone(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 10));
  await tester.pumpAndSettle();
}

void main() {
  for (final failed in [false, true]) {
    final message = failed ? galleryFailedMessage : galleryRefusedMessage;
    testWidgets('QA S04-39 AC6: the entry form, a camera photo with its '
        'gallery copy ${failed ? 'failed' : 'refused'}: it reaches the form '
        'and the gallery message shows once while the form is open', (
      tester,
    ) async {
      final (photos, property, key) = await ranch();
      photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
        photos: [
          for (final p in picked)
            preparedPhoto(
              property.id,
              origin: origin,
              name: p.name,
              galleryCopy: GalleryCopyState.failed,
            ),
        ],
        galleryRefused: !failed,
        galleryFailed: failed,
      );
      await photos.pump(tester);
      await openLogForm(tester, key);

      photos.cameraGives('a.jpg');
      await addPhotosVia(tester, takePhotoLabel);
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(_overForm(message), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(photoFailedMessage), findsNothing);
      await _snackGone(tester);

      photos.cameraGives('b.jpg');
      await addPhotosVia(tester, takePhotoLabel);
      expect(find.byType(PhotoThumbnail), findsNWidgets(2));
      expect(find.byType(SnackBar), findsNothing);
    });
  }
}
