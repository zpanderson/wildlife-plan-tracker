import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/census_providers.dart';
import '../../../core/data/census_service.dart';
import '../../../core/data/providers.dart';
import '../../../core/data/watch_providers.dart' show noRetry;
import '../../../core/domain/census/census_advice.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_records.dart';
import '../../../core/domain/census/census_validation.dart';
import '../../../core/domain/census/harvest.dart';
import '../../../core/domain/census/species.dart';
import '../../../core/domain/census/species_list.dart';
import '../../../core/domain/entry_validation.dart' show EntryField;
import '../../../core/domain/number_input.dart' show readDecimal;
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/asked.dart';
import '../../../core/widgets/species_picker.dart';
import 'census_part.dart';

/// What a new harvest record proposes (S07-11 AC2, AC3; design 6.1): the
/// property's last harvest's species, else the main species (S07-3 AC19:
/// the first listed species of a group with herd figures, white-tailed
/// deer by default), and its hunter. Read from the records, never stored.
final class HarvestProposals {
  const HarvestProposals({this.speciesKey, this.hunter});

  final String? speciesKey;
  final String? hunter;
}

/// Property [propertyId]'s last harvest record, as it changes.
final lastHarvestProvider = StreamProvider.autoDispose
    .family<LastHarvest?, String>(
      (ref, propertyId) => ref
          .watch(censusServiceProvider)
          .harvests
          .watchLastHarvest(propertyId),
      retry: noRetry,
    );

/// What a new harvest record of a property proposes ([HarvestProposals]):
/// loaded before the form shows, so the form opens with it (D42's
/// snapshot holds it). An error when the records, or with no harvest yet
/// the species list, can't be read; the form then proposes nothing.
final harvestProposalsProvider = Provider.autoDispose
    .family<AsyncValue<HarvestProposals>, CensusProposalsKey>((ref, key) {
      final last = ref.watch(lastHarvestProvider(key.propertyId));
      if (last case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!last.hasValue) return const AsyncLoading();
      if (last.requireValue case final found?) {
        return AsyncData(
          HarvestProposals(speciesKey: found.speciesKey, hunter: found.hunter),
        );
      }
      final species = ref.watch(propertySpeciesListProvider(key.propertyId));
      if (species case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!species.hasValue) return const AsyncLoading();
      final list = species.requireValue;
      return AsyncData(
        HarvestProposals(
          speciesKey: mainSpeciesKey(list.catalog, list.rows.values),
        ),
      );
    });

/// A harvest record's part of the Log work form (S07-11; CEN-6; design
/// 6.1, "A harvest record"): "Species", the sex chips, the date, a large
/// "Take photo" and the photos first; then "More details" with the age,
/// the weight, the antler measures (a male of a group with antler
/// measures), "Lactating" (a female of a group with lactation), "Number
/// harvested", "Hunter", "Location on map", "Notes" and "Counts as". Saved
/// as a `harvest_records` row; where it was taken is the entry's "Location
/// on map" (O79).
///
/// Which fields show is the species' group's facts and the sex, never a
/// species' name. A field hidden by a change of species or sex keeps its
/// stored value and isn't written; its text stays, and shows again with
/// the field (AC4, D41). The measures are written as the stored object
/// with only the changed keys set or removed (AC5, D59).
class HarvestPart extends CensusPart {
  HarvestPart(CensusPartSetup setup)
    : propertyId = setup.propertyId,
      _saved = setup.harvest,
      _host = setup.host,
      _proposals = setup.proposals {
    final saved = _saved;
    _species.value = saved?.speciesKey;
    _sex.value = saved?.sex;
    _openedAgeText = harvestFieldText(saved?.ageYears, 1);
    _age.text = _openedAgeText;
    _openedAgeClass = saved?.knownAgeClass;
    _ageClass.value = _openedAgeClass;
    _openedWeightText = harvestFieldText(saved?.weightLb, 1);
    _weight.text = _openedWeightText;
    _openedWeightKind = saved?.knownWeightKind;
    _weightKind.value = _openedWeightKind;
    _lactating.value = saved?.lactating;
    _quantity.text = '${saved?.quantity ?? 1}';
    _lastQuantity = _quantity.text;
    _openedMeasures = saved == null
        ? const {}
        : knownHarvestMeasures(saved.measurements);
    for (final measure in harvestMeasures) {
      final text = harvestFieldText(
        _openedMeasures[measure.key],
        measure.decimals,
      );
      _openedMeasureTexts[measure.key] = text;
      _measures[measure.key] = TextEditingController(text: text);
    }
    for (final notifier in [_species, _sex]) {
      notifier.addListener(notifyListeners);
    }
    _quantity.addListener(_quantityChanged);
  }

