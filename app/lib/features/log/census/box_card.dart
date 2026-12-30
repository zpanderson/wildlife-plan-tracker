import 'dart:async';

import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_routes.dart';
import '../../../core/app/app_theme.dart';
import '../../../core/domain/advice.dart';
import '../../../core/domain/census/census_validation.dart';
import '../../../core/domain/census/nest_box_check.dart';
import '../../../core/domain/census/nest_box_rules.dart';
import '../../../core/domain/census/nest_box_texts.dart';
import '../../../core/domain/census/species_list.dart';
import '../../../core/domain/map/logged_site.dart' show findingPositionLabel;
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/asked.dart';
import '../../../core/widgets/discard_guard.dart';
import '../../../core/widgets/form_validation.dart';
import '../../../core/widgets/species_picker.dart';

/// One box of a round (S17-6; nest box design 1.3): what is in it, whose it
/// is, how many, what was done, and a note. It is a form of its own (D42):
/// "Save and next" saves it, and leaving it another way asks when something
/// was changed.
class BoxCard extends StatefulWidget {
  const BoxCard({
    super.key,
    required this.propertyId,
    required this.box,
    required this.position,
    required this.date,
    required this.entryId,
    required this.checks,
    required this.species,
    required this.opened,
    required this.isLast,
    required this.onSave,
    required this.onNext,
    required this.onPrevious,
  });

  final String propertyId;
  final NestBox box;

  /// "3 of 12".
  final String position;

  /// The round's date, and its entry; null while it isn't saved.
  final DateTime date;
  final String? entryId;

  /// The property's checks.
  final List<BoxCheck> checks;
  final PropertySpeciesList species;

  /// What the round found in it, as the card opens; null for not checked.
  final BoxFinding? opened;

  /// Whether no box is left after this one.
  final bool isLast;

  /// Saves what was found, given what the card opened with.
  final Future<void> Function(BoxFinding now, BoxFinding? opened) onSave;

  /// The next box, or the end.
  final VoidCallback onNext;

  /// The box before; null for the first.
  final VoidCallback? onPrevious;

  @override
  State<BoxCard> createState() => _BoxCardState();
}

class _BoxCardState extends State<BoxCard> with SheetAsking<BoxCard> {
  final _formKey = GlobalKey<FormState>();

  /// What the card opened with (D41): only what differs from it is written.
  late final BoxFinding? _opened = widget.opened;
  late String? _status = _opened?.status;

  /// The species highlighted; null for "Not sure", and before anyone chose
  /// ([_speciesChosen]).
  String? _speciesKey;
  var _speciesChosen = false;
  late List<String> _actions = _opened?.actions ?? const [];
  late final _adults = _number(_opened?.adults);
  late final _eggs = _number(_opened?.eggs);
  late final _young = _number(_opened?.young);
  late final _notes = TextEditingController(text: _opened?.notes ?? '');

  /// The species offered, as the card opened: they don't move under a
  /// finger.
  late final List<String> _offered;

  late final _session = FormSession(
    inputs: () => [
      _status,
      _speciesChosen,
      _speciesKey,
      _adults,
      _eggs,
      _young,
      _actions,
      _notes,
    ],
  );

  static TextEditingController _number(int? value) =>
      TextEditingController(text: value == null ? '' : '$value');

  @override
  void initState() {
    super.initState();
    final opened = _opened;
    _offered = speciesChips(
      widget.box,
      widget.checks,
      date: widget.date,
      species: widget.species,
      exceptEntryId: widget.entryId,
    );
    if (opened != null && !opened.isEmpty) {
      _speciesKey = opened.speciesKey;
      _speciesChosen = true;
      return;
    }
    // The last check's species is highlighted, never a number.
    final proposed = proposedSpecies(
      widget.box.id,
      widget.checks,
      date: widget.date,
      exceptEntryId: widget.entryId,
    );
    if (proposed != null && widget.species.info(proposed).known) {
      _speciesKey = proposed;
      _speciesChosen = true;
    }
  }

