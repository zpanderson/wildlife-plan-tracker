import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/domain/report/form_definition.dart';
import '../../core/domain/report/form_values.dart';
import '../../core/domain/report/report_review.dart';
import '../../core/widgets/status_pill.dart';

/// The key of Part I's part in the form's file (design 7; permanent, D6):
/// its lines link to Property details, but the year's.
const partOneKey = 'part1';

/// What the form review asks the screen to do; the screen does the writes
/// and checks their late answers (D48).
final class FormReviewActions {
  const FormReviewActions({
    required this.openItem,
    required this.editPropertyDetails,
    required this.keep,
    required this.place,
    required this.startFrom,
  });

  /// Opens [item]'s editor (S06-9 AC1).
  final void Function(FormItem item) openItem;

  /// Opens Property details (S06-8 AC2).
  final VoidCallback editPropertyDetails;

  /// "Keep" on a copied answer (S06-9 AC4).
  final void Function(FilledField field) keep;

  /// "Put it here" ([here] true) or "Take it out" for [candidate] in
  /// [item] (S06-9 AC7).
  final void Function(FormItem item, ItemCandidate candidate, bool here) place;

  /// "Start from 2025's answers" (S06-9 AC4).
  final void Function(int year) startFrom;
}

/// "The form" (S06-8 AC2 to AC5, AC8; S06-9 AC4, AC7, AC9; design 6.1, 7):
/// the year's form by part, as the PDF will print it. Each part is a
/// closed row with its status ("4 of 9 filled", "5 activities"), opened on
/// tap (S08-11 A4). Part I's lines, an empty one marked "Missing", and one
/// "Edit in Property details" for the part (S08-11 A3); Part II's seven
/// boxes with the app's reading beside each; Part III; Part IV by activity,
/// the items with work or an answer first and open, then the practices on
/// a line of their own, then the rest under "Not done this year (n)",
/// closed; and Part V, whose certification is not offered: in its place
/// the note that the signature and date are left for ink, and the page to
/// sign once the pages are laid out. Every value shows its source. Tapping
/// an item opens its editor.
class FormReview extends StatelessWidget {
  const FormReview({
    super.key,
    required this.filled,
    required this.year,
    required this.pastYear,
    required this.signPage,
    required this.offerFromYear,
    required this.actions,
    this.openParts = const {},
    this.onPartChanged,
  });

  /// The keys of the parts open (S08-11 A4); the others are closed rows.
  /// The screen keeps them, so a part stays open when it scrolls out of
  /// view and back.
  final Set<String> openParts;

  /// Called when a part is opened or closed.
  final void Function(String partKey, bool open)? onPartChanged;

  final FilledForm filled;
  final int year;

  /// Whether the year is before today's: Part I's lines are today's.
  final bool pastYear;

  /// The page to sign (S06-8 AC8); null until the form's pages are laid
  /// out.
  final int? signPage;

  /// The year "Start from 2025's answers" offers to copy from; null when it
  /// isn't offered: a copy would fill nothing (S10-6).
  final int? offerFromYear;

  final FormReviewActions actions;

  @override
  Widget build(BuildContext context) {
    final from = offerFromYear;
    return Column(
      key: const ValueKey('form-review'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (from != null) _StartOffer(year: from, onStart: actions.startFrom),
        for (final (part, activities) in _grouped())
          activities == null
              ? _part(context, part)
              : _partFour(context, part, activities),
      ],
    );
  }

  /// The parts top to bottom, each activity's part under the heading part
  /// before it (Part IV, S08-11 round 2): (part, its activities), with
  /// null activities for a part of its own.
  List<(FilledPart, List<FilledPart>?)> _grouped() {
    final grouped = <(FilledPart, List<FilledPart>?)>[];
    for (final part in filled.parts) {
      final headed =
          part.part.activity == null &&
          part.items.isEmpty &&
          part.ownLines.isEmpty;
      if (headed) {
        grouped.add((part, <FilledPart>[]));
      } else if (part.part.activity != null &&
          grouped.isNotEmpty &&
          grouped.last.$2 != null) {
        grouped.last.$2!.add(part);
      } else {
        grouped.add((part, null));
      }
    }
    return grouped;
  }

