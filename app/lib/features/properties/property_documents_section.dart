import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/attachment_service.dart';
import '../../core/data/document_providers.dart';
import '../../core/data/providers.dart';
import '../../core/domain/attachments.dart';
import '../../core/domain/document_kind.dart';
import '../../core/domain/photos/photo_messages.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/add_photos_sheet.dart';
import '../../core/widgets/documents_section.dart';
import '../../core/widgets/failed_write.dart';

/// Property details' "Documents" (S03-18 AC9, AC10; PHO-5): the property's
/// documents that belong to no entry and aren't plan files, oldest first,
/// and "Add document". Changes are saved at once; a new document is a
/// "Letter or correspondence" (Q70).
class PropertyDocumentsSection extends ConsumerWidget {
  const PropertyDocumentsSection({
    super.key,
    required this.propertyId,
    required this.propertyName,
  });

  final String propertyId;
  final String propertyName;

  Future<void> _add(BuildContext context, WidgetRef ref, int existing) async {
    final choice = await showModalBottomSheet<_AddChoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const _AddDocumentSheet(),
    );
    if (choice == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(attachmentServiceProvider);
    final documents = ref.read(documentRepositoryProvider);
    final List<PreparedDocument> added;
    if (choice == _AddChoice.files) {
      added = await attachFiles(
        context,
        ref,
        propertyId: propertyId,
        existing: existing,
        target: AttachmentTarget.property,
        kind: DocumentKind.letter,
      );
    } else {
      added = await addReceiptPhoto(
        context,
        ref,
        propertyId: propertyId,
        existing: existing,
        target: AttachmentTarget.property,
        kind: DocumentKind.letter,
        choice: choice == _AddChoice.camera
            ? AddPhotosChoice.camera
            : AddPhotosChoice.gallery,
      );
    }
    if (added.isEmpty) return;
    try {
      await documents.addAttached(added, propertyId: propertyId);
    } on Object catch (error) {
      // A refusal or a failed save; anything else is a bug and surfaces
      // (S05-21 AC3, v0.4.0 observation 130).
      if (!isWriteRefusal(error)) rethrow;
      await service.discard(added);
      // The limit's message is chosen by the refusal's reason, never by
      // the error's class (S05-21 AC2, D45).
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            refusalReason(error) == WriteRefusalReason.limit
                ? tooManyPropertyDocumentsMessage
                : "The document couldn't be saved.",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(propertyDocumentsProvider(propertyId)).value;
    if (items == null) return const SizedBox.shrink();
    final documents = ref.read(documentRepositoryProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: DocumentsSection(
        title: propertyDocumentsTitle,
        items: items,
        emptyText: noPropertyDocumentsText,
        removeTarget: propertyName,
        onOpen: (item) => openDocumentItem(context, ref, item),
        // Awaited: a failure says so, and the list shows what is stored
        // (S04-34 AC5).
        onKindChanged: (item, kind) => unawaited(
          saveOrSay(
            ScaffoldMessenger.maybeOf(context),
            () => documents.setKind(item.id, kind),
          ),
        ),
        onRemove: (item) => unawaited(
          saveOrSay(
            ScaffoldMessenger.maybeOf(context),
            () => documents.softDelete(item.id),
          ),
        ),
        buttons: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => _add(context, ref, items.length),
            icon: const Icon(Icons.note_add_outlined),
            label: const Text(addDocumentLabel),
          ),
        ],
      ),
    );
  }
}

enum _AddChoice { camera, gallery, files }

/// "Add document": "Take photo", "Choose from gallery" and "Choose files".
class _AddDocumentSheet extends StatelessWidget {
  const _AddDocumentSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void choose(_AddChoice choice) => Navigator.of(context).pop(choice);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  addDocumentLabel,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.photo_camera),
              title: const Text(takePhotoLabel),
              onTap: () => choose(_AddChoice.camera),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.photo_library),
              title: const Text(chooseFromGalleryLabel),
              onTap: () => choose(_AddChoice.gallery),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.folder_open_outlined),
              title: const Text(chooseFilesLabel),
              onTap: () => choose(_AddChoice.files),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
