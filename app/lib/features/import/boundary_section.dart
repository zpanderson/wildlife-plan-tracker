import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/drawing.dart' show DrawingTarget;
import '../../core/domain/map/geometry.dart' show acresLabel, areaAcres;
import '../../core/domain/number_input.dart';
import '../../core/widgets/advice_view.dart';

/// The words of the Property step's boundary (S15-3; plan-places.md 2).
abstract final class BoundarySectionTexts {
  static const title = 'Boundary on the map';
  static const optional = '$title (optional)';
  static const notDrawn =
      'Not drawn yet. Once it is, the map opens on your land.';

  /// Not drawn, but its place is marked.
  static const marked = 'Not drawn yet. The map opens where you marked it.';
  static const draw = 'Draw boundary';
  static const mark = 'Mark where it is';

  /// "Drawn · 212.4 acres. Change it on the Map tab."
  static String drawn(double? acres) =>
      'Drawn · ${acresLabel(acres)}. Change it on the Map tab.';

  /// How the typed total differs from the boundary's [acres]: "Total acres
  /// says 215. The boundary measures 212.4." [total] is null for text that
  /// isn't a number.
  static String differs({
    required bool empty,
    required double? total,
    required double acres,
  }) => [
    if (empty)
      'Total acres is empty.'
    else if (total != null)
      'Total acres says ${formatNumber(total)}.',
    'The boundary measures ${boundaryAcresNumber(acres)}.',
  ].join(' ');

  /// Why there is no "Use" then.
  static String wildlifeOver(double wildlife) =>
      'Wildlife acres (${formatNumber(wildlife)}) is more than that.';

  static String use(double acres) => 'Use ${boundaryAcresNumber(acres)}';
}

/// The property's boundary in the wizard's Property step (S15-3): not
/// drawn, with "Draw boundary" and "Mark where it is"; or drawn, with how
/// Total acres differs from it. It is optional and stops nothing.
///
/// It reads the stored property, so it is right after a drawing, and when
/// the wizard is opened again. The boundary is saved by the drawing screen;
/// Total acres is only offered to the step's own field ([onUse]), which Next
/// saves (F6).
class BoundarySection extends ConsumerStatefulWidget {
  const BoundarySection({
    super.key,
    required this.property,
    required this.totalAcres,
    required this.wildlifeAcres,
    required this.onUse,
  });

  /// The property as the step opened with it.
  final Property property;

  /// The step's fields, as typed.
  final TextEditingController totalAcres;
  final TextEditingController wildlifeAcres;

  /// "Use 212.4": the text for Total acres.
  final ValueChanged<String> onUse;

  @override
  ConsumerState<BoundarySection> createState() => _BoundarySectionState();
}

class _BoundarySectionState extends ConsumerState<BoundarySection> {
  /// The boundary measured last, so typing doesn't measure it again.
  ({String boundary, double? acres})? _measured;

  double? _acresOf(String boundary) {
    if (_measured case final last? when last.boundary == boundary) {
      return last.acres;
    }
    final area = readBoundary(boundary).area;
    final acres = area == null ? null : areaAcres(area);
    _measured = (boundary: boundary, acres: acres);
    return acres;
  }

  /// Opens a map screen; the keyboard doesn't come back over what it changed.
  void _open(String route) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.property.id;
    final property = ref.watch(propertyProvider(id)).value ?? widget.property;
    final boundary = property.boundary;
    final theme = Theme.of(context);
    return Column(
      key: const ValueKey('boundary-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          boundary == null
              ? BoundarySectionTexts.optional
              : BoundarySectionTexts.title,
          style: theme.labelText,
        ),
        const SizedBox(height: AppSpace.labelGap),
        if (boundary == null) ...[
          Text(
            property.mapPoint == null
                ? BoundarySectionTexts.notDrawn
                : BoundarySectionTexts.marked,
          ),
          const SizedBox(height: AppSpace.s),
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            children: [
              _button(
                BoundarySectionTexts.draw,
                () => _open(AppRoutes.drawOnMap(id, DrawingTarget.boundary)),
              ),
              _button(
                BoundarySectionTexts.mark,
                () => _open(AppRoutes.placeOnMap(id)),
              ),
            ],
          ),
        ] else ...[
          Text(BoundarySectionTexts.drawn(_acresOf(boundary))),
          ListenableBuilder(
            listenable: Listenable.merge([
              widget.totalAcres,
              widget.wildlifeAcres,
            ]),
            builder: (_, _) => _difference(_acresOf(boundary)),
          ),
        ],
      ],
    );
  }

  /// How Total acres as typed differs from [measured], with the offer.
  Widget _difference(double? measured) {
    final total = readPositiveNumber(widget.totalAcres.text).value;
    final offer = boundaryAcresOffer(
      boundaryAcres: measured,
      totalAcres: total,
      wildlifeAcres: readPositiveNumber(widget.wildlifeAcres.text).value,
    );
    final (acres, over) = switch (offer) {
      NoAcresOffer() => (null, null),
      UseBoundaryAcres(:final acres) => (acres, null),
      WildlifeAcresTooHigh(:final acres, :final wildlifeAcres) => (
        acres,
        wildlifeAcres,
      ),
    };
    if (acres == null) return const SizedBox.shrink();
    final differs = BoundarySectionTexts.differs(
      empty: widget.totalAcres.text.trim().isEmpty,
      total: total,
      acres: acres,
    );
    return Column(
      key: const ValueKey('boundary-difference'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpace.s),
        AdviceView(
          Advice.note(
            over == null
                ? differs
                : '$differs ${BoundarySectionTexts.wildlifeOver(over)}',
          ),
        ),
        if (over == null) ...[
          const SizedBox(height: AppSpace.s),
          _button(
            BoundarySectionTexts.use(acres),
            () => widget.onUse(formatNumber(acres)),
          ),
        ],
      ],
    );
  }

  static Widget _button(String text, VoidCallback onPressed) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
    ),
    onPressed: onPressed,
    child: Text(text, textAlign: TextAlign.center),
  );
}
