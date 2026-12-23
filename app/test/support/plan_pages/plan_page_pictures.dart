// The PWD-885's drawn pages (plan_page_layout.dart) as pictures, as a
// scanner or a phone would give them (S14-5): flat or tilted, shaded,
// blurred. Drawn by Flutter, so the same code runs under `flutter test` and
// on a device.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';

import 'plan_page_layout.dart';
import 'plan_page_pdf.dart' show planLineWidth;

/// A page's picture.
final class PlanPicture {
  const PlanPicture(this.width, this.height, this.rgba, this.png);

  final int width;
  final int height;

  /// Four bytes a pixel, row by row from the top.
  final Uint8List rgba;

  /// The same as a PNG file.
  final Uint8List png;
}

/// Page [number] of [pages], from 1, at [dpi] pixels to the inch.
///
/// [tilt] turns it clockwise by so many degrees. The picture is then larger,
/// with a gray desk showing at its corners, so no part of the page is lost.
/// [shade] darkens it evenly from its left edge to its right, where that
/// much of the light is gone: 0 for none, 0.3 for a shadow. [blur] is how
/// far each point spreads, in points: 0.3 is a little soft, and at 2 nothing
/// can be read.
Future<PlanPicture> planPagePicture(
  PlanPages pages,
  int number, {
  double dpi = 200,
  double tilt = 0,
  double shade = 0,
  double blur = 0,
}) async {
  final families = <FormFontFile, String>{};
  for (final MapEntry(key: file, value: bytes) in pages.fonts.bytes.entries) {
    families[file] = 'PlanPage-${file.name}';
    if (_loaded.add(file)) {
      await ui.loadFontFromList(bytes, fontFamily: families[file]);
    }
  }
  final scale = dpi / 72;
  final turn = tilt * math.pi / 180;
  final (across, down) = (pages.form.width * scale, pages.form.height * scale);
  final (sine, cosine) = (math.sin(turn).abs(), math.cos(turn).abs());
  final width = (across * cosine + down * sine).round();
  final height = (across * sine + down * cosine).round();
  final all = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, all);
  if (blur > 0) {
    canvas.saveLayer(
      all,
      ui.Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: blur * scale,
          sigmaY: blur * scale,
          tileMode: ui.TileMode.clamp,
        ),
    );
  }
  canvas
    ..drawRect(all, ui.Paint()..color = const ui.Color(0xFF8C8C8C))
    ..save()
    ..translate(width / 2, height / 2)
    ..rotate(turn)
    ..translate(-across / 2, -down / 2)
    ..scale(scale);
  _drawPage(canvas, pages, number, families);
  canvas.restore();
  if (blur > 0) canvas.restore();
  if (shade > 0) {
    final dark = (255 * (1 - shade)).round();
    canvas.drawRect(
      all,
      ui.Paint()
        ..blendMode = ui.BlendMode.multiply
        ..shader = ui.Gradient.linear(all.topLeft, all.topRight, [
          const ui.Color(0xFFFFFFFF),
          ui.Color.fromARGB(255, dark, dark, dark),
        ]),
    );
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    final rgba = await image.toByteData();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return PlanPicture(
      width,
      height,
      rgba!.buffer.asUint8List(),
      png!.buffer.asUint8List(),
    );
  } finally {
    image.dispose();
    picture.dispose();
  }
}

final _loaded = <FormFontFile>{};

void _drawPage(
  ui.Canvas canvas,
  PlanPages pages,
  int number,
  Map<FormFontFile, String> families,
) {
  final form = pages.form;
  final line = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = planLineWidth
    ..color = const ui.Color(0xFF000000);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, form.width, form.height),
    ui.Paint()..color = const ui.Color(0xFFFFFFFF),
  );
  for (final mark in pages.pages[number - 1]) {
    switch (mark) {
      case PlanText(:final text, :final x, :final baseline):
        final builder = ui.ParagraphBuilder(ui.ParagraphStyle(maxLines: 1))
          ..pushStyle(
            ui.TextStyle(
              color: const ui.Color(0xFF000000),
              fontFamily: families[mark.font],
              fontSize: mark.size,
              // As the PDF draws them: a letter to a glyph.
              fontFeatures: const [ui.FontFeature.disable('liga')],
            ),
          )
          ..addText(text);
        final words = builder.build()
          ..layout(const ui.ParagraphConstraints(width: double.infinity));
        canvas.drawParagraph(
          words,
          ui.Offset(x, baseline - words.alphabeticBaseline),
        );
        words.dispose();
      case PlanBox(:final place):
        canvas.drawRect(
          ui.Rect.fromLTRB(
            place.left,
            place.top,
            place.right,
            place.bottom,
          ).deflate(planLineWidth / 2),
          line,
        );
      case PlanRule(:final left, :final right, :final y):
        canvas.drawLine(ui.Offset(left, y), ui.Offset(right, y), line);
    }
  }
}
