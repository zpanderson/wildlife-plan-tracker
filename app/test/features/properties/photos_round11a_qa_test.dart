// QA round 11a, S03-15 AC3, AC4 and AC11: nothing at start-up reaches the
// camera, the gallery, gal or the image compressor through the real
// adapters; "Photos on this phone" and the "Add photos" sheet at 320 dp
// with 1.0x to 2.0x text in both themes, with 48 dp targets.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';

import '../../core/platform/photo_source_test.dart'
    show FakeImagePickerPlatform;
import '../../core/widgets/add_photos_sheet_test.dart'
    show FakePhotoIntake, propertyId;
import '../../support/photo_fakes.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import 'photo_storage_section_test.dart' show aboutText, seed34;

const _channels = [
  'gal',
  'flutter_image_compress',
  'plugins.flutter.io/image_picker',
  'flutter.baseflow.com/geolocator',
];

/// The rects of [finder]'s matches, intersected with the screen.
Rect onScreen(WidgetTester tester, Finder finder) {
  final screen =
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  return tester.getRect(finder).intersect(screen);
}

Future<void> expectGuidelines(WidgetTester tester, String reason) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(
      tester,
      meetsGuideline(androidTapTargetGuideline),
      reason: '$reason: tap targets',
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: '$reason: contrast',
    );
  } finally {
    handle.dispose();
  }
}

