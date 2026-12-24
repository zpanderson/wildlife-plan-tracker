import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/import_steps.dart';
import '../../core/app/plan_reading_providers.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/plan_import_service.dart';
import '../../core/data/plan_reading_service.dart';
import '../../core/data/providers.dart';
import '../../core/domain/plan_document.dart';
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/platform/plan_file_picker.dart';
import '../../core/widgets/plan_files.dart';
import 'file_reading.dart';
import 'reading_card.dart';
import 'wizard_layout.dart';
import '../../core/widgets/destructive.dart';

enum _FileAction { moveUp, moveDown, replace, remove }

/// Step 1: attach the plan's files, documents and page photos in one
/// ordered list, or continue without them (S01-8, S02-10, S02-11). Each
/// pick is copied and attached at once; reordering, replacing and removing
/// are saved at once too. A card says what the app can read, and a line
/// under each file what came of reading it (S14-4).
class AttachStep extends ConsumerStatefulWidget {
  const AttachStep({
    super.key,
    required this.draft,
    required this.documents,
    this.mode = WizardMode.importPlan,
    required this.onNext,
    required this.onUsed,
  });

  final PlanVersion draft;

  /// The draft's files, in their order.
  final List<Document> documents;

  /// The wizard the step is in.
  final WizardMode mode;
  final VoidCallback onNext;

  /// Answers read from a file were saved to the draft (S14-4).
  final ValueChanged<PlanUsed> onUsed;

  @override
  ConsumerState<AttachStep> createState() => _AttachStepState();
}

class _AttachStepState extends ConsumerState<AttachStep> {
  var _busy = false;

  /// The order shown after a drag, until the saved order arrives, so the
  /// row doesn't jump back meanwhile.
  List<Document>? _reordered;

  PlanImportService get _service => ref.read(planImportServiceProvider);

  String get _draftId => widget.draft.id;

