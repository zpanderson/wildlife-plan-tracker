import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/photo_providers.dart';
import '../../core/domain/map/saved_imagery.dart' show formatStorageSize;
import '../../core/domain/photos/photo_messages.dart';

/// Property details' "Photos on this phone" (S03-15 AC11, PHO-3, PHO-6):
/// how many photos and how much space, that they aren't uploaded yet and
/// where copies live, and how many camera photos have no gallery copy.
/// Not shown when the property has no photos.
class PhotoStorageSection extends ConsumerWidget {
  const PhotoStorageSection({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(photoStorageProvider(propertyId)).value;
    if (storage == null || storage.count == 0) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // First in the Documents card (S09-3), so no space above; the
        // space below parts it from "Documents".
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            header: true,
            child: Text(photosOnPhoneTitle, style: theme.textTheme.titleMedium),
          ),
        ),
        Text(
          photoStorageLine(storage.count, formatStorageSize(storage.bytes)),
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 4),
        Text(photosOnPhoneText, style: theme.textTheme.bodyMedium),
        if (storage.notInGallery > 0) ...[
          const SizedBox(height: 8),
          Text(
            notInGalleryText(storage.notInGallery),
            style: theme.textTheme.bodyMedium,
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
