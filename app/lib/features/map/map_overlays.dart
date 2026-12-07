import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart';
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

/// Measures where [MapOverlays]' status cards end, for the overview's fit
/// (S04-46 AC3; v0.4.0 observation 79): give one to `MapOverlays` and read
/// [measure] after layout (in a post-frame callback), when a camera move
/// can be made. The property map doesn't pass one.
class MapStatusCardsMeasure {
  _RenderMeasureSlot? _root;
  _RenderMeasureSlot? _cards;

  /// The status cards' bottom edge (the end of their scrolling column), in
  /// dp from the overlays' top, which is the map's top (0 with no status
  /// card), and the overlays' height, which is the map's: as laid out last.
  /// Null before the overlays are laid out.
  ///
  /// Read it after layout, never during build or layout.
  ({double cardsBottom, double mapHeight})? measure() {
    final root = _root;
    if (root == null || !root.attached || !root.hasSize) return null;
    final cards = _cards;
    final cardsBottom = cards == null || !cards.attached || !cards.hasSize
        ? 0.0
        : cards.localToGlobal(Offset(0, cards.size.height), ancestor: root).dy;
    return (cardsBottom: cardsBottom, mapHeight: root.size.height);
  }

  void _register(_RenderMeasureSlot slot) {
    if (slot.isRoot) {
      _root = slot;
    } else {
      _cards = slot;
    }
  }

  void _unregister(_RenderMeasureSlot slot) {
    if (identical(_root, slot)) _root = null;
    if (identical(_cards, slot)) _cards = null;
  }
}

/// Marks a box [MapStatusCardsMeasure] measures: the overlays' own box
/// ([isRoot]) or the status cards' column. It lays out and paints as its
/// child does.
class _MeasureSlot extends SingleChildRenderObjectWidget {
  const _MeasureSlot({
    required this.measure,
    required this.isRoot,
    required super.child,
  });

  final MapStatusCardsMeasure measure;
  final bool isRoot;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSlot(measure, isRoot: isRoot);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasureSlot renderObject,
  ) => renderObject.measure = measure;
}

class _RenderMeasureSlot extends RenderProxyBox {
  _RenderMeasureSlot(this._measure, {required this.isRoot});

  MapStatusCardsMeasure _measure;
  final bool isRoot;

  set measure(MapStatusCardsMeasure value) {
    if (identical(value, _measure)) return;
    if (attached) _measure._unregister(this);
    _measure = value;
    if (attached) _measure._register(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _measure._register(this);
  }

  @override
  void detach() {
    _measure._unregister(this);
    super.detach();
  }
}

/// The space between the map's edges, the credit and the overlays.
const _overlayMargin = 8.0;

/// The action's height: the property map's "Add", a
/// `FloatingActionButton.extended`, which is 56 dp at any text size. Below
/// that and its 8 dp margin the action steps aside (S05-11).
const _actionHeight = 56.0;

/// The least height the status cards keep above the empty map card: the
/// banner's icon and first lines, the rest a scroll away (D03-111).
const _minStatusHeight = 120.0;

/// The least height a bottom card that yields to the status cards (the
/// legend) keeps: its "Close legend" and a row above it (S03-13). The empty
/// map card keeps it too when a snack bar leaves little room (S03-32 AC6):
/// its "Add a point" and a little above it.
const _minYieldingCardHeight = 96.0;

/// The least width the cards' column keeps beside the map's buttons when
/// the center isn't kept clear: the "More" chip's pill at 2.0x text
/// (111.5 dp), rounded up (D47, S05-31).
const _minCardsWidth = 120.0;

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
///   `MapButtons`. Their columns take at most, with [keepCenterClear], the
///   width that keeps them right of the center square with 8 dp to spare,
///   and otherwise the width that leaves the cards [_minCardsWidth];
///   `MapButtons` shows the first of them that fit whole (D47, S05-31).
/// - [action], along the bottom, at the end: the screen's main action (the
///   "Add" button), in a row of its own under everything else.
///
/// With [keepCenterClear], the status cards end above a 48 dp square at the
/// map's center, with 8 dp to spare, and scroll within that space. It has
/// two uses:
///
/// - on the property map, while a tool's bar shows (the crosshair while
///   placing a point or drawing, the point being moved, which "Move"
///   starts at the center, or the shape being edited), so nothing covers
///   the crosshair or the point and a drag there pans the map or moves the
///   point (D03-140). The buttons sit at the right edge and the bottom card
///   and the action step aside while a tool runs, so they stay clear of it;
/// - always on the overview, for the marker its fit centers: a group of
///   properties at one point, or close enough that the fit stops at
///   `propertyZoom` (S04-16). The overview's other markers are kept below
///   the status cards by its fit's top padding, which [statusCardsMeasure]
///   measures (S04-46).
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
    this.statusCardsMeasure,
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

