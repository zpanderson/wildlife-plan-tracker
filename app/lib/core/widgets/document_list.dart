import 'package:material_ui/material_ui.dart';

import '../data/attachment_service.dart';
import '../domain/attachments.dart';
import '../domain/document_kind.dart';
import '../domain/photos/prepared_photo.dart';

/// [document] as its row shows it.
DocumentItem documentItemOf(PreparedDocument document) => DocumentItem(
  id: document.id,
  propertyId: document.propertyId,
  kind: document.kind,
  fileName: document.fileName,
  mimeType: document.mimeType,
  sizeBytes: document.sizeBytes,
  hasGalleryCopy: document.galleryCopy == GalleryCopyState.saved,
  isNew: true,
);

/// An entry form's receipts and documents (S03-18 AC1 to AC3, AC8): the
/// saved ones with pending kinds and removals, and the new ones copied on
/// the form. Nothing is written until the form's Save applies [changes].
class FormDocumentList extends ChangeNotifier {
  FormDocumentList({
    List<DocumentItem> saved = const [],
    required this.discardFiles,
  }) : _items = [...saved],
       _savedKinds = {for (final item in saved) item.id: item.kind};

  /// Deletes the app's copies of new documents dropped from the form.
  final Future<void> Function(List<PreparedDocument> documents) discardFiles;

  final List<DocumentItem> _items;
  final _prepared = <String, PreparedDocument>{};
  final _kinds = <String, DocumentKind>{};

  /// The saved documents' kinds as the form opened, so setting a kind back
  /// is no change (D03-171, S02-14 AC5).
  final Map<String, DocumentKind> _savedKinds;
  final _removed = <String>{};

  List<DocumentItem> get items => List.unmodifiable(_items);

  /// The documents on the form, for the limit.
  int get count => _items.length;

  /// The new documents, in order.
  List<PreparedDocument> get newDocuments => [
    for (final item in _items)
      if (_prepared[item.id] case final document?)
        PreparedDocument(
          id: document.id,
          propertyId: document.propertyId,
          kind: _kinds[item.id] ?? document.kind,
          fileName: document.fileName,
          mimeType: document.mimeType,
          sizeBytes: document.sizeBytes,
          contentHash: document.contentHash,
          galleryCopy: document.galleryCopy,
        ),
  ];

  /// The gallery copies of the new receipt photos taken with the camera
  /// (S03-18 AC8, S03-33): only those have a [PreparedDocument.galleryCopy].
  List<GalleryCopyState> get newCameraGalleryCopies => [
    for (final document in _prepared.values) ?document.galleryCopy,
  ];

  /// What Save writes.
  DocumentChanges get changes => DocumentChanges(
    added: newDocuments,
    kinds: {
      for (final MapEntry(:key, :value) in _kinds.entries)
        if (!_prepared.containsKey(key)) key: value,
    },
    removed: Set.of(_removed),
  );

  void add(List<PreparedDocument> documents) {
    for (final document in documents) {
      _prepared[document.id] = document;
      _items.add(documentItemOf(document));
    }
    notifyListeners();
  }

  void setKind(String id, DocumentKind kind) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _items[index] = _items[index].withKind(kind);
    if (_savedKinds[id] == kind) {
      _kinds.remove(id);
    } else {
      _kinds[id] = kind;
    }
    notifyListeners();
  }

  /// Removes [id] from the form: a saved one on Save, a new one at once,
  /// with its copy (its gallery copy stays).
  Future<void> remove(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _items.removeAt(index);
    _kinds.remove(id);
    final prepared = _prepared.remove(id);
    if (prepared == null) _removed.add(id);
    notifyListeners();
    if (prepared != null) await discardFiles([prepared]);
  }

  /// The documents [discardNew] deleted the copies of, still on the form
  /// until it closes, or until [keptAfterDiscard] takes them off.
  final _discardedIds = <String>{};

  /// Deletes the copies of every new document, when the form is discarded.
  Future<void> discardNew() async {
    final documents = _prepared.values.toList();
    _discardedIds.addAll(_prepared.keys);
    _prepared.clear();
    await discardFiles(documents);
  }

  /// The form was kept after [discardNew] (the navigation it was discarded
  /// for was dropped; S04-35 AC13, D04-19): the documents whose copies it
  /// deleted leave the form, as they are gone (a gallery copy stays). Saved
  /// documents and their pending kinds and removals are as they were.
  void keptAfterDiscard() {
    if (_discardedIds.isEmpty) return;
    _items.removeWhere((item) => _discardedIds.contains(item.id));
    _discardedIds.forEach(_kinds.remove);
    _discardedIds.clear();
    notifyListeners();
  }
}
