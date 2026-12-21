import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/attachment_service.dart';
import '../data/document_providers.dart';
import '../data/photo_intake.dart';
import '../data/providers.dart'
    show documentOpenerProvider, fileStoreProvider, planFilePickerProvider;
import '../domain/attachments.dart';
import '../domain/document_kind.dart';
import '../domain/photos/photo_labels.dart';
import '../domain/photos/photo_messages.dart' show galleryCopiesStayText;
import '../domain/photos/photo_screening.dart';
import '../domain/plan_document.dart';
import '../platform/document_opener.dart';
import '../platform/photo_source.dart';
import 'add_photos_sheet.dart';
import 'destructive.dart';

/// "Receipts and documents" on an entry, and "Documents" on the property
/// (S03-18 AC1, AC3, AC5, AC9): a row per item, the section's buttons, and
/// [emptyText] with none.
///
/// A row is the file name, "Receipt · 1.2 MB", a thumbnail for a JPEG or
/// PNG or the type's icon otherwise, and a "File options" menu: the three
/// kinds, the current one checked, and "Remove", which asks first.
/// Tapping a row opens the file ([onOpen]).
class DocumentsSection extends StatelessWidget {
  const DocumentsSection({
    super.key,
    required this.title,
    required this.items,
    required this.removeTarget,
    required this.onOpen,
    required this.onKindChanged,
    required this.onRemove,
    this.buttons = const [],
    this.emptyText,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final List<DocumentItem> items;

  /// What a file is removed from: "this entry", "Hilltop Ranch".
  final String removeTarget;
  final void Function(DocumentItem item) onOpen;
  final void Function(DocumentItem item, DocumentKind kind) onKindChanged;
  final void Function(DocumentItem item) onRemove;
  final List<Widget> buttons;
  final String? emptyText;
  final EdgeInsetsGeometry padding;

  Future<void> _confirmRemove(BuildContext context, DocumentItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      // Scrolls, so a long file name with large text never pushes "Remove"
      // off the screen (D03-174).
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(removeDocumentTitle(item.fileName)),
        content: Text(
          [
            documentRemovedFromText(removeTarget),
            if (item.hasGalleryCopy) galleryCopiesStayText(1),
          ].join(' '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(removeDocumentCancel),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(removeDocumentLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) onRemove(item);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final emptyText = this.emptyText;
    return Padding(
      padding: padding,
      child: Column(
        key: ValueKey('documents-$title'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          if (items.isEmpty && emptyText != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(emptyText, style: theme.textTheme.bodyMedium),
            ),
          for (final item in items)
            DocumentRow(
              key: ValueKey('document-${item.id}'),
              item: item,
              onOpen: () => onOpen(item),
              onKindChanged: (kind) => onKindChanged(item, kind),
              onRemove: () => _confirmRemove(context, item),
            ),
          if (buttons.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: buttons),
          ],
        ],
      ),
    );
  }
}

/// One receipt or document (S03-18 AC1, AC3).
class DocumentRow extends StatelessWidget {
  const DocumentRow({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onKindChanged,
    required this.onRemove,
  });

  final DocumentItem item;
  final VoidCallback onOpen;
  final ValueChanged<DocumentKind> onKindChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    minTileHeight: 56,
    leading: SizedBox.square(
      dimension: 48,
      child: item.isPicture
          ? _DocumentThumbnail(item: item)
          : Icon(documentIcon(item.mimeType)),
    ),
    title: Text(item.fileName),
    subtitle: Text(documentSubtitle(item.kind, item.sizeBytes)),
    onTap: onOpen,
    trailing: PopupMenuButton<Object>(
      tooltip: fileOptionsLabel,
      onSelected: (choice) {
        if (choice is DocumentKind) {
          if (choice != item.kind) onKindChanged(choice);
        } else {
          onRemove();
        }
      },
      itemBuilder: (context) => [
        for (final kind in attachmentKinds)
          CheckedPopupMenuItem<Object>(
            value: kind,
            checked: kind == item.kind,
            child: Text(documentKindLabel(kind)),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem<Object>(
          value: 'remove',
          child: Text(removeDocumentLabel),
        ),
      ],
    ),
  );
}

/// Takes or picks one receipt photo (S03-15's sheet, its source and its
/// messages) and copies it as a document of [kind] for [propertyId]
/// (S03-18 AC1, AC2, AC9). Returns the documents copied (none when the user
/// backed out or it couldn't be attached; the snackbar says why).
/// [notices] keeps S03-15 AC16's gallery messages to once per form.
Future<List<PreparedDocument>> addReceiptPhoto(
  BuildContext context,
  WidgetRef ref, {
  required String propertyId,
  required int existing,
  required AttachmentTarget target,
  required DocumentKind kind,
  PhotoNotices? notices,
  AddPhotosChoice? choice,
}) async {
  final limit = switch (target) {
    AttachmentTarget.entry => maxEntryDocuments,
    AttachmentTarget.property => maxPropertyDocuments,
  };
  final chosen =
      choice ??
      await showAddPhotosSheet(
        context,
        remaining: limit - existing,
        fullText: switch (target) {
          AttachmentTarget.entry => tooManyEntryDocumentsMessage,
          AttachmentTarget.property => tooManyPropertyDocumentsMessage,
        },
      );
  if (chosen == null || !context.mounted) return const [];
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(attachmentServiceProvider);
  final source = ref.read(photoSourceProvider);
  final picked = switch (chosen) {
    AddPhotosChoice.camera => await source.takePhoto(),
    AddPhotosChoice.gallery => await source.pickPhotos(1),
  };
  if (picked.failure case final failure?) {
    messenger.showSnackBar(
      SnackBar(content: Text(photoSourceMessage(failure))),
    );
    return const [];
  }
  if (picked.isCanceled) return const [];
  final documents = <PreparedDocument>[];
  final messages = <String>[];
  for (final photo in picked.photos) {
    final outcome = await service.attachPhoto(
      photo,
      origin: chosen == AddPhotosChoice.camera
          ? PhotoOrigin.camera
          : PhotoOrigin.gallery,
      propertyId: propertyId,
      existing: existing + documents.length,
      target: target,
      kind: kind,
    );
    documents.addAll(outcome.documents);
    if (outcome.message case final message?) messages.add(message);
    messages.addAll(
      (notices ?? PhotoNotices()).take(
        PhotoIntakeResult(
          galleryRefused: outcome.galleryRefused,
          galleryFailed: outcome.galleryFailed,
        ),
        PhotoTarget.entry,
      ),
    );
  }
  if (messages.isNotEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(messages.join('\n'))));
  }
  return documents;
}

/// "Attach files" and "Choose files" (S03-18 AC1, AC9): the file picker,
/// several files, offering S02-10 AC1's document and image extensions;
/// then copies them as documents of [kind]. Returns the documents copied;
/// a pick that doesn't fit attaches nothing and says why.
Future<List<PreparedDocument>> attachFiles(
  BuildContext context,
  WidgetRef ref, {
  required String propertyId,
  required int existing,
  required AttachmentTarget target,
  required DocumentKind kind,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(attachmentServiceProvider);
  final files = await ref
      .read(planFilePickerProvider)
      .pickFiles(
        extensions: [for (final type in planFileTypes) ...type.extensions],
        allowMultiple: true,
      );
  if (files == null || files.isEmpty) return const [];
  final outcome = await service.attachFiles(
    files,
    propertyId: propertyId,
    existing: existing,
    target: target,
    kind: kind,
  );
  if (outcome.message case final message?) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
  return outcome.documents;
}

/// Opens [item] in another app through `DocumentOpener`, with S02-10 AC7's
/// message when no app can (S03-18 AC5).
///
/// [messenger] is the screen's own messenger when it has one.
Future<void> openDocumentItem(
  BuildContext context,
  WidgetRef ref,
  DocumentItem item, {
  ScaffoldMessengerState? messenger,
}) async {
  messenger ??= ScaffoldMessenger.of(context);
  final store = ref.read(fileStoreProvider);
  final key = item.fileKey;
  File? file;
  try {
    if (key != null && await store.exists(key)) file = await store.open(key);
  } on Object {
    file = null;
  }
  final result = file == null
      ? DocumentOpenResult.fileNotFound
      : await ref
            .read(documentOpenerProvider)
            .open(file.path, mimeType: item.mimeType);
  final message = switch (result) {
    DocumentOpenResult.opened => null,
    DocumentOpenResult.noAppToOpen => noAppToOpenMessage(
      storedFileType(item.fileName, item.mimeType)?.typeName,
    ),
    DocumentOpenResult.fileNotFound => fileNotOnPhoneMessage,
    DocumentOpenResult.failed => fileOpenFailedMessage,
  };
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

/// The icon of a file of [mimeType] that has no thumbnail.
IconData documentIcon(String? mimeType) => switch (mimeType) {
  'application/pdf' => Icons.picture_as_pdf_outlined,
  final String type when type.startsWith('image/') => Icons.image_outlined,
  _ => Icons.description_outlined,
};

class _DocumentThumbnail extends ConsumerStatefulWidget {
  const _DocumentThumbnail({required this.item});

  final DocumentItem item;

  @override
  ConsumerState<_DocumentThumbnail> createState() => _DocumentThumbnailState();
}

class _DocumentThumbnailState extends ConsumerState<_DocumentThumbnail> {
  late final Future<File?> _file = _find();

  Future<File?> _find() async {
    final key = widget.item.fileKey;
    if (key == null) return null;
    final store = ref.read(fileStoreProvider);
    try {
      return await store.exists(key) ? await store.open(key) : null;
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return FutureBuilder<File?>(
      future: _file,
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file == null) return Icon(documentIcon(widget.item.mimeType));
        return ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Image.file(
            file,
            cacheWidth: (48 * ratio).round(),
            fit: BoxFit.cover,
            errorBuilder: (context, _, _) =>
                Icon(documentIcon(widget.item.mimeType)),
          ),
        );
      },
    );
  }
}
