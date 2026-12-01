// S03-15 AC3, AC4, AC7 and AC16: the "Add photos" sheet and its messages,
// with a fake photo source and a fake intake.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';

import '../../support/photo_fakes.dart';
import '../../support/test_app.dart' show FakeFileStore;

const propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

/// A [PhotoIntake] that answers [result] and records what it was given.
class FakePhotoIntake extends PhotoIntake {
  FakePhotoIntake()
    : super(
        store: FakeFileStore(),
        exif: FakeExifReader(),
        sizes: FakeImageSizeReader(),
        displayCopies: FakeDisplayCopyMaker(),
        gallery: FakeGallerySaver(),
        location: FakePhotoLocation(),
        clock: () => DateTime.utc(2026, 3, 14),
      );

  PhotoIntakeResult result = const PhotoIntakeResult();
  final calls = <({List<PickedPhoto> picked, PhotoOrigin origin})>[];

  @override
  Future<PhotoIntakeResult> prepare(
    List<PickedPhoto> picked,
    PhotoIntakeTarget target, {
    required PhotoOrigin origin,
  }) async {
    calls.add((picked: picked, origin: origin));
    return result;
  }
}

PickedPhoto pickedPhoto(String name) =>
    PickedPhoto(name: name, path: '/picked/$name', delete: () async {});

PreparedPhoto preparedPhoto(PhotoOrigin origin) => PreparedPhoto(
  id: '0b6f3c1e-2a4d-4e5f-8a7b-9c0d1e2f3a4b',
  propertyId: propertyId,
  origin: origin,
  fileName: 'IMG_0001.jpg',
  type: PhotoType.jpeg,
  sizeBytes: 10,
  contentHash: '0' * 64,
);

List<ExistingPhoto> live(int count) => [
  for (var i = 0; i < count; i++) (contentHash: 'h$i', isDeleted: false),
];

class Harness {
  final source = FakePhotoSource();
  final intake = FakePhotoIntake();
  final notices = PhotoNotices();
  final results = <List<PreparedPhoto>>[];

