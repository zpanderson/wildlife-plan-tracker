// S14-7: ML Kit's adapter through its plugin's channel, answered as the
// plugin's Android code answers (google_mlkit_text_recognition 1.0.3,
// TextRecognizer.kt). ML Kit itself runs only in
// integration_test/text_recognition_test.dart.
import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
import 'package:wildlife_plan_tracker/core/platform/page_text_recognizer.dart';

const _channel = MethodChannel('google_mlkit_text_recognizer');

Map<String, Object?> _part(
  String text,
  List<(int, int)> corners, {
  double? confidence,
  Map<String, Object?> more = const {},
}) => {
  'text': text,
  'rect': {'left': 10, 'top': 20, 'right': 110, 'bottom': 40},
  'points': [
    for (final (x, y) in corners) {'x': x, 'y': y},
  ],
  'recognizedLanguages': ['en'],
  'confidence': confidence,
  'angle': confidence == null ? null : 1.5,
  ...more,
};

const _tilted = [(10, 22), (110, 20), (110, 38), (10, 40)];

/// One block of one line, "Acres: 212.5", its second word with no corners.
final _answer = {
  'text': 'Acres: 212.5',
  'blocks': [
    _part(
      'Acres: 212.5',
      _tilted,
      more: {
        'lines': [
          _part(
            'Acres: 212.5',
            _tilted,
            confidence: 0.91,
            more: {
              'elements': [
                _part(
                  'Acres:',
                  _tilted,
                  confidence: 0.95,
                  more: {'symbols': <Object?>[]},
                ),
                _part(
                  '212.5',
                  const [],
                  confidence: 0.5,
                  more: {'symbols': <Object?>[]},
                ),
              ],
            },
          ),
        ],
      },
    ),
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final picture = PagePicture(
    width: 2,
    height: 1,
    bgra: Uint8List.fromList([1, 2, 3, 255, 4, 5, 6, 255]),
  );
  late List<MethodCall> calls;

  void answer(Future<Object?>? Function(MethodCall call)? handler) {
    calls = [];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      _channel,
      handler == null
          ? null
          : (call) {
              calls.add(call);
              return call.method == 'vision#startTextRecognizer'
                  ? handler(call)
                  : null;
            },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  }

  /// The recognizer opened was closed, once, after it was used.
  void expectClosed() {
    expect(
      [for (final call in calls) call.method],
      ['vision#startTextRecognizer', 'vision#closeTextRecognizer'],
    );
    expect(
      (calls.last.arguments as Map)['id'],
      (calls.first.arguments as Map)['id'],
    );
  }

  test('S14-7: a picture goes in as its pixels, for the Latin model, and '
      'lines and words come out with corners and confidence', () async {
    answer((_) async => _answer);
    final result = await const MlKitPageTextRecognizer().recognize(picture);
    final arguments = calls.first.arguments as Map;
    expect(arguments['script'], 0);
    final image = arguments['imageData'] as Map;
    expect(image['type'], 'bitmap');
    expect(image['bitmapData'], picture.bgra);
    expect((image['metadata'] as Map)['width'], 2.0);
    expect((image['metadata'] as Map)['height'], 1.0);

    final line = (result as PageTextRead).lines.single;
    expect(line.text, 'Acres: 212.5');
    expect(line.confidence, 0.91);
    const tilted = [
      Point(10, 22),
      Point(110, 20),
      Point(110, 38),
      Point(10, 40),
    ];
    expect(line.corners, tilted);
    expect([for (final word in line.words) word.text], ['Acres:', '212.5']);
    expect([for (final word in line.words) word.confidence], [0.95, 0.5]);
    expect(line.words.first.corners, tilted);
    // With no corners given, its upright box's.
    expect(line.words.last.corners, const [
      Point(10, 20),
      Point(110, 20),
      Point(110, 40),
      Point(10, 40),
    ]);
    expectClosed();
  });

  test('S14-7: a page with no text is read, with no lines', () async {
    answer((_) async => {'text': '', 'blocks': <Object?>[]});
    final result = await const MlKitPageTextRecognizer().recognize(picture);
    expect((result as PageTextRead).lines, isEmpty);
    expectClosed();
  });

  test('S14-7: an error, an answer it does not know and no answer in time '
      'are not read, and the recognizer is still closed', () async {
    for (final (what, handler) in <(String, Future<Object?> Function())>[
      ('error', () => throw PlatformException(code: 'TextRecognizerError')),
      ('unknown', () async => {'text': 'a', 'blocks': 3}),
      ('nothing', () async => null),
      ('never', () => Completer<Object?>().future),
    ]) {
      answer((_) => handler());
      final result = await const MlKitPageTextRecognizer(
        timeLimit: Duration(milliseconds: 50),
      ).recognize(picture);
      expect(result, isA<PageTextNotRead>(), reason: what);
      expectClosed();
    }
  });

  test(
    'S14-7: on a phone without the recognizer, a page is not read',
    () async {
      answer(null);
      expect(
        await const MlKitPageTextRecognizer().recognize(picture),
        isA<PageTextNotRead>(),
      );
    },
  );
}
