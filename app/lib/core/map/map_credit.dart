import 'package:material_ui/material_ui.dart';

/// The base layer's credit, on the map (S03-8 AC2), readable on any
/// imagery: white on a translucent dark strip along the map's bottom edge,
/// one line with an "i" (S09-1, M5). A tap on it shows the full text, and
/// screen readers read it in full.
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
      maxLines: 1,
      ellipsis: '…',

      locale: Localizations.maybeLocaleOf(context),
      textWidthBasis: defaults.textWidthBasis,
      textHeightBehavior:
          defaults.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context),
    )..layout(maxWidth: mapWidth - _padding.horizontal);
    final icon = _scaler(context).scale(_iconSize);
    final height =
        (painter.height > icon ? painter.height : icon) + _padding.vertical;
    painter.dispose();
    return height;
  }

  /// The "i"'s size at 1x text.
  static const _iconSize = 12.0;

  @override
  Widget build(BuildContext context) {
    final scaler = _scaler(context);
    return Align(
      alignment: Alignment.bottomLeft,
      child: Semantics(
        label: text,
        excludeSemantics: true,
        child: Container(
          color: _background,
          padding: _padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  text,
                  style: _style,
                  textScaler: scaler,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              // Only the "i" shows the whole text, so a tap on the map near
              // the credit (a point drawn there) still reaches the map.
              Tooltip(
                message: text,
                triggerMode: TooltipTriggerMode.tap,
                excludeFromSemantics: true,
                showDuration: const Duration(seconds: 6),
                child: Icon(
                  Icons.info_outline,
                  size: scaler.scale(_iconSize),
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