  @override
  void didUpdateWidget(AttachStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.documents, widget.documents)) _reordered = null;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(ScaffoldMessengerState messenger, String message) =>
      messenger.showSnackBar(SnackBar(content: Text(message)));

  Future<List<PickedFile>?> _pickFiles(
    PlanFileKind kind, {
    required bool several,
  }) => ref
      .read(planFilePickerProvider)
      .pickFiles(extensions: planFileExtensions(kind), allowMultiple: several);

  /// "Choose documents", "Choose page photos" and their "Add …" forms. The
  /// button only chooses which picker opens; each file's kind comes from
  /// its extension (S02-11 AC7).
  Future<void> _add(PlanFileKind kind) => _run(() async {
    final messenger = ScaffoldMessenger.of(context);
    final files = await _pickFiles(kind, several: true);
    if (files == null || files.isEmpty) return;
    try {
      await _service.attachFiles(_draftId, files);
    } on PlanFileRefused catch (e) {
      _show(messenger, e.message);
    } on Exception {
      _show(
        messenger,
        files.length == 1
            ? "The file couldn't be attached."
            : "The files couldn't be attached.",
      );
    }
  });

  Future<void> _replace(Document document) => _run(() async {
    final messenger = ScaffoldMessenger.of(context);
    final files = await _pickFiles(document.fileKind, several: false);
    if (files == null || files.isEmpty) return;
    try {
      await _service.replaceFile(_draftId, document.id, files.first);
    } on PlanFileRefused catch (e) {
      _show(messenger, e.message);
    } on Exception {
      _show(messenger, "The file couldn't be attached.");
    }
  });

  Future<void> _remove(Document document) async {
    final remove = await _confirm(
      // The name as the list shows it: "B.pdf (deleted)" once its document
      // row is deleted (S04-29 AC1, S03-31 AC5).
      title: 'Remove ${document.title}?',
      text:
          'It will be removed from the plan. Nothing else in the plan '
          'changes.',
    );
    if (remove != true || !mounted) return;
    await _run(() => _service.removeFile(_draftId, document.id));
  }

  Future<void> _removeAll(int count) async {
    final remove = await _confirm(
      title: 'Remove all $count files?',
      text:
          'They will be removed from the plan. Nothing else in the plan '
          'changes.',
    );
    if (remove != true || !mounted) return;
    await _run(() => _service.removeAllFiles(_draftId));
  }

  Future<bool?> _confirm({required String title, required String text}) =>
      showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: destructiveTextStyle(context),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );

  /// Moves [document] to [position] (1 to n), saved at once (S02-11 AC3).
  Future<void> _move(Document document, int position) => _run(() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.moveFile(_draftId, document.id, position);
    } on Object {
      // E.g. the list changed meanwhile: show the saved order again.
      if (mounted) setState(() => _reordered = null);
      _show(messenger, "The file couldn't be moved.");
    }
  });

  /// A row dragged from [oldIndex] to [newIndex], both counted in the list
  /// as it is after the move.
  void _onReorder(List<Document> documents, int oldIndex, int newIndex) {
    if (newIndex == oldIndex) return;
    final reordered = [...documents];
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    setState(() => _reordered = reordered);
    _move(moved, newIndex + 1);
  }

  void _onAction(_FileAction action, Document document, int index) {
    switch (action) {
      case _FileAction.moveUp:
        _move(document, index);
      case _FileAction.moveDown:
        _move(document, index + 2);
      case _FileAction.replace:
        _replace(document);
      case _FileAction.remove:
        _remove(document);
    }
  }

  Future<void> _next() => _run(() async {
    await _service.completeAttachStep(_draftId);
    widget.onNext();
  });

  @override
  Widget build(BuildContext context) {
    final documents = _reordered ?? widget.documents;
    if (documents.isEmpty) return _empty();
    return WizardStepBody.slivers(
      slivers: [
        if (ref.watch(planPhotosProvider(_draftId)).length > 1)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(
              child: PagePhotosCard(
                key: const ValueKey('page-photos'),
                versionId: _draftId,
                propertyId: widget.draft.propertyId,
                mode: widget.mode,
                onUsed: widget.onUsed,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverReorderableList(
            itemCount: documents.length,
            onReorderItem: (from, to) => _onReorder(documents, from, to),
            proxyDecorator: (child, index, animation) =>
                Material(elevation: 4, child: child),
            itemBuilder: (context, index) =>
                _fileRow(documents, index, key: ValueKey(documents[index].id)),
          ),
        ),
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
          sliver: SliverToBoxAdapter(child: ReadingCard()),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          sliver: SliverToBoxAdapter(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _add(PlanFileKind.document),
                  icon: const Icon(Icons.note_add_outlined),
                  label: const Text('Add documents'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _add(PlanFileKind.image),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add page photos'),
                ),
                if (documents.length >= 2)
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _removeAll(documents.length),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove all'),
                  ),
              ],
            ),
          ),
        ),
      ],
      actions: _actions(),
    );
  }

  /// "Next"; while a file has answers nobody has looked at, the main button
  /// opens the first such file's instead, with "Next" beside it, so that
  /// going on without them is a choice (S14-4).
  List<Widget> _actions() {
    final next = _busy ? null : _next;
    final photos = ref.watch(photoPagesProvider(_draftId));
    for (final source in ref.watch(planSourcesProvider(_draftId))) {
      final answered = source.reading.value?.answered ?? 0;
      if (answered == 0) continue;
      // Not before the last photo is read.
      if (photos.reading != null && isPlanPhoto(source.documents.first)) {
        continue;
      }
      final isNew = source.documents.any(
        (document) =>
            ref.watch(planFileReviewedProvider(document.id)).value == false,
      );
      if (!isNew) continue;
      return [
        Expanded(
          child: OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            // The main button stays on top when the two don't fit side by
            // side.
            overflowDirection: VerticalDirection.up,
            spacing: 8,
            children: [
              TextButton(onPressed: next, child: const Text('Next')),
              FilledButton(
                key: const ValueKey('review-answers'),
                onPressed: _busy
                    ? null
                    : () => reviewPlanFile(
                        context,
                        ref,
                        documents: source.documents,
                        propertyId: widget.draft.propertyId,
                        mode: widget.mode,
                        onUsed: widget.onUsed,
                      ),
                child: Text(
                  reviewAnswersLabel(answered),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ];
    }
    return stepActions(primary: 'Next', onPrimary: next);
  }

  Widget _fileRow(List<Document> documents, int index, {required Key key}) {
    final document = documents[index];
    final last = documents.length - 1;
    return Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlanFileTile(
            document: document,
            onTap: () => openPlanDocument(context, ref, document),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PopupMenuButton<_FileAction>(
                  tooltip: 'File options',
                  enabled: !_busy,
                  onSelected: (action) => _onAction(action, document, index),
                  itemBuilder: (_) => [
                    if (index > 0)
                      const PopupMenuItem(
                        value: _FileAction.moveUp,
                        child: Text('Move up'),
                      ),
                    if (index < last)
                      const PopupMenuItem(
                        value: _FileAction.moveDown,
                        child: Text('Move down'),
                      ),
                    const PopupMenuItem(
                      value: _FileAction.replace,
                      child: Text('Replace'),
                    ),
                    const PopupMenuItem(
                      value: _FileAction.remove,
                      child: Text('Remove'),
                    ),
                  ],
                ),
                if (documents.length >= 2)
                  ReorderableDragStartListener(
                    index: index,
                    enabled: !_busy,
                    child: const SizedBox.square(
                      dimension: 48,
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
              ],
            ),
          ),
          PlanFileLine(
            versionId: _draftId,
            document: document,
            propertyId: widget.draft.propertyId,
            mode: widget.mode,
            onUsed: widget.onUsed,
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    return WizardStepBody(
      content: [
        // Plain words (S08-8 I1, 2026-12-21): the file types are named only
        // in the picker's error (unsupportedFileMessage).
        const Text(
          'Attach your plan to keep it at hand while you enter it. You can '
          'skip this.',
        ),
        const SizedBox(height: 16),
        const ReadingCard(),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : () => _add(PlanFileKind.document),
          icon: const Icon(Icons.attach_file),
          label: const Text('Choose documents'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _add(PlanFileKind.image),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Choose page photos'),
        ),
      ],
      // The button takes the bar's width, so at large text or on a narrow
      // screen its label wraps instead of overflowing (QA observation 38).
      actions: [
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy ? null : _next,
              child: const Text(
                'Continue without a document',
                textAlign: TextAlign.end,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