  /// Whether the map's center must stay clear: on the property map, the
  /// crosshair or the point being moved while a tool's bar shows
  /// (D03-140); on the overview, always, for the marker its fit centers
  /// (S04-16).
  final bool keepCenterClear;

  /// Whether [bottomCard] gives way to the status cards (the legend).
  final bool bottomCardYields;

  /// Measures where the status cards end, after layout (the overview's
  /// fit, S04-46); null on the property map.
  final MapStatusCardsMeasure? statusCardsMeasure;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    final overlays = LayoutBuilder(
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
    final measure = statusCardsMeasure;
    return measure == null
        ? overlays
        : _MeasureSlot(measure: measure, isRoot: true, child: overlays);
  }

  Widget _layout(
    BuildContext context,
    BoxConstraints constraints,
    Widget? shownAction, {
    required double covered,
  }) {
    final bottom =
        math.max(
          MapCredit.heightFor(context, attribution, constraints.maxWidth),
          covered,
        ) +
        _overlayMargin;
    // The action steps aside while a snack bar leaves it no room, as the
    // Scaffold's own button would be lifted off the top (S05-11; QA's S05-10
    // AC11 test at 2.0x text): it is back when the snack bar goes.
    final room = constraints.maxHeight - _overlayMargin - bottom;
    final action = room >= _actionHeight + _overlayMargin ? shownAction : null;
    return _laidOut(constraints, action, bottom: bottom);
  }

  Widget _laidOut(
    BoxConstraints constraints,
    Widget? action, {
    required double bottom,
  }) => Padding(
    padding: EdgeInsets.fromLTRB(
      _overlayMargin,
      _overlayMargin,
      _overlayMargin,
      bottom,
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
                  measure: statusCardsMeasure,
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
              Align(
                alignment: Alignment.bottomCenter,
                // The buttons' columns stop short of the center square
                // while it is kept clear, and otherwise leave the cards
                // their least width; `MapButtons` shows as many as fit
                // whole (D47, S05-31).
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: math.max(
                      0.0,
                      keepCenterClear
                          ? constraints.maxWidth / 2 -
                                MapCrosshair.size / 2 -
                                2 * _overlayMargin
                          : constraints.maxWidth -
                                3 * _overlayMargin -
                                _minCardsWidth,
                    ),
                  ),
                  child: buttons,
                ),
              ),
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
    this.measure,
  });

  final List<Widget> statusCards;
  final Widget? bottomCard;

  /// Measures the status cards' column (S04-46).
  final MapStatusCardsMeasure? measure;

  /// Whether [bottomCard] gives way to the status cards (the legend).
  final bool bottomCardYields;

  /// The most height the status cards take before they scroll: the space
  /// above the crosshair while it shows (D03-140).
  final double statusMaxHeight;

  @override
  Widget build(BuildContext context) {
    final bottomCard = this.bottomCard;
    final hasStatus = statusCards.isNotEmpty;
    final measure = this.measure;
    // The status cards' scrolling column, measured for the overview's fit.
    Widget status() {
      final column = _StatusScrolling(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: statusCards,
        ),
      );
      return measure == null
          ? column
          : _MeasureSlot(measure: measure, isRoot: false, child: column);
    }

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
                child: status(),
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
                  child: status(),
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

/// The texts of [MapOverlays] (S05-15; design 6.11, 11).
abstract final class MapOverlayTexts {
  /// The sign that the status cards scroll, with a down arrow.
  static const more = 'More';

  /// What a screen reader reads for it.
  static const moreMessages = 'More messages';
}

