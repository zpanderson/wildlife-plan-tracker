import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/photo_providers.dart';
import '../../core/data/repositories/photo_repository.dart';
import '../../core/domain/photos/photo_item.dart';
import '../../core/domain/photos/photo_labels.dart';
import '../../core/domain/photos/photo_location.dart';
import '../../core/domain/photos/photo_messages.dart';
import '../../core/domain/photos/photo_screening.dart';
import '../../core/widgets/photo_list.dart';
import '../../core/widgets/photo_section.dart';
import 'caption_dialog.dart';
import '../../core/widgets/destructive.dart';

/// The full-screen photo viewer (S03-16 AC6 to AC10, S03-17 AC3), outside
/// the shell. One viewer with two modes: a form's photos in memory
/// ([PhotoViewerScreen.form], saved with the form's Save), or an entry's or
/// a feature's saved photos, changed at once through `PhotoRepository`.
class PhotoViewerScreen extends ConsumerStatefulWidget {
  const PhotoViewerScreen.form({
    super.key,
    required FormPhotoList this.list,
    required this.initialId,
  }) : entryId = null,
       featureId = null;

  const PhotoViewerScreen.entry({
    super.key,
    required String this.entryId,
    required this.initialId,
  }) : list = null,
       featureId = null;

  const PhotoViewerScreen.feature({
    super.key,
    required String this.featureId,
    required this.initialId,
  }) : list = null,
       entryId = null;

  final FormPhotoList? list;
  final String? entryId;
  final String? featureId;

  /// The photo it opens at.
  final String initialId;

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

/// An entry's or a feature's saved photos as the viewer changes them: at
/// once, through the repository (S03-16 AC9).
class _SavedPhotos implements PhotoList {
  _SavedPhotos({
    required this.items,
    required this.targetLabel,
    required this.place,
    required this.photos,
  });

  @override
  final List<PhotoItem> items;
  @override
  final String targetLabel;
  @override
  final PhotoPlace place;
  final PhotoRepository photos;

  @override
  bool get savesAtOnce => true;

  @override
  Future<void> setCaption(String id, String? caption) =>
      photos.setCaption(id, caption);

  @override
  Future<void> setIncludeInReport(String id, bool include) =>
      photos.setIncludeInReport(id, include);