  @override
  void dispose() {
    _session.dispose();
    for (final controller in [_adults, _eggs, _young, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // What is shown, and what it says

  bool get _isEmpty => _status == BoxStatuses.empty;

  /// What the card opened with, while its status is the same: a value it
  /// doesn't show for that status then stays as stored.
  BoxFinding? get _asOpened => _status == _opened?.status ? _opened : null;

  /// Adults for a roost, eggs and young for a nest; a number that was
  /// stored all the same (another phone's) shows too.
  bool get _showsAdults =>
      !_isEmpty && (_status == BoxStatuses.roost || _asOpened?.adults != null);
  bool get _showsEggs =>
      !_isEmpty && (_status != BoxStatuses.roost || _asOpened?.eggs != null);
  bool get _showsYoung =>
      !_isEmpty && (_status != BoxStatuses.roost || _asOpened?.young != null);

  /// What the card says now. A number left blank wasn't counted.
  BoxFinding _finding(String status) {
    final notes = _notes.text.trim();
    int? number(bool shown, TextEditingController typed, int? stored) =>
        shown ? readWholeNumber(typed.text) : stored;
    return BoxFinding(
      status: status,
      speciesKey: _isEmpty ? _asOpened?.speciesKey : _speciesKey,
      adults: number(_showsAdults, _adults, _asOpened?.adults),
      eggs: number(_showsEggs, _eggs, _asOpened?.eggs),
      young: number(_showsYoung, _young, _asOpened?.young),
      actions: _actions,
      notes: notes.isEmpty ? null : notes,
    );
  }

  // -------------------------------------------------------------------------
  // What the buttons do

  Future<void> _save() => _session.save<void>(
    check: () => validateAndReveal(_formKey.currentState!),
    // A box opened and left as it was has nothing to write.
    write: () => _opened != null && !_session.isChanged
        ? Future.value()
        : widget.onSave(_finding(_status!), _opened),
    refused: BoxCheckTexts.saveFailed,
    done: (_) => _session.leaveAfterFrame(() => widget.onNext()),
  );

  /// Leaves the box without saving it, asking first when it was changed.
  void _leave(VoidCallback go) => unawaited(_session.back(() async => go()));

  Future<void> _otherSpecies() async {
    final asked = ask();
    final picked = await SpeciesPicker.open(
      context,
      propertyId: widget.propertyId,
      boxSpeciesFirst: true,
    );
    if (!asked.still || picked == null) return;
    _choose(picked.key);
  }

  void _choose(String? speciesKey) => setState(() {
    _speciesKey = speciesKey;
    _speciesChosen = true;
  });

  // -------------------------------------------------------------------------
  // The card

  @override
  Widget build(BuildContext context) => DiscardGuard(
    session: _session,
    child: ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final canSave = _session.canSave;
        return Scaffold(
          appBar: AppBar(
            leading: GoRouter.of(context).canPop()
                ? null
                : BackButton(
                    onPressed: () => _leave(() => context.go(AppRoutes.home)),
                  ),
            title: const Text(nestBoxCheckLabel),
          ),
          body: AbsorbPointer(
            absorbing: !canSave,
            child: Form(key: _formKey, child: _fields(context)),
          ),
          bottomNavigationBar: BottomActionBar(
            // A new round's first box waits for where the phone is.
            label: widget.entryId == null && _session.phase == FormPhase.writing
                ? findingPositionLabel
                : widget.isLast
                ? BoxCheckTexts.saveAndFinish
                : BoxCheckTexts.saveAndNext,
            buttonKey: const ValueKey('box-save'),
            onPressed: canSave ? _save : null,
            secondary: TextButton(
              key: const ValueKey('box-skip'),
              style: TextButton.styleFrom(
                minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
              ),
              onPressed: canSave ? () => _leave(widget.onNext) : null,
              child: const Text(BoxCheckTexts.skip),
            ),
          ),
        );
      },
    ),
  );

  Widget _fields(BuildContext context) {
    final theme = Theme.of(context);
    final species = widget.species;
    final advice = boxFindingAdvice(
      _finding(_status ?? BoxStatuses.nest),
      species,
    );
    final twice = sameBoxSameDateAdvice(
      box: widget.box,
      date: widget.date,
      entryId: widget.entryId,
      checks: widget.checks,
    );
    // Not a ListView: it drops a field scrolled far out of view, and Save
    // would not check it (D17-1, D17-2).
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.screenEdge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._heading(theme),
          if (twice != null) _advice(twice),
          const SizedBox(height: AppSpace.l),
          _StatusField(
            status: _status,
            stored: _opened?.status,
            onChanged: (status) => setState(() => _status = status),
          ),
          if (!_isEmpty) ..._occupant(theme),
          for (final a in advice)
            if (a != removedNestAdvice) _advice(a),
          for (final (shown, label, number, error) in [
            (_showsAdults, BoxCheckTexts.adults, _adults, boxAdultsError),
            (_showsEggs, BoxCheckTexts.eggs, _eggs, boxEggsOrYoungError),
            (_showsYoung, BoxCheckTexts.young, _young, boxEggsOrYoungError),
          ])
            if (shown)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.l),
                child: NumberStepper(
                  key: ValueKey('box-number-$label'),
                  label: label,
                  controller: number,
                  error: error,
                ),
              ),
          const SizedBox(height: AppSpace.xl),
          _Heading(BoxCheckTexts.doneHere),
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.xs,
            children: [
              for (final action in {...BoxActions.all, ...?_opened?.actions})
                _BoxChip(
                  key: ValueKey('box-action-$action'),
                  label: boxActionLabel(action),
                  selected: _actions.contains(action),
                  many: true,
                  onSelected: (done) => setState(
                    () => _actions = withAction(_actions, action, done: done),
                  ),
                ),
            ],
          ),
          if (advice.contains(removedNestAdvice)) _advice(removedNestAdvice),
          const SizedBox(height: AppSpace.xl),
          TextFormField(
            key: const ValueKey('box-note'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _notes,
            decoration: const InputDecoration(
              labelText: BoxCheckTexts.note,
              border: OutlineInputBorder(),
              errorMaxLines: 3,
            ),
            textCapitalization: TextCapitalization.sentences,
            minLines: 1,
            maxLines: 4,
            validator: (text) => boxNotesError(text ?? ''),
          ),
        ],
      ),
    );
  }

  /// Which box it is, what it is for, and its last check.
  List<Widget> _heading(ThemeData theme) {
    final last = lastBoxCheck(
      widget.box.id,
      widget.checks,
      date: widget.date,
      exceptEntryId: widget.entryId,
    );
    return [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              widget.position,
              key: const ValueKey('box-position'),
              style: theme.labelText,
            ),
          ),
          if (widget.onPrevious case final previous?)
            TextButton.icon(
              key: const ValueKey('box-previous'),
              style: TextButton.styleFrom(
                minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
              ),
              onPressed: () => _leave(previous),
              icon: const Icon(Icons.chevron_left),
              label: const Text(BoxCheckTexts.previousBox),
            ),
        ],
      ),
      Semantics(
        header: true,
        child: Text(
          widget.box.name,
          key: const ValueKey('box-name'),
          style: theme.screenTitleText,
        ),
      ),
      if (widget.box.targetKey case final key?)
        Text(
          boxForLine(widget.species.info(key).name),
          key: const ValueKey('box-for'),
          style: theme.secondaryText,
        ),
      if (last != null)
        Text(
          boxLastCheckLine(last, widget.species, date: widget.date),
          key: const ValueKey('box-last-check'),
          style: theme.secondaryText,
        ),
    ];
  }

  /// "Whose?", and what they are to the box.
  List<Widget> _occupant(ThemeData theme) {
    final species = widget.species;
    final chosen = _speciesKey;
    final said = boxOccupantText(
      boxOccupant(chosen, targetKey: widget.box.targetKey, species: species),
      hasTarget: widget.box.targetKey != null,
    );
    return [
      const SizedBox(height: AppSpace.xl),
      _Heading(BoxCheckTexts.whose),
      Wrap(
        spacing: AppSpace.s,
        runSpacing: AppSpace.xs,
        children: [
          for (final key in {..._offered, ?chosen})
            _BoxChip(
              key: ValueKey('box-species-$key'),
              label: species.info(key).name,
              selected: key == chosen,
              onSelected: (_) => _choose(key),
            ),
          _BoxChip(
            key: const ValueKey('box-species-not-sure'),
            label: speciesNotSureLabel,
            selected: _speciesChosen && chosen == null,
            onSelected: (_) => _choose(null),
          ),
          _BoxChip(
            key: const ValueKey('box-species-other'),
            label: BoxCheckTexts.otherSpecies,
            selected: false,
            onSelected: (_) => unawaited(_otherSpecies()),
          ),
        ],
      ),
      if (said != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.xs),
          child: Text(
            said,
            key: const ValueKey('box-occupant'),
            style: theme.secondaryText,
          ),
        ),
    ];
  }

  static Widget _advice(Advice advice) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s),
    child: AdviceView(advice),
  );
}