void main() {
  group('QA S03-15 AC4: nothing at start-up, through the real adapters', () {
    testWidgets('QA S03-15 AC4: starting the app, Home, Property details with '
        'photos and the Log tab send nothing to the camera, the gallery, '
        'gal, the compressor or the location plugin', (tester) async {
      final calls = <String>[];
      for (final name in _channels) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel(name),
          (call) async {
            calls.add('$name ${call.method}');
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            MethodChannel(name),
            null,
          ),
        );
      }
      final picker = FakeImagePickerPlatform();
      final original = ImagePickerPlatform.instance;
      ImagePickerPlatform.instance = picker;
      addTearDown(() => ImagePickerPlatform.instance = original);

      useScreenSize(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await seed34(app, property, failed: 1);
      // The real adapters: no photo provider is overridden.
      await openDetails(tester, app, property);
      await tester.scrollUntilVisible(find.text(aboutText), 200);
      await tester.pumpAndSettle();
      expect(find.text(aboutText), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      expect(
        container.read(photoSourceProvider),
        isA<ImagePickerPhotoSource>(),
      );
      expect(container.read(gallerySaverProvider), isA<GalGallerySaver>());
      expect(calls, isEmpty);
      expect(picker.sources, isEmpty);
      expect(picker.multiOptions, isEmpty);
    });
  });

  group('QA S03-15 AC11: "Photos on this phone" at 320 dp', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final brightness in Brightness.values) {
        testWidgets('QA S03-15 AC11: at ${scale}x, ${brightness.name}: every '
            'line shows whole, nothing overflows, and the guidelines pass', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(960, 1704);
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final app = TestApp();
          final property = await app.addProperty(
            'The Rocking R and Lazy Creek Ranch (north pasture lease)',
          );
          await seed34(app, property, failed: 2);
          await openDetails(tester, app, property);
          for (final text in [
            photosOnPhoneTitle,
            '34 photos · 182.4 MB',
            aboutText,
            "2 photos you took aren't in the gallery and are kept only in "
                'the app.',
          ]) {
            await tester.scrollUntilVisible(find.text(text), 200);
            await tester.pumpAndSettle();
            final rect = tester.getRect(find.text(text));
            // A paragraph taller than the screen (the about text from
            // 1.3x) is read by scrolling; anything shorter shows whole.
            if (rect.height < 568 - 56) {
              expect(onScreen(tester, find.text(text)), rect, reason: text);
            }
            expect(rect.left, greaterThanOrEqualTo(0), reason: text);
            expect(rect.right, lessThanOrEqualTo(320), reason: text);
            expect(tester.takeException(), isNull, reason: text);
            await expectGuidelines(tester, text);
          }
        });
      }
    }
  });

  group('QA S03-15 AC3: the "Add photos" sheet at 320 dp', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final (name, theme) in [
        ('light', lightTheme),
        ('dark', darkTheme),
      ]) {
        for (final existing in [0, 20]) {
          testWidgets('QA S03-15 AC3: at ${scale}x, $name, with $existing on '
              'the entry: the rows are whole and at least 48 dp, and the '
              'guidelines pass', (tester) async {
            tester.view.physicalSize = const Size(960, 1704);
            tester.view.devicePixelRatio = 3;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(tester.platformDispatcher.clearAllTestValues);
            final source = FakePhotoSource();
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  photoSourceProvider.overrideWithValue(source),
                  photoIntakeProvider.overrideWithValue(FakePhotoIntake()),
                ],
                child: MaterialApp(
                  theme: theme,
                  home: Consumer(
                    builder: (context, ref, _) => Scaffold(
                      body: Center(
                        child: FilledButton(
                          onPressed: () => addPhotos(
                            context,
                            ref,
                            target: PhotoIntakeTarget(
                              kind: PhotoTarget.feature,
                              propertyId: propertyId,
                              existing: [
                                for (var i = 0; i < existing; i++)
                                  (contentHash: 'h$i', isDeleted: false),
                              ],
                            ),
                          ),
                          child: const Text('Add'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('Add'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final texts = [
              addPhotosTitle,
              if (existing == 20) 'A map feature can have up to 20 photos.',
              takePhotoLabel,
              chooseFromGalleryLabel,
            ];
            for (final text in texts) {
              await tester.ensureVisible(find.text(text));
              await tester.pumpAndSettle();
              expect(
                onScreen(tester, find.text(text)),
                tester.getRect(find.text(text)),
                reason: text,
              );
            }
            for (final row in [takePhotoLabel, chooseFromGalleryLabel]) {
              final tile = find.ancestor(
                of: find.text(row),
                matching: find.byType(ListTile),
              );
              await tester.ensureVisible(tile);
              await tester.pumpAndSettle();
              expect(tester.getSize(tile).height, greaterThanOrEqualTo(48));
              expect(tester.getSize(tile).width, 320);
            }
            await expectGuidelines(tester, 'Add photos $scale $name');
            if (existing == 20) {
              await tester.tap(find.text(takePhotoLabel), warnIfMissed: false);
              await tester.pumpAndSettle();
              expect(source.cameraCalls, 0);
            }
          });
        }
      }
    }
  });

  testWidgets('QA S03-15 AC16: every once-only message together, at 2.0x on '
      '320 dp, shows in one snackbar without overflow', (tester) async {
    tester.view.physicalSize = const Size(960, 1704);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final source = FakePhotoSource()
      ..camera = PhotoSourceResult.picked([
        PickedPhoto(name: 'IMG.jpg', path: '/x/IMG.jpg', delete: () async {}),
      ]);
    final intake = FakePhotoIntake()
      ..result = const PhotoIntakeResult(
        messages: ["IMG_0001.jpg couldn't be added."],
        locationOff: true,
        galleryRefused: true,
        galleryFailed: true,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          photoSourceProvider.overrideWithValue(source),
          photoIntakeProvider.overrideWithValue(intake),
        ],
        child: MaterialApp(
          theme: darkTheme,
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => addPhotos(
                    context,
                    ref,
                    target: const PhotoIntakeTarget(
                      kind: PhotoTarget.entry,
                      propertyId: propertyId,
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(takePhotoLabel));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final text = find.descendant(
      of: find.byType(SnackBar),
      matching: find.byType(Text),
    );
    expect(
      tester.widget<Text>(text).data,
      [
        "IMG_0001.jpg couldn't be added.",
        locationOffForPhotosMessage(PhotoTarget.entry),
        galleryRefusedMessage,
        galleryFailedMessage,
      ].join('\n'),
    );
  });
}
