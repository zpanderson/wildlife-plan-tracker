// A fake of the text recognizer (S14-7; core/platform/
// page_text_recognizer.dart). Imports only `lib/` and packages (T2).
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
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
