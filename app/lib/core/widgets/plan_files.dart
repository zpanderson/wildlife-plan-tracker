import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/mappers.dart';
import '../data/providers.dart';
import '../domain/plan_document.dart';
import '../platform/document_files.dart';
import '../platform/document_opener.dart';
import 'system_bar.dart';

/// One attached file as a row (shared labels): its name, and "Document ·
/// 2.4 MB" or "Page photo · 2.1 MB". A file whose document row is deleted
/// is titled "B.pdf (deleted)" (S03-31 AC5). Tapping it calls [onTap].
class PlanFileTile extends StatelessWidget {
  const PlanFileTile({
    super.key,
    required this.document,
    required this.onTap,
    this.trailing,
  });

  final Document document;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final kind = document.fileKind;
    return ListTile(
      leading: Icon(switch (kind) {
        PlanFileKind.document => Icons.description_outlined,
        PlanFileKind.image => Icons.image_outlined,
      }),
      title: Text(document.title),
      subtitle: Text(planFileSubtitle(kind, document.sizeBytes ?? 0)),
      onTap: onTap,
      trailing: trailing,
    );
  }
}

/// Opens [document], that one file only, in another app with its MIME type,
/// and explains in a snackbar when it can't be opened (S01-8 AC12, S02-10
/// AC7). A document whose row is deleted is never opened, even when its
/// copy is on the phone: the snackbar says so (S03-31 AC5), and its copy is
/// left alone.
Future<void> openPlanDocument(
  BuildContext context,
  WidgetRef ref,
  Document document,
) async {
  final messenger = ScaffoldMessenger.of(context);
  if (document.deletedAt != null) {
    messenger.showSnackBar(
      const SnackBar(content: Text(deletedPlanFileMessage)),
    );
    return;
  }
  final file = await documentFile(ref.read(fileStoreProvider), document);
  final result = file == null
      ? DocumentOpenResult.fileNotFound
      : await ref
            .read(documentOpenerProvider)
            .open(file.path, mimeType: document.mimeType);
  final message = switch (result) {
    DocumentOpenResult.opened => null,
    DocumentOpenResult.noAppToOpen => noAppToOpenMessage(
      document.fileType?.typeName,
    ),
    DocumentOpenResult.fileNotFound => 'This file is no longer on this phone.',
    DocumentOpenResult.failed => "This file couldn't be opened.",
  };
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

/// "View plan document" (S02-10 AC9, S02-11 AC8): with one file, opens it;
/// with several, lists them in the "Plan files" sheet, and opens the one
/// tapped once the sheet has closed, so a message about it shows.
Future<void> viewPlanDocuments(
  BuildContext context,
  WidgetRef ref,
  List<Document> documents,
) async {
  if (documents.isEmpty) return;
  if (documents.length == 1) {
    return openPlanDocument(context, ref, documents.single);
  }
  final picked = await showModalBottomSheet<Document>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) => _PlanFilesSheet(documents: documents),
  );
  if (picked != null && context.mounted) {
    await openPlanDocument(context, ref, picked);
  }
}

class _PlanFilesSheet extends StatelessWidget {
  const _PlanFilesSheet({required this.documents});

  final List<Document> documents;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Semantics(
            header: true,
            child: Text(
              'Plan files',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: padAboveSystemBar(
              context,
              const EdgeInsets.only(bottom: 16),
            ),
            children: [
              for (final document in documents)
                PlanFileTile(
                  document: document,
                  onTap: () => Navigator.of(context).pop(document),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
