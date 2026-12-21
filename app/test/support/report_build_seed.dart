// An owner's year for the PDF build's end-to-end checks (D07-7): the host
// test of the app's own build wiring (test/core/app/report_providers_test
// .dart) and the Android emulator's (integration_test/report_build_test
// .dart) seed the same year.
import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart' show newId;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart'
    show PickedFile;

import 'census_helpers.dart';

/// A real 160 × 120 JPEG (a color gradient, 1,748 bytes), which Android's
/// image codecs can decode.
final Uint8List gradientJpeg = base64Decode(
  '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',
);

/// A real PDF of [pages] pages, page k saying "Receipt page k".
Future<Uint8List> receiptPdf({int pages = 2}) {
  final document = pw.Document();
  for (var k = 1; k <= pages; k++) {
    document.addPage(pw.Page(build: (_) => pw.Text('Receipt page $k')));
  }
  return document.save();
}

/// What [seedOwnerYear] wrote.
typedef OwnerYear = ({String propertyId, String photoId, String documentId});

/// An owner's 2026, on [census]'s database, its files in [store] as the
/// app's intake leaves them: "Home Ranch" with a plan in effect (habitat
/// control, supplemental water and census), a habitat entry on Feb 3 with
/// a 2-page PDF receipt attached, a water entry on Apr 10 with one photo
/// (its original and display copy, [gradientJpeg]), and a spotlight count
/// on Aug 12 (2 bucks, 5 does, 3 fawns).
Future<OwnerYear> seedOwnerYear(CensusData census, FileStore store) async {
  final data = census.data;
  final propertyId = await census.property();
  await data.activePlan(
    propertyId,
    activities: const [
      Activity.habitatControl,
      Activity.supplementalWater,
      Activity.census,
    ],
  );
  Future<void> save(FileKey key, Uint8List bytes) => store.save(
    key,
    PickedFile(
      name: key.relativePath.split('/').last,
      sizeBytes: bytes.length,
      openRead: () => Stream.value(bytes),
    ),
  );

  final pdf = await receiptPdf();
  final document = PreparedDocument(
    id: newId(),
    propertyId: propertyId,
    kind: DocumentKind.receipt,
    fileName: 'Brush receipt.pdf',
    mimeType: 'application/pdf',
    sizeBytes: pdf.length,
    contentHash: 'd' * 64,
  );
  await save(
    FileKey(
      kind: FileKind.document,
      propertyId: propertyId,
      rowId: document.id,
      extension: 'pdf',
    ),
    pdf,
  );
  census.tick();
  await census.entryService.add(
    EntryFields(
      propertyId: propertyId,
      activity: Activity.habitatControl,
      startDate: DateTime.utc(2026, 2, 3),
      description: 'Cleared brush along the creek',
      amount: 12,
      unit: PracticeUnit.acres,
      performedBy: 'Pat',
    ),
    documentChanges: DocumentChanges(added: [document]),
  );

  final photo = PreparedPhoto(
    id: newId(),
    propertyId: propertyId,
    origin: PhotoOrigin.camera,
    fileName: 'PXL_20260410_153000.jpg',
    type: PhotoType.jpeg,
    sizeBytes: gradientJpeg.length,
    contentHash: 'a' * 64,
    size: PixelSize(160, 120),
    displaySizeBytes: gradientJpeg.length,
  );
  for (final kind in [FileKind.photoOriginal, FileKind.photoDisplay]) {
    await save(
      FileKey(
        kind: kind,
        propertyId: propertyId,
        rowId: photo.id,
        extension: 'jpg',
      ),
      gradientJpeg,
    );
  }
  census.tick();
  await census.entryService.add(
    EntryFields(
      propertyId: propertyId,
      activity: Activity.supplementalWater,
      startDate: DateTime.utc(2026, 4, 10),
      description: 'Filled the trough at the north well',
    ),
    photoChanges: PhotoChanges(added: [photo]),
  );

  census.tick();
  await census.census.add(
    census.countEntry(propertyId, notes: 'Clear and calm'),
    spotlight,
    counts: const {bucks: 2, does: 5, fawns: 3},
  );
  return (propertyId: propertyId, photoId: photo.id, documentId: document.id);
}
