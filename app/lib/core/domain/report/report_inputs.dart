/// What the year's report is worked out from (S06-5 AC2; D51, D52; reports
/// design 6.5): plain values, read by `ReportService.readInputs` in one
/// transaction. Pure Dart: no clock, no time zone. Moments the report reads
/// as dates (when an entry or a photo was added) come as local calendar
/// dates, worked out by the reader; the instants the CSV prints come as
/// stored (UTC).
library;

import '../dashboard.dart';
import '../document_kind.dart';
import '../entry_rules.dart';
import '../map/boundary.dart';
import '../map/geo_point.dart';
import '../map/map_feature.dart';
import '../map/placement.dart';
import '../photos/photo_labels.dart';
import '../practice_progress.dart';
import 'form_definition.dart';

/// The property, as today's rows give it (D51: the owner and tract details
/// are today's).
final class ReportProperty {
  const ReportProperty({
    required this.id,
    required this.name,
    this.county,
    this.additionalCounties = const [],
    this.totalAcres,
  });

  final String id;
  final String name;

  /// The majority county's name, as stored ("Llano County"); null when not
  /// set.
  final String? county;

  /// The other counties' names, in the stored order ("Burnet County", or
  /// "County 48999" for a code the county directory doesn't have).
  final List<String> additionalCounties;

  final double? totalAcres;
}

/// A live owner, in the property's order.
final class ReportOwner {
  const ReportOwner({
    required this.name,
    this.street,
    this.city,
    this.state,
    this.zip,
    this.phone,
  });

  final String name;
  final String? street;
  final String? city;
  final String? state;
  final String? zip;
  final String? phone;
}

/// A live appraisal account, in the property's order, with its county's
/// name (null when it has no county).
final class ReportAccount {
  const ReportAccount({required this.number, this.countyName});

  final String number;
  final String? countyName;
}

/// One of the year's live entries, with what the report and the CSV need
/// beyond [info] (which the plan's rules read).
final class ReportEntry {
  ReportEntry({
    required this.info,
    required this.loggedOn,
    required this.createdAt,
    required this.updatedAt,
    this.hours,
    this.costCents,
    this.performedBy,
    this.notes,
    this.loggedLatitude,
    this.loggedLongitude,
    this.loggedAccuracyM,
    Iterable<String> featureIds = const [],
  }) : featureIds = List.unmodifiable(featureIds);

  /// The entry as the year, late and progress rules read it.
  final EntryInfo info;

  /// The local calendar date it was first saved on (`created_at` in the
  /// phone's zone), for "Entered late" (LOG-8, `isLate`).
  final DateTime loggedOn;

  /// When it was logged and last changed, as stored (UTC instants).
  final DateTime createdAt;
  final DateTime updatedAt;

  final double? hours;
  final int? costCents;
  final String? performedBy;
  final String? notes;

  /// Where the phone was when the entry was first saved, as stored.
  final double? loggedLatitude;
  final double? loggedLongitude;
  final double? loggedAccuracyM;

  /// The map features it is linked to by live links, in the order linked.
  final List<String> featureIds;

  String get id => info.id;
}

/// One of the property's map features, deleted or not (an entry can name a
/// deleted one), with its live placements in [info].
final class ReportFeature {
  const ReportFeature(this.info, {this.deleted = false});

  final MapFeatureInfo info;
  final bool deleted;
}

/// A live photo of one of the year's entries or of a map feature.
final class ReportPhoto {
  const ReportPhoto({
    required this.id,
    this.entryId,
    this.featureId,
    required this.position,
    required this.origin,
    this.mimeType,
    this.caption,
    required this.includeInReport,
    this.takenAt,
    this.takenOn,
    required this.addedOn,
    this.location,
    required this.isOnPhone,
  });

  final String id;
  final String? entryId;
  final String? featureId;

  /// Its place among its entry's or feature's photos, from 1.
  final int position;

  /// How it was added (PHO-10); null for one this build doesn't know.
  final PhotoOrigin? origin;

  /// The original's stored type (`photos.mime_type`), which names its file;
  /// the report's copies are made from the display copy, or from the
  /// original when this phone has no display copy (S06-12 AC5).
  final String? mimeType;

