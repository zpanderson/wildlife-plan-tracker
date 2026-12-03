import 'package:material_ui/material_ui.dart';

/// The base layer's credit, on the map (S03-8 AC2), readable on any
/// imagery: white on a dark band along the map's bottom edge.
///
/// The surface draws it; screens keep their overlays above it with
/// [heightFor], which measures it the way it is laid out, so the card, the
/// buttons and the banner never cover it at any text size (D03-111).
///
/// Its text grows with the phone's text size up to [maxTextScale] (15.6 sp),
/// then stays: still readable, but at 2.0x on a small phone it would
/// otherwise take a third of the map.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key, required this.text});

  final String text;

  static const _style = TextStyle(color: Colors.white, fontSize: 12);
  static const _padding = EdgeInsets.symmetric(horizontal: 6, vertical: 2);
  static const _background = Color(0xCC000000);

  /// The largest text scale the credit follows.
  static const maxTextScale = 1.3;

  static TextScaler _scaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: maxTextScale);

  /// The credit's height for [text] on a map [mapWidth] wide, with
  /// [context]'s text style, text scale (up to [maxTextScale]) and bold-text
  /// setting.
  static double heightFor(BuildContext context, String text, double mapWidth) {
    final defaults = DefaultTextStyle.of(context);
    var style = defaults.style.merge(_style);
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: defaults.textAlign ?? TextAlign.start,
      textDirection: Directionality.of(context),
      textScaler: _scaler(context),
      maxLines: defaults.maxLines,
      locale: Localizations.maybeLocaleOf(context),
      textWidthBasis: defaults.textWidthBasis,
      textHeightBehavior:
          defaults.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context),
    )..layout(maxWidth: mapWidth - _padding.horizontal);
    final height = painter.height + _padding.vertical;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        color: _background,
        padding: _padding,
        child: Text(text, style: _style, textScaler: _scaler(context)),
      ),
    );
  }
}
