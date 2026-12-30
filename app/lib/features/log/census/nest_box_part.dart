import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_theme.dart';
import '../../../core/data/census_service.dart';
import '../../../core/domain/advice.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/nest_box_check.dart';
import '../../../core/domain/census/nest_box_texts.dart';
import '../../../core/domain/map/practice_places.dart';
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/entry_texts.dart';
import 'census_part.dart';
import 'property_boxes.dart';

/// A nest box check's part of the Log work form (S17-5; nest box design
/// 5.5): the round's boxes, each with what was found in it, and "Check
/// boxes", which saves the entry and opens the box screen. It has no detail
/// row: the findings are saved box by box there, and the boxes picked are
/// the form's places.
class NestBoxPart extends CensusPart {
  NestBoxPart(CensusPartSetup setup)
    : _propertyId = setup.propertyId,
      _host = setup.host;

  final String _propertyId;
  final CensusFormHost? _host;

  @override
  CensusKind get kind => CensusKind.nestBoxCheck;

  /// Nothing of its own: the boxes picked are the form's.
  @override
  Object? get inputs => null;

  @override
  CensusDetailFields? get openedDetail => null;

  @override
  CensusDetailFields? detailNow() => null;

  @override
  PracticePlaces get places => PracticePlaces(types: boxTypes);

  @override
  Widget build(BuildContext context) => switch (_host) {
    final host? => _RoundBoxes(propertyId: _propertyId, host: host),
    null => const SizedBox.shrink(),
  };

  /// The date and who came first, then the boxes picked and what was found
  /// in them, and the rest as in every census form.
  @override
  List<Widget> layout(BuildContext context, CensusFormSlots slots) => [
    slots.date,
    slots.performedBy,
    slots.locationOnMap,
    build(context),
    slots.details,
    slots.notes,
    slots.photos,
    slots.moreDetails,
  ];
}

class _RoundBoxes extends ConsumerWidget {
  const _RoundBoxes({required this.propertyId, required this.host});

  final String propertyId;
  final CensusFormHost host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final read = ref.watch(propertyBoxesProvider(propertyId));
    final boxes = read.value;
    final chosen = host.featureIds;
    return Padding(
      key: const ValueKey('census-part-nestBoxCheck'),
      padding: const EdgeInsets.only(bottom: AppSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(BoxCheckTexts.boxes, style: theme.sectionText),
          const SizedBox(height: AppSpace.s),
          if (read.hasError)
            const Text(EntryTexts.loadFailed)
          else if (boxes != null)
            ..._list(boxes, chosen),
        ],
      ),
    );
  }

  List<Widget> _list(PropertyBoxes boxes, Set<String> chosen) {
    final checks = boxes.checksOf(host.entryId);
    // Taking a box out of the entry takes its finding with it.
    final takenOut = [
      for (final id in checks.keys)
        if (!chosen.contains(id)) ?boxes.box(id)?.name,
    ];
    final round = boxes.roundOf(
      entryId: host.entryId,
      date: host.date,
      featureIds: chosen,
    );
    return [
      if (round.listed.isEmpty)
        const Text(BoxCheckTexts.noBoxes)
      else
        CheckBoxesButton(onPressed: host.canSave ? host.checkBoxes : null),
      if (takenOut.isNotEmpty)
        Padding(
          key: const ValueKey('nest-box-taken-out'),
          padding: const EdgeInsets.only(top: AppSpace.s),
          child: AdviceView(Advice.note(BoxCheckTexts.takenOut(takenOut))),
        ),
      for (final box in round.listed)
        RoundBoxRow(box: box, check: checks[box.id], species: boxes.species),
    ];
  }
}