  /// Part IV (S08-11 round 2, QA observation 6): one closed row, "3
  /// activities with work", that opens to its seven activities, each
  /// headed by its title and status.
  Widget _partFour(
    BuildContext context,
    FilledPart part,
    List<FilledPart> activities,
  ) {
    final theme = Theme.of(context);
    final status = partFourStatusText(activities);
    return _tile(
      context,
      part,
      status: status,
      children: [
        for (final activity in activities)
          Column(
            key: ValueKey('report-part-view-${activity.part.key}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  activity.part.title,
                  key: ValueKey('report-part-${activity.part.key}'),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (partStatusText(activity, filled) case final line?)
                Text(
                  line,
                  key: ValueKey('report-part-status-${activity.part.key}'),
                  style: theme.secondaryText,
                ),
              ..._partChildren(context, activity),
            ],
          ),
      ],
    );
  }

  /// [part] as a closed row with [status] under its title, opening to
  /// [children] (S08-11 A4).
  Widget _tile(
    BuildContext context,
    FilledPart part, {
    required String? status,
    required List<Widget> children,
  }) => ExpansionTile(
    key: ValueKey('report-part-tile-${part.part.key}'),
    initiallyExpanded: openParts.contains(part.part.key),
    onExpansionChanged: (open) => onPartChanged?.call(part.part.key, open),
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: 8),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    title: Text(
      part.part.title,
      key: ValueKey('report-part-${part.part.key}'),
      style: Theme.of(context).textTheme.titleMedium,
    ),
    subtitle: status == null
        ? null
        : Text(status, key: ValueKey('report-part-status-${part.part.key}')),
    children: [
      Column(
        key: ValueKey('report-part-view-${part.part.key}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ],
  );

  Widget _part(BuildContext context, FilledPart part) {
    final theme = Theme.of(context);
    final hasCertification = part.items.any((item) => !isReviewed(item.item));
    final status = partStatusText(part, filled);
    // A part with nothing to review (Part IV's own heading) is a heading.
    if (status == null && !hasCertification) {
      return Padding(
        key: ValueKey('report-part-view-${part.part.key}'),
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(
          part.part.title,
          key: ValueKey('report-part-${part.part.key}'),
          style: theme.textTheme.titleMedium,
        ),
      );
    }
    return _tile(
      context,
      part,
      status: status,
      children: _partChildren(context, part),
    );
  }

  /// What [part] shows when open.
  List<Widget> _partChildren(BuildContext context, FilledPart part) {
    final theme = Theme.of(context);
    final items = [
      for (final item in part.items)
        if (isReviewed(item.item)) item,
    ];
    final hasCertification = part.items.any((item) => !isReviewed(item.item));
    final children = <Widget>[];
    if (part.part.activity == null) {
      for (final item in items) {
        children.add(_item(context, item, all: true, partKey: part.part.key));
      }
      // One "Edit in Property details" for Part I (S08-11 A3).
      if (part.part.key == partOneKey) {
        children.add(
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              key: const ValueKey('report-edit-details'),
              onPressed: actions.editPropertyDetails,
              child: const Text(editInPropertyDetailsLabel),
            ),
          ),
        );
      }
      if (part.part.key == partOneKey && pastYear) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              pastYearLineText(year),
              key: const ValueKey('report-past-year'),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        );
      }
    } else {
      final open = items.where(showsOpen).toList();
      final closed = items.where((item) => !showsOpen(item)).toList();
      for (final item in open) {
        children.add(_item(context, item, all: false, partKey: part.part.key));
      }
      for (final line in part.ownLines) {
        children.add(_OwnLine(line));
      }
      if (closed.isNotEmpty) {
        children.add(
          ExpansionTile(
            key: ValueKey('report-not-done-${part.part.key}'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            title: Text(notDoneThisYearLabel(closed.length)),
            children: [
              for (final item in closed)
                _ItemTile(item.item, onTap: () => actions.openItem(item.item)),
            ],
          ),
        );
      }
    }
    if (hasCertification) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            signInInkText,
            key: const ValueKey('report-sign-in-ink'),
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
      if (signPage case final page?) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              signPageText(page),
              key: const ValueKey('report-sign-page'),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      }
    }
    return children;
  }

  /// [item]'s tile and its fields: every field when [all] (Parts I to III
  /// and V), else those that print something, are answered or are missing
  /// (Part IV, S10-6).
  Widget _item(
    BuildContext context,
    FilledItem item, {
    required bool all,
    required String partKey,
  }) {
    final rows = <Widget>[];
    final missing = {for (final line in item.missing) line.first.fullKey: line};
    void walk(List<FormFieldDef> fields, int depth, String? parentLabel) {
      for (final def in fields) {
        final field = filled[def.fullKey];
        final line = missing[def.fullKey];
        // Several boxes left blank are one line (S10-6).
        if (line != null && line.root == null) {
          rows.add(
            _MissingRow(
              key: ValueKey('report-missing-line-${def.fullKey}'),
              label: missingLineLabel(line, item.item),
              fieldKey: def.fullKey,
              depth: depth,
            ),
          );
        }
        if (field != null &&
            (all
                ? def.kind != FormFieldKind.unknown
                : showsField(field) || line?.root != null)) {
          rows.add(
            _FieldRow(
              field: field,
              label: fieldLabel(def, item.item, parentLabel: parentLabel),
              depth: depth,
              box: _partTwoBox(def.fullKey),
              onKeep: field.copiedFromYear == null
                  ? null
                  : () => actions.keep(field),
              // An empty line of Part I says "Missing" (S08-11 A3), and one
              // that logged work leaves blank (S10-6).
              missing:
                  line?.root != null ||
                  (partKey == partOneKey && !isFilledIn(field)),
            ),
          );
        }
        walk(def.fields, depth + 1, def.label ?? parentLabel);
      }
    }

    walk(item.item.fields, 0, null);
    return Column(
      key: ValueKey('report-item-view-${item.item.key}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ItemTile(item.item, onTap: () => actions.openItem(item.item)),
        ...rows,
        for (final candidate in item.candidates)
          _Candidate(
            candidate,
            onPlace: (here) => actions.place(item.item, candidate, here),
          ),
      ],
    );
  }

  PartTwoBox? _partTwoBox(String key) {
    for (final box in filled.partTwo) {
      if (box.field.key == key) return box;
    }
    return null;
  }
}

