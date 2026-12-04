import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/map/map_credit.dart';
import 'crosshair.dart';

/// Where the Scaffold puts its floating action button, used only to hear
/// the height of the snack bar it lays out, as it does to lift a floating
/// action button over it (S03-32 AC6). The screen's button is an empty
/// box; the map's own buttons are overlays, which [MapOverlays] lifts.
///
/// The height is reported after the frame, since the Scaffold works it out
/// during layout, and changes while the snack bar slides in and out.
class MapSnackBarProbe extends FloatingActionButtonLocation {
  MapSnackBarProbe(this.onHeight);

  final ValueChanged<double> onHeight;
  double _reported = 0;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final height = scaffoldGeometry.snackBarSize.height;
    if (height != _reported) {
      _reported = height;
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(_reported));
    }
    return Offset(0, scaffoldGeometry.contentBottom);
  }
}

/// The space between the map's edges, the credit and the overlays.
const _overlayMargin = 8.0;

/// The least height the status cards keep above the empty map card: the
/// banner's icon and first lines, the rest a scroll away (D03-111).
const _minStatusHeight = 120.0;

/// The least height a bottom card that yields to the status cards (the
/// legend) keeps: its "Close legend" and a row above it (S03-13). The empty
/// map card keeps it too when a snack bar leaves little room (S03-32 AC6):
/// its "Add a point" and a little above it.
const _minYieldingCardHeight = 96.0;

/// Everything drawn over the map, laid out so nothing covers the credit or
/// another overlay at any text size (D03-111). Over the map, above the
/// credit (measured by [MapCredit.heightFor], plus 8 dp):
///
/// - [statusCards], top left: messages about the map's state ("Finding
///   your position…", the offline banner), in one column that scrolls when
///   larger text makes it too tall. New status messages go here.
/// - [bottomCard], bottom left: the card that invites the first step ("Put
///   your property on the map"). It keeps its full height first, and the
///   status cards keep at least [_minStatusHeight]; past that it scrolls,
///   anchored at its bottom so its last button ("Add a point") stays in
///   view, and "Draw boundary" above it is at most a scroll away. With
///   [bottomCardYields] (the legend, S03-13 AC6, which the user opened and
///   can close), it is the other way round: the status cards keep their
///   full height first and the card at least [_minYieldingCardHeight],
///   still anchored at its bottom, so "Close legend" stays in view.
/// - [buttons], bottom right: the map's own buttons, in a column beside the
///   two above, so neither runs under them. New map buttons go in
///   `MapButtons`.
/// - [action], along the bottom, at the end: the screen's main action (the
///   "Add" button), in a row of its own under everything else.
///
/// With [keepCenterClear] (a tool's bar shows: the crosshair while placing a
/// point or drawing, the point being moved, which "Move" starts at the
/// center, or the shape being edited), the status cards end above a 48 dp
/// square at the map's center, with 8 dp to spare, and scroll within that
/// space, so nothing covers the crosshair or the point and a drag there pans
/// the map or moves the point (D03-140). The buttons sit at the right edge and the bottom card
/// and the action step aside while a tool runs, so they stay clear of it.
///
/// Bars that replace the actions while a tool runs (the crosshair bar,
/// "Move"'s bar, the drawing and shape-editing bars) go under the map, not
/// over it: see the property map's `_MapBody` (`map_screen.dart`).
///
/// Both maps lay out their overlays with it: the property's map and the
/// overview (S04-15 AC1, finding V5), so a later layout fix reaches both.
class MapOverlays extends StatelessWidget {
  const MapOverlays({
    super.key,
    required this.attribution,
    required this.snackBarHeight,
    required this.bodyHeight,
    required this.statusCards,
    required this.bottomCard,
    required this.buttons,
    required this.action,
    this.keepCenterClear = false,
    this.bottomCardYields = false,
  });

  /// The base layer's credit, which the surface draws along the bottom.
  final String attribution;

  /// The snack bar showing at the bottom of the body, which is
  /// [bodyHeight] tall: what it covers of the map (all of it, less a tool's
  /// bar under the map) lifts the overlays, as the Scaffold lifts a
  /// floating action button (S03-32 AC6). The credit stays where it is.
  final ValueListenable<double> snackBarHeight;
  final double bodyHeight;
  final List<Widget> statusCards;
  final Widget? bottomCard;
  final Widget buttons;
  final Widget? action;

  /// Whether the map's center (the crosshair, or the point being moved)
  /// must stay clear (D03-140).
  final bool keepCenterClear;