/// A question of the card.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.xs),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).sectionText),
    ),
  );
}

/// "What's in it?": the only answer a box needs. A [stored] status this
/// build doesn't know is offered too (D16).
class _StatusField extends StatelessWidget {
  const _StatusField({
    required this.status,
    required this.stored,
    required this.onChanged,
  });

  final String? status;
  final String? stored;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: status,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (status) => status == null ? BoxCheckTexts.chooseStatus : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(BoxCheckTexts.whatsInIt),
        Wrap(
          spacing: AppSpace.s,
          runSpacing: AppSpace.xs,
          children: [
            for (final option in {...BoxStatuses.all, ?stored})
              _BoxChip(
                key: ValueKey('box-status-$option'),
                label: boxStatusLabel(option),
                selected: option == status,
                onSelected: (_) {
                  field.didChange(option);
                  onChanged(option);
                },
              ),
          ],
        ),
        if (field.errorText case final error?)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              key: const ValueKey('box-status-error'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
  );
}

/// A chip to tap with a glove on: at least 48 dp, its check in the label, so
/// a long one wraps in large text.
class _BoxChip extends StatelessWidget {
  const _BoxChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.many = false,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  /// Whether several of its row may be chosen.
  final bool many;

  static const _padding = EdgeInsets.symmetric(horizontal: 4, vertical: 12);

