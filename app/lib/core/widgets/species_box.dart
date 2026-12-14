import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/census_providers.dart';
import '../data/census_mappers.dart';
import '../data/providers.dart';
import '../domain/census/census_validation.dart';
import '../domain/census/species.dart';
import '../domain/census/species_list.dart';
import 'advice_view.dart';
import 'asked.dart';
import 'discard_guard.dart';

/// Opens "Add a species" on property [propertyId] (S07-5 AC3), or, with
/// [editing] (a property's own species), "Edit species". Returns the
/// species as saved, or null when the box was left without saving.
///
/// Shared by the "Species" screen and the forms' species picker (D10).
Future<PropertySpeciesChoice?> showSpeciesBox(
  BuildContext context, {
  required String propertyId,
  PropertySpeciesChoice? editing,
}) => showDialog<PropertySpeciesChoice>(
  context: context,
  builder: (_) => SpeciesBox(propertyId: propertyId, editing: editing),
);

/// The "Add a species" and "Edit species" box (S07-5 AC3 to AC5; CEN-7,
/// D59).
///
/// - "Name": required, 60 characters at most, checked as typed (NFR-14).
///   A name another of the property's species already has (trimmed,
///   without case) is advised as a Recommendation and still saves (AC4,
///   O18).
/// - "Kind": the file's groups by name, "Other" for a new species.
/// - "Add" writes a property's own species, listed, with a key made once
///   (`custom.` and a UUID v4); "Save" writes its name and its kind, each
///   only when changed (D41). A catalog species is never edited here.
/// - Left with a change, it asks "Discard changes?" (D42); a refused or
///   failed write says "The species list couldn't be saved." over the box,
///   which keeps what was typed (D45).
class SpeciesBox extends ConsumerStatefulWidget {
  const SpeciesBox({super.key, required this.propertyId, this.editing});

  final String propertyId;

  /// The property's own species to edit; null to add one.
  final PropertySpeciesChoice? editing;

  @override
  ConsumerState<SpeciesBox> createState() => _SpeciesBoxState();
}

class _SpeciesBoxState extends ConsumerState<SpeciesBox>
    with SheetAsking<SpeciesBox> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.editing?.name ?? '');

  /// The kind as opened: the stored group, kept as stored (known or not)
  /// unless the user picks another (D41); "Other" for a new species.
  late final String _initialKind = widget.editing?.group ?? SpeciesGroups.other;
  late var _kind = _initialKind;

  /// The box's life (D42): its inputs are the name as typed and the kind.
  late final _session = FormSession(inputs: () => [_name, _kind]);

  bool get _adding => widget.editing == null;

  @override
  void dispose() {
    _session.dispose();
    _name.dispose();
    super.dispose();
  }

  /// "Add" or "Save": checks the name, writes, and returns the species
  /// saved. A refusal shows over the box and the box stays as typed.
  Future<void> _save() {
    final asked = ask();
    return _session.save<PropertySpeciesChoice>(
      check: () => _formKey.currentState?.validate() ?? false,
      write: _write,
      refused: SpeciesTexts.saveFailed,
      done: (saved) {
        _session.leave();
        if (!asked.still) return;
        Navigator.of(context).pop(saved);
      },
    );
  }

  Future<PropertySpeciesChoice> _write() async {
    final repository = ref.read(propertySpeciesRepositoryProvider);
    final editing = widget.editing;
    if (editing == null) {
      return (await repository.addCustom(
        widget.propertyId,
        name: _name.text,
        group: _kind,
      )).toPropertySpeciesChoice();
    }
    final name = _name.text.trim();
    final newName = name == editing.name ? null : name;
    final newKind = _kind == _initialKind ? null : _kind;
    if (newName == null && newKind == null) return editing;
    return (await repository.rename(
      widget.propertyId,
      editing.key,
      name: newName,
      group: newKind,
    )).toPropertySpeciesChoice();
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(propertySpeciesListProvider(widget.propertyId));
    final title = Text(
      _adding ? SpeciesTexts.addSpecies : SpeciesTexts.editSpecies,
    );
    final Widget content;
    final ready = list.value;
    if (list.hasError) {
      content = const Text(SpeciesTexts.loadFailed);
    } else if (ready == null) {
      content = const Center(child: CircularProgressIndicator());
    } else {
      content = _form(ready);
    }
    return _BoxMessenger(
      child: DiscardGuard(
        session: _session,
        child: AlertDialog(
          key: const ValueKey('species-box'),
          scrollable: true,
          title: title,
          content: content,
          actions: [
            TextButton(
              key: const ValueKey('species-box-cancel'),
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text(SpeciesTexts.cancel),
            ),
            TextButton(
              key: const ValueKey('species-box-save'),
              onPressed: ready == null ? null : _save,
              child: Text(_adding ? SpeciesTexts.add : SpeciesTexts.save),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(PropertySpeciesList list) {
    final advice = list.sameNameAdvice(_name.text, except: widget.editing?.key);
    final kinds = list.kinds;
    final shownKind = kinds.any((k) => k.key == _kind)
        ? _kind
        : list.defaultKind;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const ValueKey('species-box-name'),
            controller: _name,
            autofocus: _adding,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: SpeciesTexts.name,
              border: OutlineInputBorder(),
            ),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (text) => customSpeciesNameError(text ?? ''),
            onChanged: (_) => setState(() {}),
          ),
          if (advice != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AdviceView(
                advice,
                textKey: const ValueKey('species-box-same-name'),
              ),
            ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const ValueKey('species-box-kind'),
            initialValue: shownKind,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: SpeciesTexts.kind,
              border: OutlineInputBorder(),
            ),
            items: [
              for (final kind in kinds)
                DropdownMenuItem(value: kind.key, child: Text(kind.name)),
            ],
            // A kind's name wraps at large text rather than being cut.
            itemHeight: null,
            onChanged: (value) {
              if (value == null) return;
              setState(() => _kind = value);
            },
          ),
        ],
      ),
    );
  }
}

/// The box's own messenger: a refused write's message shows over the box,
/// where it can be read, rather than under the dialog's barrier. Unlike
/// `SheetMessenger`, it is above the box, so the form session's Save finds
/// it (`ScaffoldMessenger.maybeOf`). It takes no taps: a tap outside the
/// box reaches the barrier as before.
class _BoxMessenger extends StatelessWidget {
  const _BoxMessenger({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ScaffoldMessenger(
    child: Stack(
      children: [
        child,
        const Positioned.fill(
          child: IgnorePointer(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SizedBox.shrink(),
            ),
          ),
        ),
      ],
    ),
  );
}
