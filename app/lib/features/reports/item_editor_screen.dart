import 'package:flutter/services.dart' show MaxLengthEnforcement;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/report_providers.dart';
import '../../core/catalog/form_file_provider.dart';
import '../../core/catalog/work_details_provider.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/report_answer_repository.dart';
import '../../core/domain/about_texts.dart' show annualReportFormFailedMessage;
import '../../core/domain/report/answer_rules.dart';
import '../../core/domain/report/form_definition.dart';
import '../../core/domain/report/form_values.dart';
import '../../core/domain/report/report_review.dart';
import '../../core/domain/report/setup_lines.dart';
import '../../core/domain/text_input.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/system_bar.dart';
import 'report_screen.dart' show reportLoadFailedMessage;

/// An item's editor (S06-9 AC1 to AC3, AC5, AC8, AC9; design 6.1; D31,
/// D41, D42, D45): the fields of item [itemKey] of property [propertyId]'s
/// form for [year], by kind, each showing the year's answer or else the
/// app's value. Save writes only the fields that changed, each as its own
/// answer (S06-4 AC3), and closes; leaving with changes asks first.
///
/// An item with lines about the year's setup (S11-1; log details design
/// 6.7) shows them first, in the questions file's order and words, and the
/// rest under "All of TPWD's lines", wherever it was opened from. While
/// the year has no answer for the item, an earlier year's are offered:
/// "Use 2025's answers" fills them in, unsaved.
///
/// The certification's item is never offered (design 7: the date is left
/// for ink), nor an item the form doesn't have: [notFound] shows instead.
class ReportItemEditorScreen extends ConsumerWidget {
  const ReportItemEditorScreen({
    super.key,
    required this.propertyId,
    required this.year,
    required this.itemKey,
    required this.notFound,
  });

  final String propertyId;
  final int year;
  final String itemKey;

  /// What shows for an item the editor doesn't offer.
  final Widget notFound;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(
      yearReportProvider((propertyId: propertyId, year: year)),
    );
    final loaded = report.value;
    if (loaded == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: report.hasError
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    ref.watch(formDefinitionProvider).hasError
                        ? annualReportFormFailedMessage
                        : reportLoadFailedMessage,
                    textAlign: TextAlign.center,
                  ),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final filled = loaded.filledForm;
    final item = filled.items
        .where((item) => item.item.key == itemKey && isReviewed(item.item))
        .firstOrNull;
    if (item == null) return notFound;
    return _ItemForm(
      key: ValueKey('item-editor-$itemKey'),
      propertyId: propertyId,
      year: year,
      form: filled.form,
      item: item,
      filled: filled,
    );
  }
}

/// One field the editor edits: its definition, where it sits, and what it
/// opened with.
final class _Edited {
  _Edited(this.def, this.depth, this.label, this.opened);

  final FormFieldDef def;
  final int depth;
  final String label;

  /// The field as worked out when the editor opened.
  final FilledField opened;
}

class _ItemForm extends ConsumerStatefulWidget {
  const _ItemForm({
    super.key,
    required this.propertyId,
    required this.year,
    required this.form,
    required this.item,
    required this.filled,
  });

  final String propertyId;
  final int year;
  final FormDefinition form;

  /// The item as worked out now: its app values follow the year's rows.
  final FilledItem item;
  final FilledForm filled;