  Future<void> pump(
    WidgetTester tester, {
    PhotoTarget kind = PhotoTarget.entry,
    int existing = 0,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          photoSourceProvider.overrideWithValue(source),
          photoIntakeProvider.overrideWithValue(intake),
        ],
        child: MaterialApp(
          theme: theme ?? lightTheme,
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    results.add(
                      await addPhotos(
                        context,
                        ref,
                        target: PhotoIntakeTarget(
                          kind: kind,
                          propertyId: propertyId,
                          existing: live(existing),
                        ),
                        notices: notices,
                      ),
                    );
                  },
                  child: const Text('Add'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String row) async {
    await openSheet(tester);
    await tester.tap(find.text(row));
    await tester.pumpAndSettle();
  }
}

Finder snackText(String text) =>
    find.descendant(of: find.byType(SnackBar), matching: find.text(text));

ListTile tile(WidgetTester tester, String title) => tester.widget<ListTile>(
  find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
);

Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('text contrast', textContrastGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$screen: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}

void main() {
  group('S03-15 AC3: the "Add photos" sheet', () {
    testWidgets(
      'S03-15 AC3: lists "Take photo" (photo_camera) and "Choose from gallery" (photo_library)',
      (tester) async {
        final harness = Harness();
        await harness.pump(tester);
        await harness.openSheet(tester);
        expect(find.text('Add photos'), findsOneWidget);
        expect(
          find.widgetWithIcon(ListTile, Icons.photo_camera),
          findsOneWidget,
        );
        expect(
          find.widgetWithIcon(ListTile, Icons.photo_library),
          findsOneWidget,
        );
        for (final (icon, title) in [
          (Icons.photo_camera, 'Take photo'),
          (Icons.photo_library, 'Choose from gallery'),
        ]) {
          expect(
            tester.widget(find.widgetWithIcon(ListTile, icon)),
            same(tile(tester, title)),
            reason: title,
          );
        }
        expect(tile(tester, 'Take photo').enabled, isTrue);
        expect(tile(tester, 'Choose from gallery').enabled, isTrue);
        expect(find.text('An entry can have up to 20 photos.'), findsNothing);
      },
    );

    testWidgets(
      "S03-15 AC3: the caller's count of how many more fit is the gallery's limit",
      (tester) async {
        final harness = Harness();
        await harness.pump(tester, existing: 18);
        await harness.choose(tester, 'Choose from gallery');
        expect(harness.source.galleryLimits, [2]);
      },
    );

    testWidgets(
      'S03-15 AC3: with none left, both rows are disabled and the sheet shows the text',
      (tester) async {
        final harness = Harness();
        await harness.pump(tester, existing: 20);
        await harness.openSheet(tester);
        expect(find.text('An entry can have up to 20 photos.'), findsOneWidget);
        expect(tile(tester, 'Take photo').enabled, isFalse);
        expect(tile(tester, 'Choose from gallery').enabled, isFalse);
        await tester.tap(find.text('Take photo'));
        await tester.tap(find.text('Choose from gallery'));
        await tester.pumpAndSettle();
        expect(harness.source.cameraCalls, 0);
        expect(harness.source.galleryLimits, isEmpty);
      },
    );

    testWidgets(
      'S03-15 AC3: on a feature the text is "A map feature can have up to 20 photos."',
      (tester) async {
        final harness = Harness();
        await harness.pump(tester, kind: PhotoTarget.feature, existing: 20);
        await harness.openSheet(tester);
        expect(
          find.text('A map feature can have up to 20 photos.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S03-15 AC3: the sheet itself takes its caller\'s count and text',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            home: const Scaffold(
              body: AddPhotosSheet(remaining: 0, fullText: 'A receipt text.'),
            ),
          ),
        );
        expect(find.text('A receipt text.'), findsOneWidget);
        expect(tile(tester, 'Take photo').enabled, isFalse);
      },
    );

    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets(
        'S03-15 AC3: the sheet meets the tap-target and contrast guidelines in the $name theme',
        (tester) async {
          final harness = Harness();
          await harness.pump(tester, theme: theme);
          await harness.openSheet(tester);
          await expectGuidelines(tester, 'Add photos ($name)');
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          await harness.pump(tester, theme: theme, existing: 20);
          await harness.openSheet(tester);
          await expectGuidelines(tester, 'Add photos, full ($name)');
        },
      );
    }

    testWidgets(
      'S03-15 AC3: at 320 dp wide with 2.0x text, the full sheet fits and its rows are at least 48 dp',
      (tester) async {
        tester.view.physicalSize = const Size(640, 1136);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final harness = Harness();
        await harness.pump(tester, existing: 20);
        await harness.openSheet(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('An entry can have up to 20 photos.'), findsOneWidget);
        for (final row in ['Take photo', 'Choose from gallery']) {
          final rowTile = find.ancestor(
            of: find.text(row),
            matching: find.byType(ListTile),
          );
          await tester.ensureVisible(rowTile);
          expect(tester.getSize(rowTile).height, greaterThanOrEqualTo(48));
        }
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('S03-15 AC4: what taking or picking gave', () {
    for (final (failure, message) in [
      (
        PhotoSourceFailure.cameraDenied,
        'Camera access is off for Wildlife Plan Tracker. Allow it in Android Settings, or choose a photo from the gallery.',
      ),
      (
        PhotoSourceFailure.galleryDenied,
        'Photo access is off for Wildlife Plan Tracker. Allow it in Android Settings, or take a photo instead.',
      ),
      (
        PhotoSourceFailure.noCamera,
        'This phone has no camera app that Wildlife Plan Tracker can use. Choose a photo from the gallery instead.',
      ),
      (PhotoSourceFailure.failed, "The photo couldn't be added. Try again."),
    ]) {
      testWidgets('S03-15 AC4: ${failure.name} says "$message"', (
        tester,
      ) async {
        final harness = Harness();
        harness.source.camera = PhotoSourceResult.failed(failure);
        await harness.pump(tester);
        await harness.choose(tester, 'Take photo');
        expect(snackText(message), findsOneWidget);
        expect(harness.intake.calls, isEmpty);
        expect(harness.results.single, isEmpty);
      });
    }

    testWidgets('S03-15 AC4: a gallery failure shows its message too', (
      tester,
    ) async {
      final harness = Harness();
      harness.source.gallery = const PhotoSourceResult.failed(
        PhotoSourceFailure.galleryDenied,
      );
      await harness.pump(tester);
      await harness.choose(tester, 'Choose from gallery');
      expect(snackText(galleryDeniedMessage), findsOneWidget);
    });

    testWidgets('S03-15 AC4: cancelled says nothing', (tester) async {
      final harness = Harness();
      await harness.pump(tester);
      await harness.choose(tester, 'Take photo');
      await harness.choose(tester, 'Choose from gallery');
      expect(find.byType(SnackBar), findsNothing);
      expect(harness.intake.calls, isEmpty);
    });

    testWidgets(
      'S03-15 AC4: nothing is asked of the camera or gallery before a row is tapped, or when the sheet is closed',
      (tester) async {
        final harness = Harness();
        await harness.pump(tester);
        await harness.openSheet(tester);
        expect(harness.source.cameraCalls, 0);
        expect(harness.source.galleryLimits, isEmpty);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(harness.source.cameraCalls, 0);
        expect(harness.results.single, isEmpty);
      },
    );

    testWidgets(
      'S03-15 AC4: picked photos go to the intake with their origin, and the prepared photos come back',
      (tester) async {
        final harness = Harness();
        harness.source.camera = PhotoSourceResult.picked([
          pickedPhoto('IMG_0001.jpg'),
        ]);
        harness.intake.result = PhotoIntakeResult(
          photos: [preparedPhoto(PhotoOrigin.camera)],
        );
        await harness.pump(tester);
        await harness.choose(tester, 'Take photo');
        expect(harness.intake.calls.single.origin, PhotoOrigin.camera);
        expect(harness.intake.calls.single.picked.single.name, 'IMG_0001.jpg');
        expect(harness.results.single.single.origin, PhotoOrigin.camera);
        expect(find.byType(SnackBar), findsNothing);

        harness.source.gallery = PhotoSourceResult.picked([
          pickedPhoto('a.jpg'),
        ]);
        await harness.choose(tester, 'Choose from gallery');
        expect(harness.intake.calls.last.origin, PhotoOrigin.gallery);
      },
    );

    testWidgets("S03-15 AC5: the intake's messages show in a snackbar", (
      tester,
    ) async {
      final harness = Harness();
      harness.source.gallery = PhotoSourceResult.picked([
        pickedPhoto('IMG_0001.gif'),
      ]);
      harness.intake.result = const PhotoIntakeResult(
        messages: [
          "IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos.",
        ],
      );
      await harness.pump(tester);
      await harness.choose(tester, 'Choose from gallery');
      expect(
        snackText(
          "IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos.",
        ),
        findsOneWidget,
      );
    });
  });

  group('S03-15 AC7: the location-off message', () {
    testWidgets(
      'S03-15 AC7: shows at most once while the form or sheet is open',
      (tester) async {
        final harness = Harness();
        harness.source.camera = PhotoSourceResult.picked([
          pickedPhoto('IMG_0001.jpg'),
        ]);
        harness.intake.result = PhotoIntakeResult(
          photos: [preparedPhoto(PhotoOrigin.camera)],
          locationOff: true,
        );
        await harness.pump(tester);
        await harness.choose(tester, 'Take photo');
        expect(
          snackText(
            "Location is off for Wildlife Plan Tracker, so photos you take use the entry's location.",
          ),
          findsOneWidget,
        );
        ScaffoldMessenger.of(tester.element(find.text('Add')))
            .removeCurrentSnackBar();
        await tester.pumpAndSettle();
        await harness.choose(tester, 'Take photo');
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'S03-15 AC7: on a feature it says "the map feature\'s location"',
      (tester) async {
        final harness = Harness();
        harness.source.camera = PhotoSourceResult.picked([
          pickedPhoto('IMG_0001.jpg'),
        ]);
        harness.intake.result = const PhotoIntakeResult(locationOff: true);
        await harness.pump(tester, kind: PhotoTarget.feature);
        await harness.choose(tester, 'Take photo');
        expect(
          snackText(
            "Location is off for Wildlife Plan Tracker, so photos you take use the map feature's location.",
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('S03-15 AC16: the gallery messages', () {
    for (final (name, result, message) in [
      (
        'refused',
        const PhotoIntakeResult(galleryRefused: true),
        galleryRefusedMessage,
      ),
      (
        'failed',
        const PhotoIntakeResult(galleryFailed: true),
        galleryFailedMessage,
      ),
    ]) {
      testWidgets(
        'S03-15 AC16: $name shows its message at most once while the form or sheet is open',
        (tester) async {
          final harness = Harness();
          harness.source.camera = PhotoSourceResult.picked([
            pickedPhoto('IMG_0001.jpg'),
          ]);
          harness.intake.result = result;
          await harness.pump(tester);
          await harness.choose(tester, 'Take photo');
          expect(snackText(message), findsOneWidget);
          ScaffoldMessenger.of(tester.element(find.text('Add')))
              .removeCurrentSnackBar();
          await tester.pumpAndSettle();
          await harness.choose(tester, 'Take photo');
          expect(find.byType(SnackBar), findsNothing);
        },
      );
    }

    test('S03-15 AC16: the texts are exact', () {
      expect(
        galleryRefusedMessage,
        "The photo was added, but it wasn't saved to the phone's gallery because storage access is off for Wildlife Plan Tracker. Allow it in Android Settings to keep a copy there.",
      );
      expect(
        galleryFailedMessage,
        "The photo was added, but it couldn't be saved to the phone's gallery. It's kept in the app.",
      );
    });

    test('S03-15 AC16: a new form gets its own notices', () {
      const result = PhotoIntakeResult(locationOff: true, galleryFailed: true);
      final first = PhotoNotices();
      expect(first.take(result, PhotoTarget.entry), hasLength(2));
      expect(first.take(result, PhotoTarget.entry), isEmpty);
      expect(PhotoNotices().take(result, PhotoTarget.entry), hasLength(2));
    });
  });
}