  final String propertyId;
  final HarvestInfo? _saved;
  final CensusFormHost? _host;
  final Object? _proposals;

  final _species = ValueNotifier<String?>(null);
  final _sex = ValueNotifier<String?>(null);
  final _age = TextEditingController();
  final _ageClass = ValueNotifier<String?>(null);
  final _weight = TextEditingController();
  final _weightKind = ValueNotifier<String?>(null);
  final _lactating = ValueNotifier<bool?>(null);
  final _quantity = TextEditingController();
  final _measures = <String, TextEditingController>{};

  late final String _openedAgeText;
  late final String? _openedAgeClass;
  late final String _openedWeightText;
  late final String? _openedWeightKind;
  late final Map<String, num> _openedMeasures;
  final _openedMeasureTexts = <String, String>{};

  /// Whether the antler fields and "Lactating" showed when the part was
  /// last built: a field hidden isn't written (AC4).
  var _antlersShown = false;
  var _lactationShown = false;

  /// The number harvested as typed, for "Counts as" (AC10).
  var _lastQuantity = '';

  @override
  CensusKind get kind => CensusKind.harvest;

  @override
  Object get inputs => [
    _species,
    _sex,
    _age,
    _ageClass,
    _weight,
    _weightKind,
    _lactating,
    _quantity,
    for (final measure in harvestMeasures) _measures[measure.key]!,
  ];

  @override
  HarvestFields? get openedDetail => switch (_saved) {
    null => null,
    final saved => HarvestFields(
      speciesKey: saved.speciesKey,
      quantity: saved.quantity,
      sex: saved.sex,
      ageYears: saved.ageYears,
      ageClass: saved.ageClass,
      weightLb: saved.weightLb,
      weightKind: saved.weightKind,
      lactating: saved.lactating,
      measurements: _openedMeasures,
    ),
  };

  /// The fields now (D41): a text as it opened is its stored value, a word
  /// this build doesn't know included; a hidden field is as it opened.
  @override
  HarvestFields detailNow() {
    final opened = openedDetail;
    return HarvestFields(
      speciesKey: _species.value ?? '',
      quantity: readWholeNumber(_quantity.text) ?? 1,
      sex: _sex.value,
      ageYears: _age.text == _openedAgeText
          ? opened?.ageYears
          : readDecimal(_age.text)?.value,
      ageClass: _ageClass.value == _openedAgeClass
          ? opened?.ageClass
          : _ageClass.value,
      weightLb: _weight.text == _openedWeightText
          ? opened?.weightLb
          : readDecimal(_weight.text)?.value,
      weightKind: _weightKind.value == _openedWeightKind
          ? opened?.weightKind
          : _weightKind.value,
      lactating: _lactationShown ? _lactating.value : opened?.lactating,
      measurements: _measuresNow(),
    );
  }

  Map<String, num> _measuresNow({bool? shown}) => harvestMeasuresNow(
    opened: _openedMeasures,
    openedTexts: _openedMeasureTexts,
    typed: {
      for (final MapEntry(:key, value: controller) in _measures.entries)
        key: controller.text,
    },
    shown: shown ?? _antlersShown,
  );

  @override
  int? get quantity => harvestQuantityError(_quantity.text) == null
      ? readWholeNumber(_quantity.text)
      : null;

  @override
  Set<EntryField> get entryFieldsInMoreDetails => const {
    EntryField.performedBy,
    EntryField.notes,
  };

  @override
  bool get moreDetailsHaveError =>
      ageError(_age.text) != null ||
      weightError(_weight.text) != null ||
      harvestQuantityError(_quantity.text) != null ||
      (_antlersShown &&
          harvestMeasures.any(
            (measure) => measure.error(_measures[measure.key]!.text) != null,
          ));

  @override
  bool get moreDetailsHaveValue =>
      _age.text.trim().isNotEmpty ||
      _ageClass.value != null ||
      _weight.text.trim().isNotEmpty ||
      _weightKind.value != null ||
      _lactating.value != null ||
      _quantity.text.trim() != '1' ||
      _measures.values.any((c) => c.text.trim().isNotEmpty);

  /// S07-11 AC2, AC3: the last harvest's species (else the main species)
  /// and its hunter, each when empty.
  @override
  void propose() {
    final proposals = _proposals;
    if (proposals is! HarvestProposals) return;
    if (_species.value == null) _species.value = proposals.speciesKey;
    final host = _host;
    final hunter = proposals.hunter;
    if (host != null &&
        host.performedBy.text.trim().isEmpty &&
        hunter != null) {
      host.performedBy.text = hunter;
    }
  }

