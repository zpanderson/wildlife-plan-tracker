import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/providers.dart' show fileStoreProvider;
import '../domain/photos/photo_item.dart';
import '../domain/photos/photo_labels.dart';
import '../domain/photos/photo_messages.dart';

/// The thumbnails' size: at least 96 dp square (S03-16 AC1).
const photoThumbnailSize = 96.0;

/// The "Photos" section of an entry form, the Entry screen and a feature's
/// sheet (S03-16 AC1, AC12; S03-17 AC1): the heading, "3 photos", a
/// thumbnail of each in order, and "Add photos" when [onAdd] is given.
/// With none, [emptyText] shows when given.
class PhotoSection extends StatelessWidget {
  const PhotoSection({
    super.key,
    required this.items,
    required this.onOpen,
    this.onAdd,
    this.emptyText,
    this.padding = EdgeInsets.zero,
  });

  final List<PhotoItem> items;
  final void Function(PhotoItem item) onOpen;
  final VoidCallback? onAdd;
  final String? emptyText;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = items.where((item) => !item.isPreparing).length;
    final emptyText = this.emptyText;
    final onAdd = this.onAdd;
    return Padding(
      padding: padding,
      child: Column(
        key: const ValueKey('photo-section'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(photosSectionTitle, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 4),
          if (ready > 0)
            Text(
              photoCountLabel(ready),
              key: const ValueKey('photo-count'),
              style: theme.textTheme.bodyMedium,
            )
          else if (items.isEmpty && emptyText != null)
            Text(emptyText, style: theme.textTheme.bodyMedium),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, item) in items.indexed)
                  PhotoThumbnail(
                    key: ValueKey('photo-${item.id}'),
                    item: item,
                    number: index + 1,
                    total: items.length,
                    onTap: item.isPreparing ? null : () => onOpen(item),
                  ),
              ],
            ),
          ],
          if (onAdd != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onAdd,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text(addPhotosButton),
            ),
          ],
        ],
      ),
    );
  }
}

/// One photo's thumbnail (S03-16 AC1, AC14): the photo, square, with its
/// origin badge (PHO-10) in a corner, white on a dark scrim; a progress
/// indicator while it is being prepared.
class PhotoThumbnail extends StatelessWidget {
  const PhotoThumbnail({
    super.key,
    required this.item,
    required this.number,
    required this.total,
    this.onTap,
  });

  final PhotoItem item;
  final int number;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      label: item.isPreparing
          ? 'Photo $number of $total, being added'
          : photoSemanticsLabel(
              number,
              total,
              item.origin,
              item.takenAt?.toLocal(),
            ),
      button: onTap != null,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: photoThumbnailSize,
        child: Material(
          color: theme.colorScheme.surfaceContainerHighest,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (item.isPreparing)
                  const Center(child: CircularProgressIndicator())
                else
                  StoredPhotoImage(
                    item: item,
                    cacheWidth: (photoThumbnailSize * ratio).round(),
                    fit: BoxFit.cover,
                  ),
                if (!item.isPreparing)
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: OriginBadge(origin: item.origin),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// PHO-10's badge: `Icons.photo_camera` for a photo taken in the app,
/// `Icons.photo_library` for one imported from the gallery; white on a
/// dark scrim, so it reads over any photo.
class OriginBadge extends StatelessWidget {
  const OriginBadge({super.key, required this.origin});

  final PhotoOrigin origin;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: ValueKey('origin-badge-${origin.name}'),
    decoration: BoxDecoration(
      color: const Color(0xCC000000),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Padding(
      padding: const EdgeInsets.all(2),
      child: Icon(originIcon(origin), size: 16, color: Colors.white),
    ),
  );
}

/// The icon of [origin] (section 1, "Photo origin").
IconData originIcon(PhotoOrigin origin) => switch (origin) {
  PhotoOrigin.camera => Icons.photo_camera,
  PhotoOrigin.gallery => Icons.photo_library,
};

/// A photo from this phone's files (S03-16 AC10): the display copy, or the
/// original decoded at [cacheWidth] when there is no display copy, or
/// `Icons.image_not_supported` with "Preview not available on this phone"
/// when neither is there or can be decoded.
class StoredPhotoImage extends ConsumerStatefulWidget {
  const StoredPhotoImage({
    super.key,
    required this.item,
    this.cacheWidth,
    this.fit = BoxFit.contain,
    this.showText = false,
  });

  final PhotoItem item;
  final int? cacheWidth;
  final BoxFit fit;

  /// Whether the "not available" state shows its text, not only its icon.
  final bool showText;

  @override
  ConsumerState<StoredPhotoImage> createState() => _StoredPhotoImageState();
}

class _StoredPhotoImageState extends ConsumerState<StoredPhotoImage> {
  late Future<File?> _file;

  @override
  void initState() {
    super.initState();
    _file = _find();
  }

  @override
  void didUpdateWidget(StoredPhotoImage old) {
    super.didUpdateWidget(old);
    if (old.item.id != widget.item.id ||
        old.item.hasDisplay != widget.item.hasDisplay) {
      _file = _find();
    }
  }

  Future<File?> _find() async {
    final store = ref.read(fileStoreProvider);
    final item = widget.item;
    for (final key in [
      if (item.hasDisplay) item.displayKey,
      item.originalKey,
    ]) {
      if (key == null) continue;
      try {
        if (await store.exists(key)) return await store.open(key);
      } on Object {
        // Try the next.
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<File?>(
    future: _file,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox.expand();
      }
      final file = snapshot.data;
      if (file == null) return PreviewNotAvailable(showText: widget.showText);
      return Image.file(
        file,
        cacheWidth: widget.cacheWidth,
        fit: widget.fit,
        errorBuilder: (context, _, _) =>
            PreviewNotAvailable(showText: widget.showText),
      );
    },
  );
}

/// `Icons.image_not_supported`, with "Preview not available on this phone"
/// when [showText] (S03-16 AC10).
class PreviewNotAvailable extends StatelessWidget {
  const PreviewNotAvailable({super.key, this.showText = false});

  final bool showText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.image_not_supported,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          if (showText)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                previewNotAvailableText,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}