/// The status cards' column (S05-15): [child] at its own height, scrolling
/// when there isn't room for it, and while more of it lies below, a "More"
/// chip centered on its bottom edge, over the cards and inside the column
/// (design 11, "The form of S05-15's sign"). So no more of the map is
/// covered than before, and the column's size, which
/// [MapStatusCardsMeasure] reports, is the scroll view's. A tap on the chip
/// scrolls on by what shows, less [_MoreChip.target], or to the end; the
/// cards still scroll by dragging. It is gone when everything fits and at
/// the end, where it would cover the last lines.
///
/// Whole or absent (D47, S05-31): the chip shows only in a column at least
/// [_MoreChip.target] high and wide, so its target is never cut; in a
/// column narrower than its pill, the pill and its label shrink to fit,
/// inside a target still [_MoreChip.target] each way.
class _StatusScrolling extends StatefulWidget {
  const _StatusScrolling({required this.child});

  final Widget child;

  @override
  State<_StatusScrolling> createState() => _StatusScrollingState();
}

class _StatusScrollingState extends State<_StatusScrolling> {
  final _controller = ScrollController();

  /// Whether more of the column lies below what shows.
  var _more = false;

  /// Less than this left below counts as the end: no more than the last
  /// card's own margin is cut, so there is nothing more to show, and the
  /// chip would only cover that card's last line (its "Clear" at large
  /// text, S03-13 AC2).
  static const _end = _overlayMargin;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _follow(ScrollMetrics metrics) {
    final more = metrics.extentAfter > _end;
    if (more != _more && mounted) setState(() => _more = more);
  }

  /// After each layout, as the cards come and go or the text grows: the
  /// scroll view's metrics, whether or not they changed.
  void _check() {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    if (position.hasContentDimensions && position.hasViewportDimension) {
      _follow(position);
    }
  }

  /// "More": on by what shows, less the chip's 48 dp, or to the end if
  /// that is nearer.
  void _scrollOn() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final shows = position.viewportDimension;
    final step = math.max(shows - _MoreChip.target, shows / 2);
    final to = math.min(position.pixels + step, position.maxScrollExtent);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.jumpTo(to);
    } else {
      unawaited(
        _controller.animateTo(
          to,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    return LayoutBuilder(
      // When more lies below, the scroll view fills the column's room, so
      // its constraints are the column's size.
      builder: (context, constraints) => _stack(
        chip:
            _more &&
            constraints.maxHeight >= _MoreChip.target &&
            constraints.maxWidth >= _MoreChip.target,
      ),
    );
  }

  Widget _stack({required bool chip}) {
    return Stack(
      // The column's own constraints, so it is as wide as before and as
      // tall as its cards, or the room it has.
      fit: StackFit.passthrough,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            _follow(notification.metrics);
            return false;
          },
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (notification) {
              if (notification.depth == 0) _follow(notification.metrics);
              return false;
            },
            child: SingleChildScrollView(
              controller: _controller,
              primary: false,
              child: widget.child,
            ),
          ),
        ),
        if (chip)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(heightFactor: 1, child: _MoreChip(onTap: _scrollOn)),
          ),
      ],
    );
  }
}

/// S05-15's sign: a pill with a down arrow and "More", in the theme's
/// `inverseSurface` and `onInverseSurface` (a snack bar's colors), 32 dp
/// high inside a touch target at least [target] high and wide (NFR-5). A
/// screen reader reads "More messages".
class _MoreChip extends StatelessWidget {
  const _MoreChip({required this.onTap});

  final VoidCallback onTap;

  /// The touch target's least height and width.
  static const target = 48.0;

  /// The pill's height.
  static const pill = 32.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      label: MapOverlayTexts.moreMessages,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('map-status-more'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: target,
            minHeight: target,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            // In a column narrower than the pill, the pill and its label
            // shrink to fit, inside the target (D47, S05-31).
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                key: const ValueKey('map-status-more-pill'),
                constraints: const BoxConstraints(minHeight: pill),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: ShapeDecoration(
                  color: colors.inverseSurface,
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_downward,
                      size: 18,
                      color: colors.onInverseSurface,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      MapOverlayTexts.more,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.onInverseSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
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
