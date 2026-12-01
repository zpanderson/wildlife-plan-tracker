import 'package:material_ui/material_ui.dart';

import '../../core/domain/advice.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/plan_edit_rules.dart';
import '../../core/domain/plan_labels.dart';
import '../../core/widgets/advice_view.dart';

/// What the "Save as version `n`" dialog gives: the new version's first
/// day (a date-only UTC value) and the note on what changed.
typedef NewVersionValues = ({DateTime effectiveFrom, String changeNote});

/// Shows "Save as version [versionNumber]" (S02-13 AC8, AC9) for an edit of
/// version [baseVersionNumber], which took effect on
/// [previousEffectiveFrom]. [startYear] is the draft's first plan year,
/// for S03-30's advice. [today] is the local date. Returns the values once
/// both are valid, or null when cancelled.
Future<NewVersionValues?> showNewVersionDialog(
  BuildContext context, {
  required int versionNumber,
  required int baseVersionNumber,
  required DateTime previousEffectiveFrom,
  required int? startYear,
  required DateTime today,
}) => showDialog<NewVersionValues>(
  context: context,
  // A tap outside doesn't lose a typed note; "Cancel" and Back close it
  // (S02-23 AC5, observation 87).
  barrierDismissible: false,
  builder: (_) => NewVersionDialog(
    versionNumber: versionNumber,
    baseVersionNumber: baseVersionNumber,
    previousEffectiveFrom: previousEffectiveFrom,
    startYear: startYear,
    today: today,
  ),
);

/// The dialog that asks when a new version takes effect and what changed
/// (S02-13 AC8). Each field shows its S02-12 AC9 message under it, checked
/// by `validateNewVersion` as the user picks and types; "Save version"
/// gives nothing while any message shows (a data validation, NFR-15).
///
/// While "Takes effect" is valid but in a year before the plan years start,
/// `effectiveDateAdvice` shows under it with a button that picks Jan 1 of
/// the start year (S03-30 AC6, AC7). It is advice: it never stops a save.
class NewVersionDialog extends StatefulWidget {
  const NewVersionDialog({
    super.key,
    required this.versionNumber,
    required this.baseVersionNumber,
    required this.previousEffectiveFrom,
    this.startYear,
    required this.today,
  });

  final int versionNumber;
  final int baseVersionNumber;
  final DateTime previousEffectiveFrom;

  /// The new version's first plan year; null shows no advice.
  final int? startYear;
  final DateTime today;

  @override
  State<NewVersionDialog> createState() => _NewVersionDialogState();
}

class _NewVersionDialogState extends State<NewVersionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _dateKey = GlobalKey<FormFieldState<String>>();

  /// Defaults per S02-12: today, or the day after the previous version
  /// began when today isn't after it.
  late DateTime? _effectiveFrom = defaultEffectiveDate(
    widget.today,
    widget.previousEffectiveFrom,
  );
  late final _date = TextEditingController(text: _dateText);
  final _note = TextEditingController();

  String get _dateText {
    final date = _effectiveFrom;
    return date == null ? '' : formatDate(date);
  }

  NewVersionErrors get _errors => validateNewVersion(
    effectiveFrom: _effectiveFrom,
    previousEffectiveFrom: widget.previousEffectiveFrom,
    changeNote: _note.text,
    today: widget.today,
  );

  @override
  void dispose() {
    _date.dispose();
    _note.dispose();
    super.dispose();
  }

  /// The date picker offers the previous version's first day through Dec
  /// 31 of the year after the latest allowed date, so a date the rules
  /// refuse can be picked and its message shows under the field.
  Future<void> _pickDate() async {
    final previous = widget.previousEffectiveFrom;
    final first = DateTime(previous.year, previous.month, previous.day);
    final last = DateTime(latestEffectiveDate(widget.today).year + 1, 12, 31);
    final current = _effectiveFrom ?? widget.today;
    var initial = DateTime(current.year, current.month, current.day);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    _setDate(DateTime.utc(picked.year, picked.month, picked.day));
  }

  /// Sets "Takes effect" to [date] and checks it at once (S02-7 AC6).
  void _setDate(DateTime date) {
    setState(() {
      _effectiveFrom = date;
      _date.text = _dateText;
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _dateKey.currentState?.validate(),
    );
  }

  /// S03-30's advice for the date, or null. None shows while the field has
  /// an error.
  Advice? get _advice => _errors.effectiveFrom != null
      ? null
      : effectiveDateAdvice(
          effectiveFrom: _effectiveFrom,
          startYear: widget.startYear,
          newVersionNumber: widget.versionNumber,
          previousVersionNumber: widget.versionNumber - 1,
        );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context)
        .pop((effectiveFrom: _effectiveFrom!, changeNote: _note.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(saveAsVersionTitle(widget.versionNumber)),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(newVersionExplanation(widget.baseVersionNumber)),
            const SizedBox(height: 24),
            TextFormField(
              key: _dateKey,
              controller: _date,
              readOnly: true,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: const InputDecoration(
                labelText: takesEffectLabel,
                border: OutlineInputBorder(),
                errorMaxLines: 3,
                suffixIcon: Icon(Icons.calendar_today_outlined),
              ),
              validator: (_) => _errors.effectiveFrom,
              onTap: _pickDate,
            ),
            if ((_advice, widget.startYear) case (
              final advice?,
              final startYear?,
            )) ...[
              AdviceView(advice, key: const ValueKey('effective-date-advice')),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () =>
                      _setDate(suggestedEffectiveDate(startYear)),
                  child: Text(
                    useSuggestedDateLabel(suggestedEffectiveDate(startYear)),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: const InputDecoration(
                labelText: whatChangedLabel,
                border: OutlineInputBorder(),
                errorMaxLines: 3,
                alignLabelWithHint: true,
              ),
              validator: (_) => _errors.changeNote,
              minLines: 3,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(cancelLabel),
        ),
        TextButton(onPressed: _save, child: const Text(saveVersionLabel)),
      ],
    );
  }
}