  @override
  ConsumerState<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends ConsumerState<_ItemForm> {
  final _formKey = GlobalKey<FormState>();

  /// The item's fields in the form's order, details after the field they
  /// belong to; fields of a kind this build doesn't know are labels only
  /// and take no answer.
  late final List<_Edited> _fields = () {
    final fields = <_Edited>[];
    void walk(List<FormFieldDef> defs, int depth, String? parentLabel) {
      for (final def in defs) {
        final filled = widget.filled[def.fullKey];
        if (filled != null) {
          fields.add(
            _Edited(
              def,
              depth,
              fieldLabel(def, widget.item.item, parentLabel: parentLabel),
              filled,
            ),
          );
        }
        walk(def.fields, depth + 1, def.label ?? parentLabel);
      }
    }

    walk(widget.item.item.fields, 0, null);
    return fields;
  }();

  /// What each field opened with, by key: its answer, or null for none
  /// (D41: Save passes it beside what the editor has now).
  late final Map<String, String?> _opened = {
    for (final field in _fields)
      if (_takesAnswer(field.def))
        field.def.fullKey: field.opened.isAnswered ? field.opened.value : null,
  };

  /// Each field's answer now; null is "Use the app's value".
  late final Map<String, String?> _answers = {..._opened};

  /// The blanks' texts, by key.
  late final Map<String, TextEditingController> _texts = {
    for (final field in _fields)
      if (_isText(field.def))
        field.def.fullKey: TextEditingController(text: field.opened.value),
  };

  /// The earlier year's answers "Use 2025's answers" filled in (S11-1);
  /// null while it wasn't tapped. Save marks those still as copied.
  EarlierAnswers? _copied;

  late final _session = FormSession(inputs: _inputs);

  static bool _isText(FormFieldDef def) =>
      def.kind == FormFieldKind.text || def.kind == FormFieldKind.longText;

  static bool _takesAnswer(FormFieldDef def) =>
      def.kind != FormFieldKind.unknown;

  @override
  void dispose() {
    _session.dispose();
    for (final controller in _texts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// The editor's raw inputs for "Discard changes?" (D31, D42): each
  /// field's answer as Save would write it, the blanks as typed.
  Object? _inputs() => FormInput([
    for (final key in _opened.keys) _valueOf(key),
  ], listenables: _texts.values);

  /// Field [key]'s answer now: a blank's text once the user has typed in
  /// it, else what its box or choice holds; null for the app's value.
  String? _valueOf(String key) {
    final answer = _answers[key];
    if (answer == null) return null;
    return _texts[key]?.text ?? answer;
  }

  /// The app's value of field [key] now (the year's rows may have changed
  /// since the editor opened).
  String _appValue(String key) {
    final field = widget.filled[key];
    if (field == null) return '';
    return field.isAnswered ? (field.appValue ?? '') : field.value;
  }

  void _set(String key, String value) => setState(() => _answers[key] = value);

  /// "Use the app's value" (S06-9 AC3): the field shows the app's value,
  /// and Save writes null.
  void _useAppValue(String key) {
    setState(() {
      _answers[key] = null;
      _texts[key]?.text = _appValue(key);
    });
  }

  /// "Use 2025's answers" (S11-1): fills the item's fields in as if typed.
  /// Save writes them, and leaving without it drops them.
  void _useEarlier(EarlierAnswers earlier) {
    setState(() {
      _copied = earlier;
      for (final MapEntry(:key, :value) in earlier.answers.entries) {
        if (!_opened.containsKey(key)) continue;
        _answers[key] = value;
        _texts[key]?.text = value;
      }
    });
  }

  /// The offer to fill the item in from an earlier year (S11-1); null while
  /// the editor holds an answer, or there is none to use.
  Widget? _earlierOffer(BuildContext context) {
    final earlier = ref
        .watch(
          earlierItemAnswersProvider((
            propertyId: widget.propertyId,
            year: widget.year,
            itemKey: widget.item.item.key,
          )),
        )
        .value;
    if (earlier == null || _answers.values.any((answer) => answer != null)) {
      return null;
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s, bottom: AppSpace.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton(
            key: const ValueKey('item-use-earlier'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
            ),
            onPressed: () => _useEarlier(earlier),
            child: Text(useAnswersFromYearLabel(earlier.fromYear)),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(useAnswersFromYearLine, style: Theme.of(context).secondaryText),
        ],
      ),
    );
  }

  void _close() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(AppRoutes.annualReport(widget.propertyId, widget.year));
    }
  }

  /// Save (S06-9 AC2, AC5): checks the fields, then writes the changed
  /// ones (S06-4 AC3) and closes. A refused write shows its message and
  /// the editor stays with what was typed (D45).
  Future<void> _save() => _session.save(
    check: () => validateAndReveal(_formKey.currentState!),
    write: () => ref
        .read(reportAnswerRepositoryProvider)
        .saveAnswers(
          widget.form,
          propertyId: widget.propertyId,
          year: widget.year,
          opened: _opened,
          values: {for (final key in _opened.keys) key: _valueOf(key)},
          copied: _copied,
        ),
    refused: answersSaveFailedMessage,
    done: (_) {
      _session.leave();
      _close();
    },
  );

