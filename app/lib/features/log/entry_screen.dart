import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/log_entry_repository.dart';
import '../../core/domain/entry_detail.dart';
import '../../core/domain/retired_practices.dart';
import '../plan/status_pill.dart';
import 'entry_providers.dart';
import 'entry_texts.dart';

/// Opens the Entry screen of [entryId] (S02-14 AC1) from Entries, or from
/// Home's "Recent entries" (S02-18). When the entry is deleted there, it
/// shows "Entry deleted" with "Undo" in this screen's [ScaffoldMessenger]
/// (AC10).
Future<void> openEntry(
  BuildContext context,
  WidgetRef ref,
  String entryId,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final entries = ref.read(logEntryRepositoryProvider);
  final result = await context.push<Object?>(AppRoutes.entry(entryId));
  if (result is! EntryDeletion) return;
  messenger.showSnackBar(
    SnackBar(
      content: const Text(EntryTexts.deleted),
      // Gone after the usual time, like "Entry saved".
      persist: false,
      action: SnackBarAction(
        label: EntryTexts.undo,
        onPressed: () async {
          try {
            await entries.restore(result);
          } on Exception {
            messenger.showSnackBar(
              const SnackBar(content: Text(EntryTexts.notRestored)),
            );
          }
        },
      ),
    ),
  );
}

/// The Entry screen at `/log/<id>` (S02-14 AC1, AC2, AC10, AC12): the
/// entry's date, practice, activity, chips and fields, who logged and last
/// changed it and when, with "Edit entry" and "Delete entry".
class EntryScreen extends ConsumerStatefulWidget {
  const EntryScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> {
  /// The view shown last, kept while the screen closes after a delete, so
  /// it doesn't flash "This entry was deleted.".
  EntryView? _shown;
  var _deleting = false;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  Future<void> _edit() async {
    final updated = await context.push<bool>(
      AppRoutes.editEntry(widget.entryId),
    );
    if (updated != true || !mounted) return;
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(content: Text(EntryTexts.updated)),
    );
  }

  Future<void> _delete(LogEntry entry) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(EntryTexts.deleteTitle),
        content: Text(EntryTexts.deleteMessage(entry.startDate.year)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(EntryTexts.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(EntryTexts.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    final router = GoRouter.of(context);
    try {
      final deletion = await ref
          .read(logEntryRepositoryProvider)
          .softDelete(entry.id);
      if (!mounted) return;
      if (router.canPop()) {
        router.pop(deletion);
      } else {
        router.go(AppRoutes.entries);
      }
    } on Exception {
      if (!mounted) return;
      setState(() => _deleting = false);
      _messengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text(EntryTexts.notDeleted)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(entryViewProvider(widget.entryId));
    var shown = view.value;
    if (shown != null) _shown = shown;
    if (_deleting) shown = _shown;
    final Widget body;
    final List<Widget> actions;
    if (shown != null) {
      final entry = shown.entry;
      body = _EntryDetails(detail: shown.detail);
      actions = [
        IconButton(
          tooltip: EntryTexts.editTooltip,
          onPressed: _deleting ? null : _edit,
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: EntryTexts.deleteTooltip,
          onPressed: _deleting ? null : () => _delete(entry),
          icon: const Icon(Icons.delete_outline),
        ),
      ];
    } else if (view.hasError) {
      body = const _Centered(text: EntryTexts.loadFailed);
      actions = const [];
    } else if (view.hasValue) {
      body = const EntryGone();
      actions = const [];
    } else {
      body = const Center(child: CircularProgressIndicator());
      actions = const [];
    }
    // Its own messenger, so "Entry updated" shows on this screen and
    // doesn't follow it back to the list.
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(EntryTexts.screenTitle),
          actions: actions,
        ),
        body: body,
      ),
    );
  }
}

/// "This entry was deleted." and "Back", for a deleted or unknown entry
/// (S02-14 AC12).
class EntryGone extends StatelessWidget {
  const EntryGone({super.key});

  @override
  Widget build(BuildContext context) {
    return _Centered(
      text: EntryTexts.gone,
      button: FilledButton(
        onPressed: () {
          final router = GoRouter.of(context);
          if (router.canPop()) {
            router.pop();
          } else {
            router.go(AppRoutes.entries);
          }
        },
        child: const Text(EntryTexts.back),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.text, this.button});

  final String text;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final action = button;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }
}

class _EntryDetails extends StatelessWidget {
  const _EntryDetails({required this.detail});

  final EntryDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final changed = detail.changedText;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          detail.dateText,
          key: const ValueKey('entry-date'),
          style: secondary,
        ),
        const SizedBox(height: 4),
        Text(
          detail.title,
          key: const ValueKey('entry-title'),
          style: theme.textTheme.titleLarge,
        ),
        Text(
          detail.activity.label,
          key: const ValueKey('entry-activity'),
          style: secondary,
        ),
        if (detail.isUnplanned ||
            detail.isOutsidePlanYears ||
            detail.isRetired ||
            detail.isLate)
          Padding(
            key: const ValueKey('entry-chips'),
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (detail.isUnplanned)
                  const StatusPill(
                    label: EntryTexts.unplannedChip,
                    tone: PillTone.caution,
                  ),
                if (detail.isOutsidePlanYears)
                  const StatusPill(
                    label: EntryTexts.outsidePlanYearsChip,
                    tone: PillTone.caution,
                  ),
                // S02-16 AC8: a practice dropped during the year.
                if (detail.isRetired)
                  const StatusPill(label: retiredLabel, tone: PillTone.neutral),
                if (detail.isLate)
                  const StatusPill(
                    label: EntryTexts.lateChip,
                    tone: PillTone.caution,
                  ),
              ],
            ),
          ),
        const Divider(height: 32),
        ?_field('amount', EntryTexts.amount, detail.amountText),
        ?_field('hours', EntryTexts.hours, detail.hoursText),
        ?_field('cost', EntryTexts.cost, detail.costText),
        ?_field('performed-by', EntryTexts.performedBy, detail.performedBy),
        ?_field('notes', EntryTexts.notes, detail.notes),
        ?_field('version', EntryTexts.planVersion, detail.versionText),
        const Divider(height: 32),
        Text(
          detail.loggedText,
          key: const ValueKey('entry-logged'),
          style: secondary,
        ),
        if (changed != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              changed,
              key: const ValueKey('entry-changed'),
              style: secondary,
            ),
          ),
      ],
    );
  }

  /// A labelled value, or null when [value] is empty (AC1).
  Widget? _field(String key, String label, String? value) {
    if (value == null) return null;
    return _Field(
      key: ValueKey('entry-field-$key'),
      label: label,
      value: value,
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
