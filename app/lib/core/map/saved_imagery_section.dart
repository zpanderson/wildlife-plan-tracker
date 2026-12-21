import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/providers.dart';
import '../domain/map/geometry.dart';
import '../domain/map/saved_imagery.dart';
import 'imagery_downloader.dart';
import 'imagery_saver.dart';
import 'map_providers.dart';
import '../widgets/destructive.dart';

/// Property details' "Saved imagery" section (S03-8 AC13): the size of the
/// tile store, which every property shares, and "Clear saved imagery".
/// With [propertyId], it also saves that property's imagery for use with
/// no signal (S03-28 AC4, AC5). Here in `core/map/` so Property details
/// (S03-1) and S03-28's saving can show it.
class SavedImagerySection extends ConsumerStatefulWidget {
  const SavedImagerySection({super.key, this.inset = 16, this.propertyId});

  /// The space at the section's sides: 16 on its own, 0 inside a screen
  /// that already pads its content, as Property details does (D03-112).
  final double inset;

  /// The property whose imagery "Save imagery for offline use" saves; none
  /// without it.
  final String? propertyId;

  @override
  ConsumerState<SavedImagerySection> createState() =>
      _SavedImagerySectionState();
}

class _SavedImagerySectionState extends ConsumerState<SavedImagerySection> {
  late Future<int> _size;

  /// The save's bytes already counted in [_size] when it was read, so the
  /// line adds only what is saved after (S03-28 AC4).
  var _bytesAtRead = 0;

  /// The network check, the plan and the dialog are under way.
  var _preparing = false;

  /// Why this property's last save stopped, when it couldn't go on (S04-24
  /// AC1, AC2); shown until a save starts again.
  String? _stoppedMessage;

  @override
  void initState() {
    super.initState();
    _readSize();
    // A save that finished while the screen was closed: its message shows
    // now (S03-28 AC5).
    final saving = ref.read(imagerySaverProvider);
    if (saving != null && saving.result != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _finished(saving);
      });
    }
  }

  void _readSize() {
    final saving = ref.read(imagerySaverProvider);
    _bytesAtRead = saving != null && saving.running
        ? saving.progress.bytesSaved
        : 0;
    _size = ref.read(savedImageryProvider).sizeBytes();
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(clearSavedImageryTitle),
        content: const Text(clearSavedImageryMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final store = ref.read(savedImageryProvider);
    final cleared = store.clear().then((_) => store.sizeBytes());
    setState(() {
      _bytesAtRead = 0;
      _size = cleared;
    });
  }

  /// "Save imagery for offline use" (S03-28 AC4): offline, a message;
  /// otherwise the plan's tile count in a dialog, and "Save" starts the
  /// save, which outlives this screen.
  Future<void> _save(AreaGeometry area) async {
    final propertyId = widget.propertyId;
    if (propertyId == null || _preparing) return;
    setState(() => _preparing = true);
    try {
      final layer = (await ref.read(baseLayersProvider.future)).defaultLayer;
      final online = await ref
          .read(networkCheckProvider)
          .isOnline(layer.origin);
      if (!mounted) return;
      if (!online) {
        _message(saveImageryOfflineMessage);
        return;
      }
      final plan = imageryPlan(area, layer);
      if (plan.tileCount == 0) {
        _message(saveImageryTooLarge);
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(saveImageryTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(saveImageryMessage(plan.tileCount)),
              if (plan.droppedLevels) ...[
                const SizedBox(height: 12),
                const Text(saveImageryDroppedLevels),
              ],
            ],
          ),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      if (ref.read(imagerySaverProvider.notifier).start(propertyId, plan)) {
        _stoppedMessage = null;
      }
    } on Object {
      // The imagery settings couldn't be read: nothing to save with.
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  /// A save ended: the size is read again and, for this property, the
  /// message shows once (S03-28 AC4). A save that couldn't go on says why
  /// in the section (S04-24 AC1, AC2); one the user stopped says nothing.
  void _finished(ImagerySaving saving) {
    setState(_readSize);
    final result = saving.result;
    if (result == null || saving.propertyId != widget.propertyId) return;
    ref.read(imagerySaverProvider.notifier).acknowledge();
    if (result.stopped) {
      final message = switch (result.stopReason) {
        ImagerySaveStop.storage => imageryStoppedStorageMessage,
        ImagerySaveStop.connection => imageryStoppedConnectionMessage,
        ImagerySaveStop.user || null => null,
      };
      setState(() => _stoppedMessage = message);
      return;
    }
    _message(
      result.failed == 0
          ? imagerySavedMessage
          : imagerySavedExceptMessage(result.failed),
    );
  }

  void _message(String text) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(imagerySaverProvider, (previous, next) {
      if (next != null && next.result != null && previous?.result == null) {
        _finished(next);
      }
    });
    final theme = Theme.of(context);
    final inset = widget.inset;
    final saving = ref.watch(imagerySaverProvider);
    final running = saving != null && saving.running;
    final added = running ? saving.progress.bytesSaved - _bytesAtRead : 0;
    final propertyId = widget.propertyId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 16, inset, 8),
          child: Semantics(
            header: true,
            child: Text(savedImageryTitle, style: theme.textTheme.titleMedium),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: inset),
          title: FutureBuilder<int>(
            future: _size,
            builder: (context, snapshot) => Text(
              snapshot.hasError
                  ? "Saved imagery: the size couldn't be read"
                  : snapshot.hasData
                  ? savedImageryLabel(snapshot.requireData + added)
                  : 'Saved imagery: …',
            ),
          ),
          subtitle: const Text(savedImageryScope),
        ),
        if (propertyId != null)
          _SaveImagery(
            key: const ValueKey('save-imagery'),
            propertyId: propertyId,
            inset: inset,
            saving: saving,
            preparing: _preparing,
            stoppedMessage: _stoppedMessage,
            onSave: _save,
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: OutlinedButton.icon(
            // Not while a save writes to the store.
            onPressed: running ? null : _clear,
            icon: const Icon(Icons.delete_outline),
            label: const Text(clearSavedImageryButton),
          ),
        ),
      ],
    );
  }
}