  /// The validation of field [key]'s [text] as typed (NFR-14; S06-4 AC2):
  /// "Use 200 characters or fewer". Only an answer is checked: while the
  /// field shows the app's value, which Save doesn't write, its length
  /// never blocks Save (D06-2).
  String? _textError(FormFieldDef def, String key, String? text) {
    final max = def.maxLength;
    if (max == null || text == null || _answers[key] == null) return null;
    return maxLengthError(text, max);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item.item;
    return DiscardGuard(
      session: _session,
      child: Scaffold(
        appBar: AppBar(title: Text(item.title)),
        // Save is in the bottom bar (S08-2, L1).
        bottomNavigationBar: BottomActionBar(
          buttonKey: const ValueKey('item-editor-save'),
          label: saveAnswersLabel,
          onPressed: _save,
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(item.title, style: theme.textTheme.titleMedium),
                if (item.note case final note?) ...[
                  const SizedBox(height: 4),
                  Text(note, style: theme.textTheme.bodySmall),
                ],
                ?_earlierOffer(context),
                const SizedBox(height: 8),
                ..._lines(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The item's fields: its setup lines first (S11-1), then the rest under
  /// their heading; an item with no setup line shows its fields as the form
  /// has them.
  List<Widget> _lines(BuildContext context) {
    final setup = setupLinesOf(
      widget.item.item,
      ref.watch(workDetailsProvider).value?.sets ?? const [],
    );
    if (setup.isEmpty) return _fieldWidgets(context, _fields);
    final theme = Theme.of(context);
    final byKey = {for (final field in _fields) field.def.fullKey: field};
    final first = {
      for (final line in setup)
        for (final def in line.fields) def.fullKey,
    };
    return [
      for (final line in setup) ..._setupLine(context, line, byKey),
      const Divider(height: AppSpace.xxl),
      Semantics(
        header: true,
        child: Text(
          allOfTheLinesTitle,
          key: const ValueKey('item-all-lines'),
          style: theme.sectionText,
        ),
      ),
      const SizedBox(height: AppSpace.s),
      ..._fieldWidgets(context, [
        for (final field in _fields)
          if (!first.contains(field.def.fullKey)) field,
      ]),
    ];
  }

  /// One setup line: its plain words over its fields, in place of the
  /// form's heading over them; a blank alone needs no second label. With no
  /// words, the field says it itself.
  List<Widget> _setupLine(
    BuildContext context,
    SetupLine line,
    Map<String, _Edited> byKey,
  ) {
    final fields = [for (final def in line.fields) ?byKey[def.fullKey]];
    final words = line.words;
    if (words == null) return _fieldWidgets(context, fields);
    final heading = Padding(
      padding: const EdgeInsets.only(top: AppSpace.s, bottom: AppSpace.xs),
      child: Text(words, style: Theme.of(context).labelText),
    );
    final alone = fields.length == 1 && _isText(fields.single.def);
    final widgets = _fieldWidgets(
      context,
      fields,
      showGroups: false,
      asked: alone ? heading : null,
    );
    return alone ? widgets : [heading, ...widgets];
  }

  /// [fields] in order, each under its group's heading while [showGroups].
  /// With [asked], the words over the one blank of [fields] in place of its
  /// own label.
  List<Widget> _fieldWidgets(
    BuildContext context,
    List<_Edited> fields, {
    bool showGroups = true,
    Widget? asked,
  }) {
    final theme = Theme.of(context);
    final widgets = <Widget>[];
    final groups = <String>{};
    for (final field in fields) {
      final def = field.def;
      final key = def.fullKey;
      final indent = EdgeInsets.only(left: 16.0 * field.depth);
      if (def.group case final group? when showGroups && groups.add(group)) {
        widgets.add(
          Padding(
            padding: indent.copyWith(top: 8),
            child: Text(group, style: theme.textTheme.titleSmall),
          ),
        );
      }
      widgets.add(
        Padding(
          key: ValueKey('item-field-$key'),
          padding: indent.copyWith(top: 4, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (asked == null)
                _input(context, field)
              else
                // A screen reader hears the words with the blank.
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [asked, _input(context, field, labeled: false)],
                  ),
                ),
              ..._underField(context, field),
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  /// The field's input, by kind (S06-9 AC1). A blank whose words are above
  /// it isn't [labeled].
  Widget _input(BuildContext context, _Edited field, {bool labeled = true}) {
    final def = field.def;
    final key = def.fullKey;
    final shown = _answers[key] ?? _appValue(key);
    switch (def.kind) {
      case FormFieldKind.check:
        return CheckboxListTile(
          key: ValueKey('item-check-$key'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: shown == answerYes,
          title: Text(field.label),
          onChanged: (checked) =>
              _set(key, checked == true ? answerYes : answerNo),
        );
      case FormFieldKind.choice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(field.label),
            Wrap(
              spacing: 8,
              children: [
                for (final option in def.options)
                  ChoiceChip(
                    key: ValueKey('item-choice-$key-${option.key}'),
                    label: Text(option.label),
                    selected: shown == option.key,
                    // Tapping the chosen option again chooses neither.
                    onSelected: (selected) =>
                        _set(key, selected ? option.key : choiceNeither),
                  ),
              ],
            ),
          ],
        );
      case FormFieldKind.text || FormFieldKind.longText:
        final long = def.kind == FormFieldKind.longText;
        return TextFormField(
          key: ValueKey('item-text-$key'),
          controller: _texts[key],
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            labelText: labeled ? field.label : null,
            border: const OutlineInputBorder(),
            errorMaxLines: 3,
          ),
          minLines: long ? 3 : 1,
          maxLines: long ? 10 : 3,
          // The counter of a box of several lines; never a limit while
          // typing: the error says it (NFR-14).
          maxLength: long ? def.maxLength : null,
          maxLengthEnforcement: MaxLengthEnforcement.none,
          buildCounter: _counter,
          textCapitalization: TextCapitalization.sentences,
          validator: (text) => _textError(def, key, text),
          onChanged: (text) => _set(key, text),
        );
      case FormFieldKind.unknown:
        // A kind this build doesn't know: its label only (D16).
        return Text(field.label, key: ValueKey('item-unknown-$key'));
    }
  }

  /// A box's counter, "12/2,000" (S06-9 AC1): the user-perceived
  /// characters typed, as Flutter's own counter counts them, then the
  /// limit with its comma, as "Use 2,000 characters or fewer" writes it.
  /// A screen reader hears how many are left, as with Flutter's counter.
  static Widget? _counter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) {
    if (maxLength == null) return null;
    final theme = Theme.of(context);
    final over = currentLength > maxLength;
    return Text(
      characterCounterText(currentLength, maxLength),
      style: theme.textTheme.bodySmall?.copyWith(
        color: over
            ? theme.colorScheme.error
            : theme.colorScheme.onSurfaceVariant,
      ),
      overflow: TextOverflow.ellipsis,
      semanticsLabel: MaterialLocalizations.of(context)
          .remainingTextFieldCharacterCount(
            (maxLength - currentLength).clamp(0, maxLength),
          ),
    );
  }

  /// Under a field: "Copied from 2025" while its copied answer is as
  /// opened, and "Use the app's value" while it has an answer.
  List<Widget> _underField(BuildContext context, _Edited field) {
    final key = field.def.fullKey;
    if (!_takesAnswer(field.def)) return const [];
    final theme = Theme.of(context);
    final answer = _valueOf(key);
    final copied = answer == null
        ? null
        : answer == _opened[key]
        ? field.opened.copiedFromYear
        // Filled in from an earlier year and not changed since (S11-1).
        : answer == _copied?.answers[key]
        ? _copied?.fromYear
        : null;
    return [
      if (copied != null)
        Text(
          copiedFromText(copied),
          key: ValueKey('item-copied-$key'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      if (answer != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: ValueKey('item-use-app-$key'),
            onPressed: () => _useAppValue(key),
            child: const Text(useAppValueLabel),
          ),
        ),
    ];
  }
}