/// "Start from 2025's answers", with its line (S06-9 AC4).
class _StartOffer extends StatelessWidget {
  const _StartOffer({required this.year, required this.onStart});

  final int year;
  final void Function(int year) onStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        key: const ValueKey('report-start-offer'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            startFromYearLine,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          FilledButton.tonal(
            key: const ValueKey('report-start-from'),
            onPressed: () => onStart(year),
            child: Text(startFromYearLabel(year)),
          ),
        ],
      ),
    );
  }
}

/// An item's tile: its title from the form's file; tapping it opens the
/// item's editor (S06-9 AC1).
class _ItemTile extends StatelessWidget {
  const _ItemTile(this.item, {required this.onTap});

  final FormItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey('report-item-${item.key}'),
      contentPadding: EdgeInsets.zero,
      title: Text(item.title, style: Theme.of(context).textTheme.titleSmall),
      trailing: const Icon(Icons.edit_outlined),
      onTap: onTap,
    );
  }
}

/// One field's value as the PDF will print it, with its source (S06-8
/// AC3): a box checked or not, a choice's option, a blank's text. Part
/// II's boxes carry the app's reading and the unplanned work hint (S06-6
/// AC4); a copied answer "Keep" (S06-9 AC4); an empty line of Part I
/// "Missing" (S08-11 A3).
class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.field,
    required this.label,
    required this.depth,
    this.box,
    this.onKeep,
    this.missing = false,
  });

  final FilledField field;
  final String label;
  final int depth;
  final PartTwoBox? box;
  final VoidCallback? onKeep;

  /// Whether the line is empty and should be filled (S08-11 A3, S10-6).
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final def = field.field;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final value = switch (def.kind) {
      FormFieldKind.text || FormFieldKind.longText => field.value,
      FormFieldKind.choice => choiceText(def, field.value) ?? '',
      FormFieldKind.check || FormFieldKind.unknown => '',
    };
    final source = valueSourceText(field);
    final reading = box;
    return Padding(
      key: ValueKey('report-field-${field.key}'),
      padding: EdgeInsets.only(left: 16.0 * depth, top: 4, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (def.kind == FormFieldKind.check)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    checked: field.isChecked,
                    child: Icon(
                      field.isChecked
                          ? Icons.check_box_outlined
                          : Icons.check_box_outline_blank,
                      key: ValueKey(
                        'report-box-${field.key}-'
                        '${field.isChecked ? 'checked' : 'unchecked'}',
                      ),
                      size: 20,
                    ),
                  ),
                ),
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
              if (missing) _MissingMark(field.key),
            ],
          ),
          if (reading != null)
            Text(
              reading.reading,
              key: ValueKey('report-reading-${reading.activity.name}'),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          if (reading != null && reading.unplannedOnly)
            Text(unplannedWorkHint, style: theme.textTheme.bodyMedium),
          if (value.isNotEmpty)
            Text(
              value,
              key: ValueKey('report-value-${field.key}'),
              style: theme.textTheme.bodyLarge,
            ),
          if (source != null)
            Text(
              source,
              key: ValueKey('report-source-${field.key}'),
              style: muted,
            ),
          if (onKeep case final keep?)
            TextButton(
              key: ValueKey('report-keep-${field.key}'),
              onPressed: keep,
              child: const Text(keepLabel),
            ),
        ],
      ),
    );
  }
}

