import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/census_providers.dart';
import '../../../core/data/census_service.dart' show CountKey;
import '../../../core/domain/census/census_texts.dart';
import '../../../core/domain/census/census_validation.dart';
import '../../../core/domain/census/count_lines.dart';
import '../../../core/domain/census/species.dart';
import '../../../core/domain/census/species_list.dart';
import '../../../core/widgets/asked.dart';
import '../../../core/widgets/species_picker.dart';

/// The counts table's state (S07-7 AC5; D58): one row a species, one
/// number a class of the species' label set, each starting at the sum as
/// stored. An empty cell is 0. Shared by every census kind with counts
/// (S07-8, S07-10).
///
/// The table's rows are species keys; a cell's text field is made when its
/// row is first shown, since a class's label comes from the species file.
/// The cells of the counts as stored are made at once, with their sums.
class CountsTableController extends ChangeNotifier {
  CountsTableController({SurveyTotals? opened}) {
    final totals = opened ?? SurveyTotals.empty;
    final species = [...totals.speciesKeys]
      ..sort((a, b) {
        final byTotal = totals
            .speciesTotal(b)
            .compareTo(totals.speciesTotal(a));
        return byTotal != 0 ? byTotal : a.compareTo(b);
      });
    for (final speciesKey in species) {
      _rows.add(speciesKey);
      for (final MapEntry(key: classKey, value: count)
          in totals.classesOf(speciesKey).entries) {
        final key = (speciesKey: speciesKey, classKey: classKey);
        _opened[key] = count;
        _cell(key, text: count == 0 ? '' : '$count');
      }
    }
  }

  final _rows = <String>[];
  final _opened = <CountKey, int>{};
  final _cells = <CountKey, TextEditingController>{};

  /// The species in the table, top to bottom.
  List<String> get rows => List.unmodifiable(_rows);

  /// The numbers the table opened with: the sums as stored.
  Map<CountKey, int> get opened => Map.unmodifiable(_opened);

  /// What the form's session compares (D42): the rows, and each cell's text
  /// as typed where it isn't empty. A cell made empty when its row shows
  /// changes nothing.
  Object get inputs => [
    ..._rows,
    {
      for (final MapEntry(:key, value: cell) in _cells.entries)
        if (cell.text.isNotEmpty)
          '${key.speciesKey}/${key.classKey}': cell.text,
    },
  ];

  /// Cell [key]'s text field, made empty when it has none yet.
  TextEditingController cell(CountKey key) => _cell(key);

  TextEditingController _cell(CountKey key, {String text = ''}) =>
      _cells.putIfAbsent(
        key,
        () => TextEditingController(text: text)..addListener(notifyListeners),
      );

  /// Adds a row for [speciesKey] at the end; a species already in the table
  /// isn't added again. True when it was added.
  bool add(String speciesKey) {
    if (_rows.contains(speciesKey)) return false;
    _rows.add(speciesKey);
    notifyListeners();
    return true;
  }

  /// The numbers now, by species and class: each cell read as a whole
  /// number, an empty one as 0. Read after the cells were checked.
  Map<CountKey, int> countsNow() => {
    for (final MapEntry(:key, value: cell) in _cells.entries)
      key: readWholeNumber(cell.text) ?? 0,
  };

  @override
  void dispose() {
    for (final cell in _cells.values) {
      cell.dispose();
    }
    super.dispose();
  }
}

/// The class keys a row shows for [species]: its label set's, in order,
/// then any class stored for it that the set doesn't name ("Other").
List<String> rowClassKeys(SpeciesInfo species, Iterable<String> stored) {
  final named = species.labels?.classKeys ?? const <String>[];
  return [
    ...named,
    for (final classKey in stored)
      if (!named.contains(classKey)) classKey,
  ];
}

/// The counts table (S07-7 AC5, AC11): "Counts", one row a species with a
/// number field a class, and "Count another species", which opens the
/// species picker (S07-5). The table scrolls sideways, so no field is
/// squeezed at a large text size.
class CountsTable extends ConsumerStatefulWidget {
  const CountsTable({
    super.key,
    required this.propertyId,
    required this.controller,
  });

  final String propertyId;
  final CountsTableController controller;

  /// A cell's width at 100% text: room for "Unidentified" as its label.
  static const cellWidth = 132.0;

  /// The species' name column's width at 100% text.
  static const nameWidth = 140.0;

  @override
  ConsumerState<CountsTable> createState() => _CountsTableState();
}

class _CountsTableState extends ConsumerState<CountsTable>
    with SheetAsking<CountsTable> {
  /// "Count another species": the picker, then the species' row.
  Future<void> _addSpecies() async {
    final asked = ask();
    final picked = await SpeciesPicker.open(
      context,
      propertyId: widget.propertyId,
    );
    if (!asked.still || picked == null) return;
    widget.controller.add(picked.key);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = ref.watch(propertySpeciesListProvider(widget.propertyId));
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        key: const ValueKey('counts-table'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(CensusTexts.counts, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (controller.rows.isNotEmpty)
            if (list.value case final species?)
              _table(context, species)
            else if (list.hasError)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(SpeciesTexts.loadFailed),
              )
            else
              const Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: CircularProgressIndicator()),
              ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey('count-another-species'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _addSpecies,
              icon: const Icon(Icons.add),
              label: const Text(CensusTexts.countAnotherSpecies),
            ),
          ),
        ],
      ),
    );
  }

  Widget _table(BuildContext context, PropertySpeciesList list) {
    final scale = MediaQuery.textScalerOf(context);
    final cellWidth = scale.scale(CountsTable.cellWidth);
    final nameWidth = scale.scale(CountsTable.nameWidth);
    final controller = widget.controller;
    final stored = <String, List<String>>{};
    for (final key in controller.opened.keys) {
      stored.putIfAbsent(key.speciesKey, () => []).add(key.classKey);
    }
    return SingleChildScrollView(
      key: const ValueKey('counts-table-scroll'),
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final speciesKey in controller.rows)
            _row(
              context,
              list.info(speciesKey),
              rowClassKeys(list.info(speciesKey), stored[speciesKey] ?? []),
              nameWidth: nameWidth,
              cellWidth: cellWidth,
            ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    SpeciesInfo species,
    List<String> classKeys, {
    required double nameWidth,
    required double cellWidth,
  }) {
    final theme = Theme.of(context);
    return Padding(
      key: ValueKey('counts-row-${species.key}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: nameWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: 16, right: 8),
              child: Text(species.name, style: theme.textTheme.bodyLarge),
            ),
          ),
          for (final classKey in classKeys)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: SizedBox(
                width: cellWidth,
                child: _CountCell(
                  key: ValueKey('count-cell-${species.key}-$classKey'),
                  label: species.classLabel(classKey).label,
                  controller: widget.controller.cell((
                    speciesKey: species.key,
                    classKey: classKey,
                  )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One number of the counts table: a whole number, 0 to 9,999, checked as
/// typed ("Fields and their rules"); empty is 0.
class _CountCell extends StatelessWidget {
  const _CountCell({super.key, required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextFormField(
    autovalidateMode: AutovalidateMode.onUserInteraction,
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      errorMaxLines: 4,
    ),
    keyboardType: TextInputType.number,
    validator: (text) => censusCountError(text ?? ''),
  );
}