  final String? caption;
  final bool includeInReport;

  /// When it was taken, as stored (UTC), and its local calendar date; null
  /// when not known.
  final DateTime? takenAt;
  final DateTime? takenOn;

  /// The local calendar date it was added on (`created_at`).
  final DateTime addedOn;

  /// Its own position, or null.
  final GeoPoint? location;

  /// Whether this phone holds the photo (its `file_states` row has the
  /// original or the display copy, D12).
  final bool isOnPhone;
}

/// A live document of one of the year's entries, or of the property itself
/// (belonging to no entry, and not a plan file).
final class ReportDocument {
  const ReportDocument({
    required this.id,
    this.entryId,
    required this.kind,
    required this.fileName,
    this.mimeType,
    required this.addedOn,
    required this.isOnPhone,
    this.sizeBytes,
  });

  final String id;

  /// The entry it belongs to; null for one of the property's own.
  final String? entryId;
  final DocumentKind kind;
  final String fileName;
  final String? mimeType;

  /// The file's size as stored (`documents.size_bytes`), read tolerantly
  /// (D16, D17): null when it isn't known or isn't a whole number of bytes
  /// of zero or more. The size before a build counts it for a PDF that
  /// goes in (S06-25); nothing reads the file for it.
  final int? sizeBytes;

  /// The local calendar date it was added on (`created_at`).
  final DateTime addedOn;

  /// Whether this phone holds the file (its `file_states` row has the
  /// original, D12).
  final bool isOnPhone;
}

/// A live answer row of the year, as stored (D50): what reads as an answer
/// is the report's to decide (`readsAsAnswer`).
final class ReportAnswerInfo {
  const ReportAnswerInfo({
    required this.fieldKey,
    this.value,
    this.copiedFromYear,
  });

  final String fieldKey;
  final String? value;
  final int? copiedFromYear;
}

/// Everything the year's report is worked out from (S06-5 AC2).
final class ReportInputs {
  ReportInputs({
    required this.year,
    required this.property,
    Iterable<ReportOwner> owners = const [],
    Iterable<ReportAccount> accounts = const [],
    required this.plans,
    Iterable<ReportEntry> entries = const [],
    Iterable<CompletionInfo> completions = const [],
    Iterable<ReportFeature> features = const [],
    this.boundary = const BoundaryReading.none(),
    Iterable<Placement> boundaryRows = const [],
    Iterable<ReportPhoto> photos = const [],
    Iterable<ReportDocument> documents = const [],
    Iterable<ReportAnswerInfo> answers = const [],
    required this.form,
    Map<String, String> catalogNames = const {},
  }) : owners = List.unmodifiable(owners),
       accounts = List.unmodifiable(accounts),
       entries = List.unmodifiable(entries),
       completions = List.unmodifiable(completions),
       features = List.unmodifiable(features),
       boundaryRows = List.unmodifiable(boundaryRows),
       photos = List.unmodifiable(photos),
       documents = List.unmodifiable(documents),
       answers = List.unmodifiable(answers),
       catalogNames = Map.unmodifiable(catalogNames);

  /// The year the rows were read for.
  final int year;

  final ReportProperty property;
  final List<ReportOwner> owners;
  final List<ReportAccount> accounts;

  /// The saved plan versions and their practices.
  final PropertyPlans plans;

  /// The year's live entries.
  final List<ReportEntry> entries;

  /// The year's live done marks.
  final List<CompletionInfo> completions;

  /// The property's map features, deleted ones included, each with its
  /// live placements: the year's map is worked out from them (D37).
  final List<ReportFeature> features;

  /// The property's stored boundary (today's) and its live boundary rows:
  /// the boundary on a date is worked out from them (D37).
  final BoundaryReading boundary;
  final List<Placement> boundaryRows;

  /// The live photos of the year's entries and of the property's features.
  final List<ReportPhoto> photos;

  /// The live documents of the year's entries and the property's own.
  final List<ReportDocument> documents;

  /// The year's live answer rows, as stored.
  final List<ReportAnswerInfo> answers;

  /// TPWD's form (S06-2).
  final FormDefinition form;

  /// The catalog's practice names by key.
  final Map<String, String> catalogNames;
}
