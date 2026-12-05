import 'package:material_ui/material_ui.dart';

import '../data/repositories/photo_repository.dart' show PhotoChanges;
import '../domain/photos/photo_item.dart';
import '../domain/photos/photo_labels.dart';
import '../domain/photos/photo_location.dart';
import '../domain/photos/photo_screening.dart';
import '../domain/photos/prepared_photo.dart';

/// What the photo viewer returns when it closes after deleting the last
/// photo, so the screen under it can say "Photo deleted" (S03-16 AC8).
const photoViewerDeletedLast = 'deleted-last';

/// What the photo viewer reads and changes (S03-16 AC6 to AC9): a form's
/// photos in memory ([FormPhotoList]), or an entry's or a feature's saved
/// photos, changed at once through the repository.
abstract interface class PhotoList {
  /// The photos, in order; ones still being prepared included.
  List<PhotoItem> get items;

  /// What a photo is removed from: "this entry", "Feeder 4".
  String get targetLabel;

  /// What a photo without its own position falls back to.
  PhotoPlace get place;

  /// Whether changes are saved at once (the Entry screen, a feature) or
  /// with the form's Save.
  bool get savesAtOnce;

  Future<void> setCaption(String id, String? caption);
  Future<void> setIncludeInReport(String id, bool include);
  Future<void> delete(String id);
}

/// An entry form's photos (S03-16 AC1 to AC5, AC9): the saved ones with
/// the form's pending edits, the new ones prepared on the form, and
/// placeholders for those still being prepared. Nothing is written until
/// the form's Save applies [changes].
class FormPhotoList extends ChangeNotifier implements PhotoList {
  FormPhotoList({
    required this.propertyId,
    List<PhotoItem> saved = const [],
    required this.discardFiles,
    this.target = PhotoTarget.entry,
  }) : _items = [...saved],
       _saved = {for (final item in saved) item.id: item};

  final String propertyId;
  final PhotoTarget target;

  /// Deletes the app's files of new photos dropped from the form.
  final Future<void> Function(List<PreparedPhoto> photos) discardFiles;

  final List<PhotoItem> _items;

  /// The saved photos as the form opened, so an edit that puts a value
  /// back is no change (D03-171, S02-14 AC5).
  final Map<String, PhotoItem> _saved;
  final _prepared = <String, PreparedPhoto>{};

  /// The placeholders of photos still being prepared, with where each came
  /// from (D03-173).
  final _placeholders = <String, PhotoOrigin>{};
  final _captions = <String, String?>{};
  final _include = <String, bool>{};
  final _deleted = <String>{};
  final _preparing = <Future<void>>{};
  var _nextPlaceholder = 0;
  PhotoPlace _place = noPhotoPlace;

  @override
  List<PhotoItem> get items => List.unmodifiable(_items);

  @override
  String get targetLabel => target.thisLabel;

  @override
  PhotoPlace get place => _place;

  /// Set by the form as its "Location on map" changes (S03-16 AC11).
  set place(PhotoPlace value) {
    _place = value;
  }

  @override
  bool get savesAtOnce => false;

  /// The photos on the form, deleted saved ones not counted, as S03-14
  /// AC9 screens new ones against.
  List<ExistingPhoto> get existing => [
    for (final item in _items)
      if (item.contentHash case final hash?)
        (contentHash: hash, isDeleted: false),
  ];

  /// Whether photos are still being prepared.
  bool get isPreparing => _preparing.isNotEmpty;

  /// How many photos are still being prepared: they count toward the limit
  /// (D03-172) and are new photos to discard (D03-173).
  int get preparingCount => _placeholders.length;

  /// Completes once no photo is being prepared (S03-16 AC2).
  Future<void> get idle async {
    while (_preparing.isNotEmpty) {
      await Future.wait([..._preparing]);
    }
  }

  /// The new photos, in order.
  List<PreparedPhoto> get newPhotos => [
    for (final item in _items) ?_prepared[item.id],
  ];

  /// The gallery copies of the new photos taken with the camera (S03-16
  /// AC5, S03-33): null for one still being prepared (D03-173), whose copy
  /// isn't known yet.
  List<GalleryCopyState?> get newCameraGalleryCopies => [
    for (final photo in newPhotos)
      if (photo.origin == PhotoOrigin.camera) photo.galleryCopy,
    for (final origin in _placeholders.values)
      if (origin == PhotoOrigin.camera) null,
  ];

  /// What Save writes: the new photos with their captions and settings,
  /// and the saved photos' edits and deletes.
  PhotoChanges get changes => PhotoChanges(
    added: newPhotos,
    captions: Map.of(_captions),
    includeInReport: Map.of(_include),
    deleted: Set.of(_deleted),
  );