/// "Missing" on the line that starts at field [fieldKey].
class _MissingMark extends StatelessWidget {
  const _MissingMark(this.fieldKey);

  final String fieldKey;

  @override
  Widget build(BuildContext context) => StatusPill(
    key: ValueKey('report-missing-$fieldKey'),
    label: missingLabel,
    tone: PillTone.caution,
  );
}

/// Several fields that logged work leaves blank, as one line (S10-6): the
/// form's heading over them, or what is asked, and "Missing".
class _MissingRow extends StatelessWidget {
  const _MissingRow({
    super.key,
    required this.label,
    required this.fieldKey,
    required this.depth,
  });

  final String label;

  /// The first field's full key.
  final String fieldKey;
  final int depth;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: 16.0 * depth, top: 4, bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        _MissingMark(fieldKey),
      ],
    ),
  );
}

/// A practice that may belong in an item (S06-8 AC4, S06-9 AC7): "Your
/// plan's "…" may belong here." with "Put it here"; once it was put here,
/// its name with "Take it out".
class _Candidate extends StatelessWidget {
  const _Candidate(this.candidate, {required this.onPlace});

  final ItemCandidate candidate;
  final void Function(bool here) onPlace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final practice = candidate.practice;
    return Padding(
      key: ValueKey('report-candidate-${practice.practiceKey}'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            candidate.placed
                ? practice.description
                : mayBelongHereText(practice.description),
            style: theme.textTheme.bodyMedium,
          ),
          OutlinedButton(
            onPressed: () => onPlace(!candidate.placed),
            child: Text(candidate.placed ? takeItOutLabel : putItHereLabel),
          ),
        ],
      ),
    );
  }
}

/// A plan practice on a line of its own under its activity (S06-6 AC5,
/// S06-8 AC4): its box, its description as the plan has it, its amount and
/// dates, and "Not on TPWD's list for this activity" unless it is a
/// practice that may belong in several items, not yet put in one.
class _OwnLine extends StatelessWidget {
  const _OwnLine(this.line);

  final OwnLinePractice line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final practice = line.practice;
    return Padding(
      key: ValueKey('report-own-line-${practice.practiceKey}'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Semantics(
                  checked: line.checked,
                  child: Icon(
                    line.checked
                        ? Icons.check_box_outlined
                        : Icons.check_box_outline_blank,
                    size: 20,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  practice.description,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (line.amount.isNotEmpty)
            Text(line.amount, style: theme.textTheme.bodyLarge),
          if (line.dates.isNotEmpty)
            Text(line.dates, style: theme.textTheme.bodyLarge),
          if (line.checked || line.amount.isNotEmpty || line.dates.isNotEmpty)
            Text(fromYourLogText, style: muted),
          if (line.reason != OwnLineReason.severalCandidates)
            Text(notOnTpwdListLabel, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
