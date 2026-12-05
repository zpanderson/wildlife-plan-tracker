// A county's name as the overview draws it (S04-45 AC8; MAP-14, D33;
// overview design 10.7): 11 sp, white with a dark outline so it reads on
// imagery and on the gray background with no signal (NFR-5), and no pill,
// which stays the mark of a property's name. No map-package type, so a
// test measures the same text the surface draws (AC7).
import 'package:material_ui/material_ui.dart';

import '../domain/map/county_names.dart' show countyNameFontSize;

/// The name's fill: white.
const countyNameColor = 0xFFFFFFFF;

/// The name's outline: near-black, opaque.
const countyNameOutlineColor = 0xFF212121;

/// The outline's stroke width, in dp. Half of it lies outside the
/// letters, inside the room `countyNameWidthPadding` leaves.
const countyNameOutlineWidth = 3.0;

/// The name's weight.
const countyNameFontWeight = FontWeight.w500;

/// The names' line height, a multiple of the text size: one line of
/// 11 sp is 13.2 dp, inside the rule's 14 dp.
const countyNameLineHeight = 1.2;

/// The names' style without its color: [countyNameFontSize] sp at
/// [countyNameFontWeight], with no letter spacing, on one line of
/// [countyNameLineHeight]. The font is the app's. The phone's text size
/// applies, as it does to all text (no cap).
const countyNameStyle = TextStyle(
  fontSize: countyNameFontSize,
  fontWeight: countyNameFontWeight,
  letterSpacing: 0,
  wordSpacing: 0,
  height: countyNameLineHeight,
);

/// [text] on one line, never cut short or wrapped: the outline drawn
/// under the white fill.
class CountyNameLabel extends StatelessWidget {
  const CountyNameLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: countyNameStyle.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = countyNameOutlineWidth
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(countyNameOutlineColor),
        ),
      ),
      Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: countyNameStyle.copyWith(color: const Color(countyNameColor)),
      ),
    ],
  );
}