  /// Whether [bottomCard] gives way to the status cards (the legend).
  final bool bottomCardYields;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return LayoutBuilder(
      builder: (context, constraints) => ValueListenableBuilder<double>(
        valueListenable: snackBarHeight,
        builder: (context, snackBar, _) => _layout(
          context,
          constraints,
          action,
          // Under the map, a tool's bar takes the snack bar's first part.
          covered: math.max(
            0.0,
            snackBar - (bodyHeight - constraints.maxHeight),
          ),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    BoxConstraints constraints,
    Widget? action, {
    required double covered,
  }) => Padding(
    padding: EdgeInsets.fromLTRB(
      _overlayMargin,
      _overlayMargin,
      _overlayMargin,
      math.max(
            MapCredit.heightFor(context, attribution, constraints.maxWidth),
            covered,
          ) +
          _overlayMargin,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _CardsColumn(
                  statusCards: statusCards,
                  bottomCard: bottomCard,
                  bottomCardYields: bottomCardYields,
                  // The crosshair's top, less the top margin and 8 dp
                  // to spare, in the column's own coordinates.
                  statusMaxHeight: keepCenterClear
                      ? math.max(
                          0.0,
                          constraints.maxHeight / 2 -
                              MapCrosshair.size / 2 -
                              2 * _overlayMargin,
                        )
                      : double.infinity,
                ),
              ),
              const SizedBox(width: _overlayMargin),
              Align(alignment: Alignment.bottomCenter, child: buttons),
            ],
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: _overlayMargin),
          Align(alignment: AlignmentDirectional.centerEnd, child: action),
        ],
      ],
    ),
  );
}

/// [MapOverlays]' left column: the status cards at the top and the bottom
/// card at the bottom.
class _CardsColumn extends StatelessWidget {
  const _CardsColumn({
    required this.statusCards,
    required this.bottomCard,
    this.statusMaxHeight = double.infinity,
    this.bottomCardYields = false,
  });

  final List<Widget> statusCards;
  final Widget? bottomCard;

  /// Whether [bottomCard] gives way to the status cards (the legend).
  final bool bottomCardYields;

  /// The most height the status cards take before they scroll: the space
  /// above the crosshair while it shows (D03-140).
  final double statusMaxHeight;

  @override
  Widget build(BuildContext context) {
    final bottomCard = this.bottomCard;
    final hasStatus = statusCards.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        if (bottomCardYields && hasStatus && bottomCard != null) {
          // The status cards first, up to all but the card's least height;
          // the card takes what is left.
          final statusMax = math.min(
            statusMaxHeight,
            math.max(0.0, height - _overlayMargin - _minYieldingCardHeight),
          );
          return Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: statusMax),
                child: _Scrolling(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: statusCards,
                  ),
                ),
              ),
              const SizedBox(height: _overlayMargin),
              Flexible(child: _Scrolling(fromBottom: true, child: bottomCard)),
            ],
          );
        }
        // The card keeps its full height first, and the status cards at
        // least [_minStatusHeight]; when a snack bar leaves too little room
        // for both (S03-32 AC6), the card keeps at least
        // [_minYieldingCardHeight], so its last button stays whole, and the
        // status cards scroll in what is left.
        final cardMax = hasStatus
            ? math.min(
                math.max(0.0, height - _overlayMargin),
                math.max(
                  _minYieldingCardHeight,
                  height - _overlayMargin - _minStatusHeight,
                ),
              )
            : height;
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasStatus)
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: statusMaxHeight),
                  child: _Scrolling(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: statusCards,
                    ),
                  ),
                ),
              )
            else
              const SizedBox.shrink(),
            if (hasStatus && bottomCard != null)
              const SizedBox(height: _overlayMargin),
            if (bottomCard != null)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: cardMax),
                // Anchored at its bottom, so its buttons stay in view.
                child: _Scrolling(fromBottom: true, child: bottomCard),
              ),
          ],
        );
      },
    );
  }
}

/// [child] at its own height, scrolling when there isn't room for it. With
/// [fromBottom], it is anchored at its bottom: its end shows first and its
/// start scrolls into view.
class _Scrolling extends StatelessWidget {
  const _Scrolling({required this.child, this.fromBottom = false});

  final Widget child;
  final bool fromBottom;

  @override
  Widget build(BuildContext context) =>
      SingleChildScrollView(primary: false, reverse: fromBottom, child: child);
}