  @override
  Widget build(BuildContext context) {
    final text = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selected) ...[
          const Icon(Icons.check, size: 18),
          const SizedBox(width: AppSpace.s),
        ],
        Flexible(child: Text(label, softWrap: true, maxLines: 4)),
      ],
    );
    return many
        ? FilterChip(
            label: text,
            padding: _padding,
            selected: selected,
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: onSelected,
          )
        : ChoiceChip(
            label: text,
            padding: _padding,
            selected: selected,
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: onSelected,
          );
  }
}

/// A number to type or to step, blank until someone counts: "+" on a blank
/// one is 1, and "-" on 0 is blank again.
class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.label,
    required this.controller,
    required this.error,
  });

  final String label;
  final TextEditingController controller;

  /// The error for a text, or null.
  final String? Function(String text) error;

  void _set(int? value) {
    final text = value == null || value < 0 ? '' : '$value';
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final text = controller.text.trim();
      final value = readWholeNumber(text);
      final more = text.isEmpty ? 1 : (value == null ? null : value + 1);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _button(
            key: ValueKey('box-fewer-$label'),
            icon: Icons.remove,
            tooltip: BoxCheckTexts.oneFewer(label),
            onPressed: value == null ? null : () => _set(value - 1),
          ),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: TextFormField(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              controller: controller,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                labelText: label,
                hintText: BoxCheckTexts.notCounted,
                hintMaxLines: 2,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                border: const OutlineInputBorder(),
                errorMaxLines: 4,
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9,.\-]')),
              ],
              validator: (text) => error(text ?? ''),
            ),
          ),
          const SizedBox(width: AppSpace.s),
          _button(
            key: ValueKey('box-more-$label'),
            icon: Icons.add,
            tooltip: BoxCheckTexts.oneMore(label),
            onPressed: more == null || error('$more') != null
                ? null
                : () => _set(more),
          ),
        ],
      );
    },
  );

  /// A button that reads the number out with its name, so each tap is heard.
  Widget _button({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) => MergeSemantics(
    child: Semantics(
      value: controller.text.isEmpty
          ? BoxCheckTexts.notCounted
          : controller.text,
      child: IconButton.filledTonal(
        key: key,
        constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    ),
  );
}