  /// Shows [count] photos being prepared until [prepared] completes with
  /// them (S03-16 AC2). Placeholders that don't come back (a photo that
  /// fails to prepare) are dropped.
  ///
  /// Photos that come back after the form has gone, or after its new
  /// photos were discarded ([discardNew]), are discarded, files and all.
  void preparing(
    int count,
    Future<List<PreparedPhoto>> prepared, {
    PhotoOrigin origin = PhotoOrigin.gallery,
  }) {
    final ids = [
      for (var i = 0; i < count; i++) 'preparing-${_nextPlaceholder++}',
    ];
    for (final id in ids) {
      _placeholders[id] = origin;
    }
    _items.addAll([
      for (final id in ids) PhotoItem.preparing(id, propertyId: propertyId),
    ]);
    if (ids.isNotEmpty) notifyListeners();
    late final Future<void> done;
    done = prepared
        .then((photos) async {
          if (_disposed || _discarded) {
            await discardFiles(photos);
          } else {
            _addPrepared(photos, at: ids.isEmpty ? null : ids.first);
          }
        }, onError: (Object _) {})
        .whenComplete(() {
          _items.removeWhere((item) => ids.contains(item.id));
          ids.forEach(_placeholders.remove);
          _preparing.remove(done);
          if (!_disposed) notifyListeners();
        });
    _preparing.add(done);
  }

  var _disposed = false;

  /// The new photos were discarded ([discardNew]): any that finishes
  /// preparing afterwards is discarded too, not added (S04-47 AC4), until
  /// [keptAfterDiscard].
  var _discarded = false;

  /// The photos [discardNew] deleted the files of, still on the form until
  /// it closes, or until [keptAfterDiscard] takes them off.
  final _discardedIds = <String>{};

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _addPrepared(List<PreparedPhoto> photos, {String? at}) {
    final index = at == null ? -1 : _items.indexWhere((item) => item.id == at);
    final added = [
      for (final photo in photos)
        PhotoItem.prepared(photo, includeInReport: target == PhotoTarget.entry),
    ];
    for (final photo in photos) {
      _prepared[photo.id] = photo;
    }
    // In the order picked, where the first placeholder was.
    _items.insertAll(index < 0 ? _items.length : index, added);
  }

  @override
  Future<void> setCaption(String id, String? caption) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final cleaned = cleanCaption(caption);
    _items[index] = _items[index].copyWith(caption: () => cleaned);
    // Back to the saved caption is no change (D03-171).
    if (_saved[id] case final saved? when saved.caption == cleaned) {
      _captions.remove(id);
    } else {
      _captions[id] = cleaned;
    }
    notifyListeners();
  }

  @override
  Future<void> setIncludeInReport(String id, bool include) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _items[index] = _items[index].copyWith(includeInReport: include);
    // Back to the saved setting is no change (D03-171).
    if (_saved[id] case final saved? when saved.includeInReport == include) {
      _include.remove(id);
    } else {
      _include[id] = include;
    }
    notifyListeners();
  }

  /// Removes photo [id] from the form. A saved photo is deleted on Save; a
  /// new one is gone at once, with its files (its gallery copy stays).
  @override
  Future<void> delete(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _items.removeAt(index);
    _captions.remove(id);
    _include.remove(id);
    final prepared = _prepared.remove(id);
    if (prepared == null) {
      _deleted.add(id);
    }
    notifyListeners();
    if (prepared != null) await discardFiles([prepared]);
  }

  /// Deletes the app's files of every new photo, when the form is
  /// discarded (S03-16 AC5). Photos still being prepared aren't waited
  /// for: each is deleted when its preparation ends, prepared or failed
  /// (S04-47 AC4).
  Future<void> discardNew() async {
    _discarded = true;
    final photos = newPhotos;
    _discardedIds.addAll([for (final photo in photos) photo.id]);
    _prepared.clear();
    await discardFiles(photos);
  }

  /// The form was kept after [discardNew] (the navigation it was discarded
  /// for was dropped; S04-35 AC13, D04-19). The photos whose files it
  /// deleted leave the form, as they are gone (their gallery copies stay);
  /// a photo still being prepared is added when it is ready, as before
  /// [discardNew]; one that was ready meanwhile was deleted then and isn't
  /// on the form. Saved photos and their pending edits are as they were.
  void keptAfterDiscard() {
    _discarded = false;
    if (_discardedIds.isEmpty) return;
    _items.removeWhere((item) => _discardedIds.contains(item.id));
    for (final id in _discardedIds) {
      _captions.remove(id);
      _include.remove(id);
    }
    _discardedIds.clear();
    if (!_disposed) notifyListeners();
  }
}