  /// AC10: "Counts as" follows the number harvested (the form decides
  /// whether it still may).
  void _quantityChanged() {
    if (_quantity.text == _lastQuantity) return;
    _lastQuantity = _quantity.text;
    _host?.proposeAmount();
  }

  @override
  List<Widget> layout(BuildContext context, CensusFormSlots slots) => [
    Padding(padding: const EdgeInsets.only(bottom: 16), child: build(context)),
    slots.date,
    Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: FilledButton.tonalIcon(
        key: const ValueKey('harvest-take-photo'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(72)),
        onPressed: slots.takePhoto,
        icon: const Icon(Icons.photo_camera, size: 32),
        label: const Text(HarvestTexts.takePhoto),
      ),
    ),
    slots.photos,
    _HarvestAdvice(part: this),
    slots.details,
    slots.moreDetailsWith([
      _HarvestDetails(part: this),
      slots.performedBy,
      slots.locationOnMap,
      slots.notes,
    ]),
  ];

  /// "Species" and the sex chips.
  @override
  Widget build(BuildContext context) => _HarvestMain(part: this);

  @override
  void dispose() {
    for (final notifier in [_species, _sex]) {
      notifier.removeListener(notifyListeners);
    }
    _quantity.removeListener(_quantityChanged);
    for (final controller in [_age, _weight, _quantity, ..._measures.values]) {
      controller.dispose();
    }
    for (final notifier in [
      _species,
      _sex,
      _ageClass,
      _weightKind,
      _lactating,
    ]) {
      notifier.dispose();
    }
    super.dispose();
  }
}

InputDecoration _decoration(String label) => InputDecoration(
  labelText: label,
  border: const OutlineInputBorder(),
  errorMaxLines: 3,
);

const _gap = SizedBox(height: 16);

/// The species [key] as the property's list names it, or null while the
/// list loads, when it can't be read, or with none chosen.
SpeciesInfo? _infoOf(AsyncValue<PropertySpeciesList> list, String? key) =>
    key == null ? null : list.value?.info(key);

/// "Species" (the picker, S07-5; required, AC11) and the sex chips (AC2).
class _HarvestMain extends ConsumerStatefulWidget {
  const _HarvestMain({required this.part});

  final HarvestPart part;

  @override
  ConsumerState<_HarvestMain> createState() => _HarvestMainState();
}

