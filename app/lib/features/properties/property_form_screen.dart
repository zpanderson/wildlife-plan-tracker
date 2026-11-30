import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/current_property.dart';
import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/catalog/property_location.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/property_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/number_input.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/text_input.dart';
import '../../core/widgets/acreage_notice.dart';
import '../../core/widgets/county_field.dart';
import '../../core/widgets/district_section.dart';
import '../../core/widgets/ecoregion_field.dart';
import '../../core/widgets/form_validation.dart';

/// "Add property" (no [propertyId]) or "Edit property" (S01-7 AC2–AC5,
/// AC9). A full-screen route outside the shell.
class PropertyFormScreen extends ConsumerWidget {
  const PropertyFormScreen({super.key, this.propertyId});

  /// The property to edit; null to add one.
  final String? propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = propertyId;
    if (id == null) return const _PropertyForm(initial: null);
    final property = ref.watch(propertyProvider(id));
    return switch (property) {
      AsyncValue(hasValue: true, value: final Property found) => _PropertyForm(
        key: ValueKey(found.id),
        initial: found,
      ),
      AsyncValue(hasValue: true) => const _MissingProperty(),
      AsyncValue(:final error?) => _MissingProperty(error: error),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Edit property')),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _MissingProperty extends StatelessWidget {
  const _MissingProperty({this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit property')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            error == null
                ? 'This property no longer exists.'
                : "This property couldn't be loaded.",
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

/// A growable list of text rows, such as account numbers or owners.
class _TextRows {
  _TextRows(Iterable<String> values) {
    values.forEach(add);
  }

  final List<({int key, TextEditingController controller})> rows = [];
  int _nextKey = 0;

  void add([String text = '']) => rows.add((
    key: _nextKey++,
    controller: TextEditingController(text: text),
  ));

  void removeAt(int index) => rows.removeAt(index).controller.dispose();

  List<String> get values => cleanEntries(rows.map((r) => r.controller.text));

  /// The text of the rows above row [index].
  List<String> textsBefore(int index) => [
    for (final row in rows.take(index)) row.controller.text,
  ];

  void dispose() {
    for (final row in rows) {
      row.controller.dispose();
    }
  }
}

class _PropertyForm extends ConsumerStatefulWidget {
  const _PropertyForm({super.key, required this.initial});

  final Property? initial;

  @override
  ConsumerState<_PropertyForm> createState() => _PropertyFormState();
}

class _PropertyFormState extends ConsumerState<_PropertyForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);

  /// County, district and ecoregion (S02-6).
  late var _location = widget.initial?.location ?? const PropertyLocation();

  /// Whether Sprint 1's ecoregion text was matched to the list yet (AC9).
  var _ecoregionMatched = false;
  late final _totalAcres = TextEditingController(
    text: _numberText(widget.initial?.totalAcres),
  );
  late final _wildlifeAcres = TextEditingController(
    text: _numberText(widget.initial?.wildlifeAcres),
  );
  late final _accountNumbers = _TextRows(
    widget.initial?.accountNumbers ?? const [],
  );
  late final _owners = _TextRows(widget.initial?.owners ?? const []);

  /// Total and wildlife acres, each checked again when the other changes
  /// (S02-7 AC6, S02-8).
  final _totalKey = GlobalKey<FormFieldState<String>>();
  final _wildlifeKey = GlobalKey<FormFieldState<String>>();
  var _saving = false;

  static String _numberText(double? value) =>
      value == null ? '' : formatNumber(value);

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    for (final controller in [_name, _totalAcres, _wildlifeAcres]) {
      controller.dispose();
    }
    _accountNumbers.dispose();
    _owners.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    // Every error shows, and the first is brought into view (S02-7 AC7).
    if (!await validateAndReveal(_formKey.currentState!)) return;
    if (!mounted) return;
    _saving = true;
    // Start from the saved property, so fields this form doesn't show (such
    // as the report fields) are kept.
    final initialProperty = widget.initial;
    final fields =
        (initialProperty == null
                ? const PropertyFields(name: '')
                : PropertyFields.of(initialProperty))
            .copyWith(
              name: _name.text.trim(),
              county: _location.county,
              countyFips: _location.countyFips,
              appraisalDistrict: _location.district,
              appraisalDistrictWebsite: _location.districtWebsite,
              appraisalDistrictPhone: _location.districtPhone,
              appraisalDistrictAddress: _location.districtAddress,
              totalAcres: readPositiveNumber(_totalAcres.text).value,
              wildlifeAcres: readPositiveNumber(_wildlifeAcres.text).value,
              ecoregion: _location.ecoregion,
              ecoregionKey: _location.ecoregionKey,
              accountNumbers: [
                for (final number in _accountNumbers.values)
                  cleanAccountNumber(number),
              ],
              owners: [
                for (final owner in _owners.values) collapseSpaces(owner),
              ],
            );
    final router = GoRouter.of(context);
    final repository = ref.read(propertyRepositoryProvider);
    try {
      final initial = widget.initial;
      if (initial == null) {
        final property = await repository.create(fields);
        await selectCurrentProperty(ref, property.id);
      } else {
        await repository.update(initial.id, fields);
      }
    } finally {
      _saving = false;
    }
    router.go(AppRoutes.home);
  }

  void _setLocation(PropertyLocation location) =>
      setState(() => _location = location);

  @override
  Widget build(BuildContext context) {
    final ecoregions = ref.watch(ecoregionDataProvider).value;
    if (ecoregions != null && !_ecoregionMatched) {
      _ecoregionMatched = true;
      _location = _location.matchEcoregionText(ecoregions);
    }
    final title = _isEdit ? 'Edit property' : 'Add property';
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      // Each field checks itself as the user types (S02-7 AC5); a
      // form-level mode would check every field once any one changed.
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(
                _name,
                'Name',
                validator: propertyNameError,
                capitalization: TextCapitalization.words,
              ),
              CountyField(location: _location, onChanged: _setLocation),
              DistrictSection(location: _location),
              _field(
                _totalAcres,
                'Total acres',
                fieldKey: _totalKey,
                validator: (text) => acreageErrors(
                  totalAcres: text,
                  wildlifeAcres: _wildlifeAcres.text,
                ).total,
                number: true,
                onChanged: (_) => _wildlifeKey.currentState?.validate(),
              ),
              _field(
                _wildlifeAcres,
                'Wildlife acres',
                fieldKey: _wildlifeKey,
                validator: (text) => acreageErrors(
                  totalAcres: _totalAcres.text,
                  wildlifeAcres: text,
                ).wildlife,
                number: true,
                // The minimum acreage note follows the typing (S02-8 AC6).
                helper: acreageNoticeFor(
                  ref,
                  wildlifeAcres: _wildlifeAcres.text,
                  ecoregionKey: _location.ecoregionKey,
                ),
                onChanged: (_) {
                  setState(() {});
                  _totalKey.currentState?.validate();
                },
              ),
              EcoregionField(location: _location, onChanged: _setLocation),
              const SizedBox(height: 8),
              _rowsSection(
                rows: _accountNumbers,
                heading: 'Appraisal account numbers',
                rowLabel: 'Account number',
                addLabel: 'Add account number',
                removeTooltip: 'Remove account number',
                validator: (text, earlier) =>
                    accountNumberError(text, earlier: earlier),
              ),
              const SizedBox(height: 8),
              _rowsSection(
                rows: _owners,
                heading: 'Owners',
                rowLabel: 'Owner',
                addLabel: 'Add owner',
                removeTooltip: 'Remove owner',
                capitalization: TextCapitalization.words,
                validator: (text, earlier) =>
                    ownerError(text, earlier: earlier),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? Function(String text)? validator,
    bool number = false,
    TextCapitalization capitalization = TextCapitalization.none,
    GlobalKey<FormFieldState<String>>? fieldKey,
    ValueChanged<String>? onChanged,
    Widget? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        autovalidateMode: AutovalidateMode.onUserInteraction,
        key: fieldKey,
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          errorMaxLines: 3,
          helper: helper,
        ),
        validator: validator == null ? null : (text) => validator(text ?? ''),
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        textCapitalization: capitalization,
        textInputAction: TextInputAction.next,
      ),
    );
  }

  Widget _rowsSection({
    required _TextRows rows,
    required String heading,
    required String rowLabel,
    required String addLabel,
    required String removeTooltip,
    required String? Function(String text, List<String> earlier) validator,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(heading, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final (index, row) in rows.rows.indexed)
          Padding(
            key: ValueKey('$heading-${row.key}'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: row.controller,
                    decoration: InputDecoration(
                      labelText: rowLabel,
                      border: const OutlineInputBorder(),
                      errorMaxLines: 3,
                    ),
                    textCapitalization: capitalization,
                    // Rows below may now repeat this one, or no longer do.
                    onChanged: (_) => setState(() {}),
                    validator: (text) =>
                        validator(text ?? '', rows.textsBefore(index)),
                  ),
                ),
                IconButton(
                  tooltip: removeTooltip,
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => setState(() => rows.removeAt(index)),
                ),
              ],
            ),
          ),
        TextButton.icon(
          onPressed: () => setState(rows.add),
          icon: const Icon(Icons.add),
          label: Text(addLabel),
        ),
      ],
    );
  }
}
