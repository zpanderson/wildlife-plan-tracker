// Fakes of the text recognizer (S14-7; core/platform/
// page_text_recognizer.dart) and of the pages' pictures. Imports only `lib/` and packages (T2).
import 'dart:typed_data';

import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/page_text_recognizer.dart';

/// [PageTextRecognizer] with canned answers, one a page in order.
class FakePageTextRecognizer implements PageTextRecognizer {
  FakePageTextRecognizer(this.answers);

  /// What each call gives. A call past the last isn't read.
  final List<PageTextResult> answers;

  /// Each picture's width and height, in order. The pictures aren't kept.
  final sizes = <(int, int)>[];

  @override
  Future<PageTextResult> recognize(PagePicture picture) async {
    sizes.add((picture.width, picture.height));
    return sizes.length <= answers.length
        ? answers[sizes.length - 1]
        : const PageTextNotRead('No answer for this page');
  }
}

/// Pages of one white pixel, or [pictures]' own by their numbers; a photo is
/// page 1.
class FakePagePictures implements PdfPagePictures, PhotoPagePictures {
  FakePagePictures([this.pictures = const {}]);

  final Map<int, PagePictureResult> pictures;

  /// The pages asked for, in order.
  final asked = <int>[];

  @override
  Future<PagePictureResult> pdfPage(String path, int number) async {
    asked.add(number);
    return pictures[number] ??
        PagePictured(
          PagePicture(
            width: 1,
            height: 1,
            bgra: Uint8List.fromList(const [255, 255, 255, 255]),
          ),
        );
  }

  @override
  Future<PagePictureResult> photo(String path) => pdfPage(path, 1);
}
