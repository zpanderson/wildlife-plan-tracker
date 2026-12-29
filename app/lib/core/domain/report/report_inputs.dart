/// What the year's report is worked out from (S06-5 AC2; D51, D52; reports
/// design 6.5): plain values, read by `ReportService.readInputs` in one
/// transaction. Pure Dart: no clock, no time zone. Moments the report reads
/// as dates (when an entry or a photo was added) come as local calendar
/// dates, worked out by the reader; the instants the CSV prints come as
/// stored (UTC).
library;

import '../census/census_records.dart';
import '../census/count_lines.dart';
import '../census/nest_box_check.dart' show BoxCheck;
import '../census/route_rules.dart' show VisibilityMeasurement;
import '../census/species.dart';
import '../dashboard.dart';
import '../details/work_details.dart';
import '../document_kind.dart';
import '../entry_rules.dart';
import '../map/boundary.dart';
import '../map/counted_once.dart';
import '../map/geo_point.dart';
import '../map/map_feature.dart';
import '../map/place_uses.dart' show PlaceUses;
import '../map/placement.dart';
import '../map/symbol_library.dart' show SymbolChoices;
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

/// A live survey of the report's year or the year before (S07-13 AC1;
/// D57): its row, its live entry's start date and live feature links, and
/// the sums of its live lines.
final class ReportSurvey {
  ReportSurvey({
    required this.survey,
    required this.date,
    Iterable<String> featureIds = const [],
    SurveyTotals? totals,
    this.linesChangedAt,
  }) : featureIds = List.unmodifiable(featureIds),
       totals = totals ?? SurveyTotals.empty;

  final CensusSurveyInfo survey;

  /// Its entry's start date: the night a count started (O78), which gives
  /// its census year (O77).
  final DateTime date;

  /// The map features its entry is linked to by live links, in the order
  /// linked (a count's route is the one line among them, design 6.3).
  final List<String> featureIds;

  /// The sums of its live lines (D58).
  final SurveyTotals totals;

  /// The latest `updated_at` of its lines, deleted ones included (an
  /// undone tap changed the count; S07-15 AC4, Q259), as stored (UTC); null
  /// with no line.
  final DateTime? linesChangedAt;

  String get entryId => survey.logEntryId;
}

/// A live harvest record of the report's year or the year before (S07-13
/// AC1; D57), with its live entry's start date.
final class ReportHarvest {
  const ReportHarvest({required this.harvest, required this.date});

  final HarvestInfo harvest;

  /// Its entry's start date: the day it was taken (O77).
  final DateTime date;

  String get entryId => harvest.logEntryId;
}

/// A reference of `references.json`, as the report prints a source
/// ("Source: <title>"; S07-13 AC9).
final class ReportReference {
  const ReportReference({required this.title, required this.url});

  final String title;
  final String url;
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
    required this.symbolChoices,
    this.boundary = const BoundaryReading.none(),
    Iterable<Placement> boundaryRows = const [],
    Iterable<ReportPhoto> photos = const [],
    Iterable<ReportDocument> documents = const [],
    Iterable<ReportAnswerInfo> answers = const [],
    required this.form,
    Map<String, String> catalogNames = const {},
    Iterable<ReportSurvey> surveys = const [],
    Iterable<ReportHarvest> harvests = const [],
    Map<String, List<VisibilityMeasurement>> measurements = const {},
    this.species,
    Iterable<PropertySpeciesChoice> propertySpecies = const [],
    Map<String, ReportReference> references = const {},
    this.entryDetails = const {},
    this.workDetails,
    this.hasPlanFiles = false,
    this.pickedPlaces = const {},
    this.placeUses = PlaceUses.none,
    Iterable<BoxCheck> boxChecks = const [],
    Map<String, String?> boxTargets = const {},
  }) : owners = List.unmodifiable(owners),
       accounts = List.unmodifiable(accounts),
       entries = List.unmodifiable(entries),
       completions = List.unmodifiable(completions),
       features = List.unmodifiable(features),
       boundaryRows = List.unmodifiable(boundaryRows),
       photos = List.unmodifiable(photos),
       documents = List.unmodifiable(documents),
       answers = List.unmodifiable(answers),
       catalogNames = Map.unmodifiable(catalogNames),
       surveys = List.unmodifiable(surveys),
       harvests = List.unmodifiable(harvests),
       measurements = Map.unmodifiable({
         for (final MapEntry(:key, :value) in measurements.entries)
           key: List<VisibilityMeasurement>.unmodifiable(value),
       }),
       propertySpecies = List.unmodifiable(propertySpecies),
       references = Map.unmodifiable(references),
       boxChecks = List.unmodifiable(boxChecks),
       boxTargets = Map.unmodifiable(boxTargets);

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

  /// The property's own map icons (O31, D26): the map page draws them.
  final SymbolChoices symbolChoices;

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

  /// The live surveys of the year and the year before whose entries are
  /// live (S07-13 AC1): last year's spotlight counts are shown beside this
  /// year's (AC8).
  final List<ReportSurvey> surveys;

  /// The live harvest records of the year and the year before whose
  /// entries are live.
  final List<ReportHarvest> harvests;

  /// The live measurements of the property's routes (`route_visibility`,
  /// D61), by route, as the route rules read them: a run reads the one in
  /// effect on its date (D37, rule 3), its shape on that date coming from
  /// [features].
  final Map<String, List<VisibilityMeasurement>> measurements;

  /// The species file (S07-2), which names species and classes and says
  /// which are deer; null when it couldn't be loaded (every species then
  /// reads as "Unknown species", and no figure is worked out).
  final SpeciesCatalog? species;

  /// The property's `property_species` rows: its own species' names and
  /// the listed set (the main species, S07-3 AC19).
  final List<PropertySpeciesChoice> propertySpecies;

  /// The references the census advice cites, by id (`references.json`):
  /// the section prints each advice's source (S07-13 AC9).
  final Map<String, ReportReference> references;

  /// What the year's entries say about their work (S10-3): by entry id, the
  /// stored answers by detail key, null ones left out.
  final Map<String, Map<String, String>> entryDetails;

  /// The questions file, which [entryDetails] are read with; null when it
  /// couldn't be loaded (they then fill nothing).
  final WorkDetails? workDetails;

  /// Whether the property has files of its plan's own (`planSource`), which
  /// no report includes: the review says so (S12-4).
  final bool hasPlanFiles;

  /// The places of the entries whose amount is their places, by entry id: a
  /// place counts once in the year's amounts (S13-1, `countedOnce`). An
  /// entry's own line keeps what it logged.
  final Map<String, PickedPlaces> pickedPlaces;

  /// What the live places are used for today (S15-4), for the map's key
  /// (S15-11): a use has no dates of its own.
  final PlaceUses placeUses;

  /// The live nest box checks of the property's live entries (S17-8), of any
  /// year: the report reads its own year's.
  final List<BoxCheck> boxChecks;

  /// Which species each box is for, as stored (`nest_box.target_species`,
  /// D109), by feature id.
  final Map<String, String?> boxTargets;
}
