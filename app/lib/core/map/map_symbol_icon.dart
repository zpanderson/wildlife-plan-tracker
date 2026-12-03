import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

import '../domain/map/symbol_library.dart';
import 'feature_icons.dart';

/// How much of the icon's box a game-icons.net picture fills (S04-6 AC8;
/// design 4.4): its pictures fill most of their 512 box, so they are drawn
/// smaller to sit like Material's glyphs. QA judges it on a phone (AC12).
const gameIconsScale = 0.85;

/// The same for Material Design Icons, whose pictures fill their 24 box
/// about as Material's own glyphs do.
const materialDesignIconsScale = 1.0;

/// The scale of a path picture of [set], 1 for a set with none.
double symbolSetScale(String set) => switch (set) {
  'game-icons.net' => gameIconsScale,
  'Material Design Icons' => materialDesignIconsScale,
  _ => 1.0,
};

/// Draws [picture] [size] dp across in [color] (S04-6 AC6, AC8; D26): a
/// Material glyph as [Icon] draws it, or a path picture scaled from its box
/// and centered, filled nonzero. It knows nothing of symbols, properties
/// or providers: which picture a symbol shows is `SymbolChoices.pictureFor`.
class MapSymbolIcon extends StatelessWidget {
  const MapSymbolIcon(
    this.picture, {
    super.key,
    this.size = 24,
    this.color,
    this.semanticLabel,
  });

  final SymbolPicture picture;
  final double size;

  /// The fill; the ambient [IconTheme]'s color when null, as [Icon]'s.
  final Color? color;

  /// What a screen reader hears; none when null, as [Icon]'s.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final picture = this.picture;
    switch (picture) {
      case GlyphPicture(:final glyph):
        return Icon(
          materialGlyphs[glyph] ?? Icons.place,
          size: size,
          color: color,
          semanticLabel: semanticLabel,
        );
      case PathPicture():
        final color = this.color ?? IconTheme.of(context).color!;
        final painted = SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _PathPicturePainter(picture, color),
            size: Size.square(size),
          ),
        );
        final label = semanticLabel;
        return label == null
            ? ExcludeSemantics(child: painted)
            : Semantics(label: label, image: true, child: painted);
    }
  }
}

/// Each path picture's [Path] in its own box's units, built once (design
/// 4.4).
final _paths = <String, Path>{};

/// [picture]'s path: each string parsed on its own, since some start with
/// a relative `m`, which counts from 0,0 only at the start of a parse.
Path pathOf(PathPicture picture) => _paths.putIfAbsent(picture.id, () {
  final path = Path();
  for (final text in picture.paths) {
    final part = Path();
    writeSvgPathDataToPath(text, _PathWriter(part));
    path.addPath(part, Offset.zero);
  }
  return path;
});

class _PathWriter implements PathProxy {
  _PathWriter(this.path);

  final Path path;

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}

class _PathPicturePainter extends CustomPainter {
  _PathPicturePainter(this.picture, this.color);

  final PathPicture picture;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = picture.viewBox.toDouble();
    final scale = size.shortestSide / box * symbolSetScale(picture.set);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale)
      ..translate(-box / 2, -box / 2)
      ..drawPath(pathOf(picture), Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(_PathPicturePainter old) =>
      old.picture.id != picture.id || old.color != color;
}

/// [picture] in black on a disc of [color], with a thin black outline, as
/// the map draws a point (S04-6 AC6, AC7): the feature sheet's and the
/// location picker's badge, the legend's and the lists' activity discs.
class SymbolDisc extends StatelessWidget {
  const SymbolDisc({
    super.key,
    required this.picture,
    required this.color,
    this.size = 40,
    this.iconColor = const Color(0xFF000000),
  });

  final SymbolPicture picture;
  final Color color;
  final Color iconColor;

  /// The disc's diameter, in dp.
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: iconColor),
    ),
    child: Center(
      child: MapSymbolIcon(picture, size: size * 0.625, color: iconColor),
    ),
  );
}