/// "Save imagery for offline use", or while this property's imagery is
/// saved, "Saving imagery: 420 of 1,700" and "Stop" (S03-28 AC4), and
/// "Stopping…" once it is tapped (S04-24 AC3).
class _SaveImagery extends ConsumerWidget {
  const _SaveImagery({
    super.key,
    required this.propertyId,
    required this.inset,
    required this.saving,
    required this.preparing,
    required this.stoppedMessage,
    required this.onSave,
  });

  final String propertyId;
  final double inset;
  final ImagerySaving? saving;
  final bool preparing;

  /// Why the last save stopped, under the button (S04-24 AC1, AC2).
  final String? stoppedMessage;
  final void Function(AreaGeometry area) onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final saving = this.saving;
    final padding = EdgeInsets.fromLTRB(inset, 0, inset, 8);
    if (saving != null && saving.running && saving.propertyId == propertyId) {
      final progress = saving.progress;
      return Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    saving.stopping
                        ? stoppingImageryLabel
                        : savingImageryLabel(progress.done, progress.total),
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: saving.stopping
                      ? null
                      : ref.read(imagerySaverProvider.notifier).stop,
                  child: const Text(stopSavingImageryButton),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress.total == 0
                  ? null
                  : progress.done / progress.total,
            ),
          ],
        ),
      );
    }
    final area = ref.watch(mapBoundaryProvider(propertyId)).value?.area;
    // One save at a time: the store is shared.
    final busy = preparing || (saving != null && saving.running);
    final stoppedMessage = this.stoppedMessage;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton.tonalIcon(
            onPressed: area == null || busy ? null : () => onSave(area),
            icon: const Icon(Icons.download_for_offline_outlined),
            label: const Text(saveImageryButton),
          ),
          if (area == null) ...[
            const SizedBox(height: 4),
            Text(
              saveImageryNeedsBoundary,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (stoppedMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              stoppedMessage,
              key: const ValueKey('save-imagery-stopped'),
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}
