import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/document_opener.dart';
import '../../core/data/document_files.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/domain/plan_document.dart';

/// One attached file as a row (shared labels): its name, and "Document ·
/// 2.4 MB" or "Page photo · 2.1 MB". Tapping it calls [onTap].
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
      title: Text(document.fileName),
      subtitle: Text(planFileSubtitle(kind, document.sizeBytes ?? 0)),
      onTap: onTap,
      trailing: trailing,
    );
  }
}

/// Opens [document], that one file only, in another app with its MIME type,
/// and explains in a snackbar when it can't be opened (S01-8 AC12, S02-10
/// AC7).
Future<void> openPlanDocument(
  BuildContext context,
  WidgetRef ref,
  Document document,
) async {
  final messenger = ScaffoldMessenger.of(context);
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
            padding: const EdgeInsets.only(bottom: 16),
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
