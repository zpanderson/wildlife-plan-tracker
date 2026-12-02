import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/attachments.dart';
import '../platform/gallery_saver.dart';
import 'attachment_service.dart';
import 'providers.dart';

/// Copies receipts and documents into the file store (S03-18 AC2).
final attachmentServiceProvider = Provider<AttachmentService>(
  (ref) => AttachmentService(
    store: ref.watch(fileStoreProvider),
    gallery: ref.watch(gallerySaverProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// An entry's receipts and documents, oldest first (S03-18 AC5).
final entryDocumentsProvider = StreamProvider.autoDispose
    .family<List<DocumentItem>, String>(
      (ref, entryId) =>
          ref.watch(documentRepositoryProvider).watchItemsForEntry(entryId),
      retry: (_, _) => null,
    );

/// A property's documents, oldest first (S03-18 AC9).
final propertyDocumentsProvider = StreamProvider.autoDispose
    .family<List<DocumentItem>, String>(
      (ref, propertyId) => ref
          .watch(documentRepositoryProvider)
          .watchPropertyItems(propertyId),
      retry: (_, _) => null,
    );