class _HarvestMainState extends ConsumerState<_HarvestMain>
    with SheetAsking<_HarvestMain> {
  final _speciesField = GlobalKey<FormFieldState<String>>();

  Future<void> _pickSpecies() async {
    final asked = ask();
    final picked = await SpeciesPicker.open(
      context,
      propertyId: widget.part.propertyId,
    );
    if (!asked.still || picked == null) return;
    widget.part._species.value = picked.key;
    // Checked again, so "Choose a species" goes once one is chosen.
    _speciesField.currentState
      ?..didChange(picked.key)
      ..validate();
  }

  @override
  Widget build(BuildContext context) {
    final part = widget.part;
    final list = ref.watch(propertySpeciesListProvider(part.propertyId));
    return ListenableBuilder(
      listenable: part,
      builder: (context, _) {
        final key = part._species.value;
        final info = _infoOf(list, key);
        final chips = harvestSexChips(info);
        final name = list.hasError && key != null
            ? SpeciesTexts.loadFailed
            : info?.name ?? '';
        return Column(
          key: const ValueKey('census-part-harvest'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormField<String>(
              key: _speciesField,
              initialValue: key,
              validator: (_) => harvestSpeciesError(part._species.value),
              builder: (field) => InkWell(
                key: const ValueKey('harvest-species'),
                onTap: _pickSpecies,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: _decoration(HarvestTexts.species).copyWith(
                    suffixIcon: const Icon(Icons.chevron_right),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    errorText: field.errorText,
                  ),
                  child: Text(
                    name,
                    key: const ValueKey('harvest-species-name'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              key: const ValueKey('harvest-sex'),
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (word, label) in [
                  (HarvestSexes.male, chips.male),
                  (HarvestSexes.female, chips.female),
                ])
                  ChoiceChip(
                    key: ValueKey('harvest-sex-$word'),
                    label: Text(label),
                    selected: part._sex.value == word,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (selected) =>
                        part._sex.value = selected ? word : null,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// AC9: the advice on a deer without its age, weight or antler data, as
/// the fields are now.
class _HarvestAdvice extends ConsumerWidget {
  const _HarvestAdvice({required this.part});

  final HarvestPart part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(propertySpeciesListProvider(part.propertyId));
    return ListenableBuilder(
      listenable: Listenable.merge([
        part,
        part._age,
        part._weight,
        ...part._measures.values,
      ]),
      builder: (context, _) {
        // As a Save would write them, with the antler fields shown as
        // this build shows them (the details below are built after this).
        final group = _infoOf(list, part._species.value)?.group;
        final now = part.detailNow();
        final advice = harvestDataAdvice(
          group: group,
          sex: now.sex,
          ageYears: now.ageYears,
          weightLb: now.weightLb,
          measures: part._measuresNow(
            shown: harvestShowsAntlers(group, now.sex),
          ),
        );
        if (advice == null) return const SizedBox.shrink();
        return Padding(
          key: const ValueKey('harvest-data-advice'),
          padding: const EdgeInsets.only(bottom: 16),
          child: AdviceView(advice),
        );
      },
    );
  }
}

/// The harvest's own fields under "More details" (AC3), each checked as
/// typed ("Fields and their rules"); the antler fields and "Lactating"
/// only when the species' group and the sex call for them.
class _HarvestDetails extends ConsumerWidget {
  const _HarvestDetails({required this.part});

  final HarvestPart part;

  static const _number = TextInputType.numberWithOptions(decimal: true);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(propertySpeciesListProvider(part.propertyId));
    return ListenableBuilder(
      listenable: part,
      builder: (context, _) {
        final group = _infoOf(list, part._species.value)?.group;
        final sex = part._sex.value;
        final antlers = part._antlersShown = harvestShowsAntlers(group, sex);
        final lactation = part._lactationShown = harvestShowsLactation(
          group,
          sex,
        );
        return Column(
          key: const ValueKey('harvest-details'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field('harvest-age', HarvestTexts.ageYears, part._age, ageError),
            _gap,
            _Choice<String>(
              choiceKey: 'harvest-age-class',
              title: HarvestTexts.ageClass,
              value: part._ageClass,
              choices: [
                for (final word in AgeClasses.all) (word, ageClassLabel(word)),
              ],
            ),
            _gap,
            _field(
              'harvest-weight',
              HarvestTexts.weightLb,
              part._weight,
              weightError,
            ),
            _gap,
            _Choice<String>(
              choiceKey: 'harvest-weight-kind',
              title: HarvestTexts.weightKind,
              value: part._weightKind,
              choices: [
                for (final word in WeightKinds.all)
                  (word, weightKindLabel(word)),
              ],
            ),
            _gap,
            if (antlers)
              for (final measure in harvestMeasures) ...[
                _field(
                  'harvest-measure-${measure.key}',
                  measure.label,
                  part._measures[measure.key]!,
                  measure.error,
                  keyboard: measure.isWhole ? TextInputType.number : _number,
                ),
                _gap,
              ],
            if (lactation) ...[
              _Choice<bool>(
                choiceKey: 'harvest-lactating',
                title: HarvestTexts.lactating,
                value: part._lactating,
                choices: const [
                  (true, HarvestTexts.yes),
                  (false, HarvestTexts.no),
                ],
              ),
              _gap,
            ],
            _field(
              'harvest-quantity',
              HarvestTexts.quantity,
              part._quantity,
              harvestQuantityError,
              keyboard: TextInputType.number,
            ),
            _gap,
          ],
        );
      },
    );
  }

  static Widget _field(
    String key,
    String label,
    TextEditingController controller,
    String? Function(String text) error, {
    TextInputType keyboard = _number,
  }) => TextFormField(
    key: ValueKey(key),
    autovalidateMode: AutovalidateMode.onUserInteraction,
    controller: controller,
    decoration: _decoration(label),
    keyboardType: keyboard,
    validator: (text) => error(text ?? ''),
  );
}

/// A choice of one word or none, as chips ("Age class", "Weight type",
/// "Lactating"): tapping the chip selected leaves none (not recorded).
class _Choice<T extends Object> extends StatelessWidget {
  const _Choice({
    required this.choiceKey,
    required this.title,
    required this.value,
    required this.choices,
  });

  final String choiceKey;
  final String title;
  final ValueNotifier<T?> value;
  final List<(T, String)> choices;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<T?>(
    valueListenable: value,
    builder: (context, chosen, _) => Column(
      key: ValueKey(choiceKey),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (word, label) in choices)
              ChoiceChip(
                key: ValueKey('$choiceKey-$word'),
                label: Text(label),
                selected: chosen == word,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (selected) => value.value = selected ? word : null,
              ),
          ],
        ),
      ],
    ),
  );
}