  @override
  Future<void> delete(String id) => photos.softDelete([id]);
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen> {
  late String _currentId = widget.initialId;
  PageController? _pages;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  var _busy = false;

  @override
  void initState() {
    super.initState();
    widget.list?.addListener(_changed);
  }

  @override
  void dispose() {
    widget.list?.removeListener(_changed);
    _pages?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// The photos and what they belong to, or null while loading.
  PhotoList? _list() {
    final form = widget.list;
    if (form != null) return form;
    final photos = ref.watch(photoRepositoryProvider);
    final entryId = widget.entryId;
    if (entryId != null) {
      final items = ref.watch(entryPhotosProvider(entryId)).value;
      if (items == null) return null;
      return _SavedPhotos(
        items: items,
        targetLabel: PhotoTarget.entry.thisLabel,
        place: ref.watch(entryPhotoPlaceProvider(entryId)),
        photos: photos,
      );
    }
    final featureId = widget.featureId!;
    final items = ref.watch(featurePhotosProvider(featureId)).value;
    final feature = ref.watch(photoFeatureProvider(featureId)).value;
    if (items == null) return null;
    return _SavedPhotos(
      items: items,
      targetLabel: feature?.info.name ?? PhotoTarget.feature.thisLabel,
      place: ref.watch(featurePhotoPlaceProvider(featureId)),
      photos: photos,
    );
  }

  Future<void> _run(Future<void> Function() change, PhotoList list) async {
    if (_busy) return;
    _busy = true;
    try {
      await change();
    } on Exception {
      if (list.savesAtOnce) {
        _messengerKey.currentState?.showSnackBar(
          const SnackBar(content: Text(photoChangeFailedMessage)),
        );
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _editCaption(PhotoList list, PhotoItem item) async {
    final result = await showCaptionDialog(context, initial: item.caption);
    if (result == null || !mounted) return;
    await _run(() => list.setCaption(item.id, result.caption), list);
  }

  Future<void> _delete(PhotoList list, List<PhotoItem> items, int index) async {
    final item = items[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(deletePhotoTitle),
        content: Text(
          [
            photoRemovedFromText(list.targetLabel),
            if (item.hasGalleryCopy) galleryCopiesStayText(1),
          ].join(' '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(deletePhotoCancel),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(deletePhotoConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final remaining = [
      for (final other in items)
        if (other.id != item.id) other,
    ];
    var deleted = false;
    await _run(() async {
      await list.delete(item.id);
      deleted = true;
    }, list);
    if (!deleted || !mounted) return;
    if (remaining.isEmpty) {
      Navigator.of(context).pop(photoViewerDeletedLast);
      return;
    }
    // The next photo, or the previous one when it was the last.
    final next = remaining[index < remaining.length ? index : index - 1];
    setState(() => _currentId = next.id);
    _pages?.jumpToPage(remaining.indexOf(next));
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(content: Text(photoDeletedMessage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _list();
    final items = [
      for (final item in list?.items ?? const <PhotoItem>[])
        if (!item.isPreparing) item,
    ];
    var index = items.indexWhere((item) => item.id == _currentId);
    if (index < 0 && items.isNotEmpty) index = 0;
    final pages = _pages ??= list == null
        ? null
        : PageController(initialPage: index < 0 ? 0 : index);
    final Widget body;
    final List<Widget> actions;
    final String title;
    if (list == null) {
      body = const Center(child: CircularProgressIndicator());
      actions = const [];
      title = '';
    } else if (items.isEmpty) {
      body = const Center(child: Text(noPhotosYet));
      actions = const [];
      title = '';
    } else {
      final current = items[index];
      title = viewerTitle(index + 1, items.length);
      actions = [
        IconButton(
          tooltip: editCaptionLabel,
          onPressed: () => _editCaption(list, current),
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: deletePhotoLabel,
          onPressed: () => _delete(list, items, index),
          icon: const Icon(Icons.delete_outline),
        ),
      ];
      body = PageView.builder(
        controller: pages,
        itemCount: items.length,
        onPageChanged: (page) => setState(() => _currentId = items[page].id),
        itemBuilder: (context, page) => _PhotoPage(
          key: ValueKey('viewer-${items[page].id}'),
          item: items[page],
          place: list.place,
          onIncludeChanged: (value) =>
              _run(() => list.setIncludeInReport(items[page].id, value), list),
        ),
      );
    }
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        body: body,
      ),
    );
  }
}

/// One photo and its details (S03-16 AC6, AC10).
class _PhotoPage extends StatelessWidget {
  const _PhotoPage({
    super.key,
    required this.item,
    required this.place,
    required this.onIncludeChanged,
  });

  final PhotoItem item;
  final PhotoPlace place;
  final ValueChanged<bool> onIncludeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final caption = item.caption;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListView(
      children: [
        // Fills the width, and can be pinch-zoomed.
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: 200,
            maxHeight: size.height * 0.6,
          ),
          child: InteractiveViewer(
            maxScale: 5,
            child: SizedBox(
              width: size.width,
              child: StoredPhotoImage(
                item: item,
                cacheWidth: (size.width * ratio).round(),
                fit: BoxFit.contain,
                showText: true,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                caption ?? noCaptionText,
                key: const ValueKey('viewer-caption'),
                style: caption == null ? secondary : theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 12),
              Text(
                takenLabel(item.takenAt?.toLocal()),
                key: const ValueKey('viewer-taken'),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              // On the photo's date (S05-7 AC4): taken, else the entry's
              // start date, else the day it was added, as shown here.
              Text(
                photoLocationIn(
                  item.position,
                  place,
                  takenOn: item.takenAt?.toLocal(),
                  addedOn: item.addedAt?.toLocal(),
                ).label,
                key: const ValueKey('viewer-location'),
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        SwitchListTile(
          key: const ValueKey('viewer-include'),
          title: const Text(includeInReportLabel),
          value: item.includeInReport,
          onChanged: onIncludeChanged,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(notUploadedYetText, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    originIcon(item.origin),
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      photoOriginLine(item.origin, item.galleryCopy),
                      key: const ValueKey('viewer-origin'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
