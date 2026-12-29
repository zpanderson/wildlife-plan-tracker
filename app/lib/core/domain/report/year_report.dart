/// The year's report (S06-5; RPT-1, RPT-2, RPT-5; D51, D52; reports design
/// 6.5, 6.7): one model between the rows and the page, which the review
/// screen, the PDF, the CSV and the tests read. Worked out by one pure
/// function, [buildYearReport], from [ReportInputs], with the year and
/// today passed in: it reads no clock and no time zone, and nothing of it
/// is stored.
///
/// It reuses the rules that already decide each thing (`buildYearDashboard`,
/// `classifyEntries`, `PropertyPlans.forYear`, `featuresIn`, `boundaryIn`
/// through `loggedSiteBoundary`, `loggedSiteStatus`, `isLate`) and works
/// none of them out again. Filling in the form is S06-6's.
library;

import '../activity.dart';
import '../census/census_kinds.dart' show CensusKind, surveyKindOf;
import '../dashboard.dart';
import '../details/entry_answers.dart';
import '../details/work_details.dart';
import '../entry_rules.dart';
import '../map/boundary.dart';
import '../map/counted_once.dart';
import '../map/geo_point.dart';
import '../map/logged_site.dart';
import '../map/map_feature.dart';
import '../map/map_shown.dart';
import '../map/placements.dart' show addDays;
import '../map/map_views.dart';
import '../map/symbol_library.dart' show SymbolChoices;
import '../photos/photo_location.dart';
import '../plan_document.dart';
import '../plan_rules.dart';
import '../document_kind.dart';
import 'answer_rules.dart';
import 'census_section.dart';
import 'entry_columns.dart';
import 'form_definition.dart';
import 'nest_box_section.dart';
import 'report_inputs.dart';
import 'report_map.dart';

/// The package's sections, by permanent key (D6, D52; design 6.5): the
/// [name] is what `reports.sections` stores. In design 6.7's order; census,
/// the map and expenses take their places when they exist.
enum ReportSection {
  /// TPWD's form PWD-888, filled in: in every report (O68).
  form,

  /// The cover and index: in every report (RPT-11).
  cover,

  /// The 3-of-7 result and each activity's practices.
  summary,

  /// The year's logged work.
  work,

  /// Census: the year's counts, observations, other surveys and harvest
  /// records (S07-13; RPT-2 section 5).
  census,

  /// Nest boxes: the season's figures, box by box, and the rounds (S17-8).
  nestBoxes,

  /// The year's map (RPT-6, S13-3).
  map,

  /// The photo appendix.
  photos,

  /// The supporting documents.
  documents,

  /// Expenses by activity (RPT-7, later).
  expenses,
}

/// The cover's facts (S06-5 AC3; RPT-2): today's owner and tract details
/// (D51), the year's plan, and the date built.
final class ReportCover {
  ReportCover({
    required this.propertyName,
    this.majorityCounty,
    Iterable<String> additionalCounties = const [],
    Iterable<ReportAccount> accounts = const [],
    this.totalAcres,
    Iterable<String> owners = const [],
    required this.year,
    this.planVersion,
    Iterable<PlanVersionInfo> versionsInEffect = const [],
    required this.builtOn,
  }) : additionalCounties = List.unmodifiable(additionalCounties),
       accounts = List.unmodifiable(accounts),
       owners = List.unmodifiable(owners),
       versionsInEffect = List.unmodifiable(versionsInEffect);

  final String propertyName;

  /// The majority county's name; null when not set.
  final String? majorityCounty;
  final List<String> additionalCounties;

  /// Each account with its county's name.
  final List<ReportAccount> accounts;
  final double? totalAcres;

  /// The owners' names, in the property's order.
  final List<String> owners;
  final int year;

  /// The version that counts for the year (`versionForYear`, through
  /// `PropertyPlans.forYear`); null with no plan in effect.
  final PlanVersionInfo? planVersion;

  /// Every version in effect on some day of the year (up to today in the
  /// current year) whose plan years include the year, by version number.
  final List<PlanVersionInfo> versionsInEffect;

  /// The date built: today, passed in.
  final DateTime builtOn;
}

/// One of the year's entries as "Work by activity" shows it (S06-5 AC5).
final class ReportWorkEntry {
  ReportWorkEntry({
    required this.entry,
    required this.status,
    this.practice,
    Iterable<String> featureNames = const [],
    required this.loggedSite,
    required this.isLate,
    Iterable<ReportPhoto> photos = const [],
    required this.exported,
    this.seeCensus = false,
    this.seeNestBoxes = false,
    this.censusKind,
  }) : featureNames = List.unmodifiable(featureNames),
       photos = List.unmodifiable(photos);

  final ReportEntry entry;

  /// Where it stands against the year's plan (`classifyEntries`).
  final ExportPlanStatus status;

  /// The practice it was logged for (the year's, a retired one, or one of
  /// the plans' that doesn't apply in the year); null for unplanned work.
  final PlannedPracticeInfo? practice;

  /// Its map features' names, in the order linked.
  final List<String> featureNames;

  /// Where it was logged, against the boundary on its start date (LOG-14).
  final LoggedSiteStatus loggedSite;

  /// "Logged on site" (S03-19 AC6's chip).
  bool get isLoggedOnSite => loggedSite == LoggedSiteStatus.onSite;

  /// "Entered late" (LOG-8).
  final bool isLate;

  /// Its photos in the appendix ("Include in report" on), by position.
  final List<ReportPhoto> photos;

  /// The same entry as the CSV's columns read it (S06-3), so the PDF and
  /// the CSV agree.
  final ExportedEntry exported;

  /// Whether its census record is in the Census section, so its line ends
  /// "See Census." (S07-13 AC7; design 6.7).
  final bool seeCensus;

  /// Whether it is a round of the Nest boxes section, so its line ends "See
  /// Nest boxes." (S17-8).
  final bool seeNestBoxes;

  /// The kind of its live census record (`censusKindOf`), or null for a
  /// plain entry: its amount reads "1 count", not "1 each" (S08-9).
  final CensusKind? censusKind;
}

/// One heading of "Work by activity": the entries of one practice (counted,
/// retired or outside the plan's years) or of one activity's unplanned
/// work, by start date, then when logged, then id.
final class ReportWorkGroup {
  ReportWorkGroup({
    required this.status,
    required this.activity,
    this.practice,
    required Iterable<ReportWorkEntry> entries,
  }) : entries = List.unmodifiable(entries);

  final ExportPlanStatus status;
  final Activity activity;

  /// Null for unplanned work.
  final PlannedPracticeInfo? practice;
  final List<ReportWorkEntry> entries;
}

/// How a document goes into the package (S06-5 AC7; design 6.7).
enum ReportDocumentMark {
  /// An image: it becomes a page.
  page,

  /// A PDF, or a Word, ODT, RTF or text file: listed as "Sent
  /// separately". A PDF whose pages a build counts goes in as its own
  /// pages instead (S06-15, `attached_pdfs.dart`).
  sentSeparately,

  /// Not on this phone: listed only.
  missing,
}

/// A document in the package, with how it goes in.
final class ReportDocumentItem {
  const ReportDocumentItem(this.document, this.mark);

  final ReportDocument document;
  final ReportDocumentMark mark;
}

/// A map place's photos taken in the year that aren't in the report, since
/// "Include in report" is off (S12-4). By position; never empty.
typedef LeftOutPlacePhotos = ({
  String placeId,
  String placeName,
  List<ReportPhoto> photos,
});

/// A practice of the year's plan that a place is used for (S15-11), named
/// for the middle of a sentence.
typedef ReportPlaceUse = ({String practiceKey, String name});

/// The year's report (D52).
final class YearReport {
  YearReport({
    required this.year,
    required this.builtOn,
    required this.form,
    required Map<String, ReportAnswerInfo> answers,
    required this.cover,
    required this.plan,
    required this.summary,
    required Iterable<ReportWorkGroup> work,
    required Iterable<ExportedEntry> exportedEntries,
    required Iterable<ReportPhoto> photos,
    required Iterable<ReportDocumentItem> documents,
    required Iterable<MapFeatureInfo> mapFeatures,
    required this.boundary,
    required this.symbolChoices,
    Iterable<ReportOwner> owners = const [],
    this.census,
    this.nestBoxes,
    Iterable<String> boxTargetNames = const [],
    this.entryDetails = const {},
    this.workDetails,
    Iterable<LeftOutPlacePhotos> leftOutPlacePhotos = const [],
    Iterable<ReportDocument> propertyDocuments = const [],
    this.hasPlanFiles = false,
    this.pickedPlaces = const {},
    this.placeTypes = const {},
    this.placeUses = const {},
  }) : answers = Map.unmodifiable(answers),
       owners = List.unmodifiable(owners),
       work = List.unmodifiable(work),
       exportedEntries = List.unmodifiable(exportedEntries),
       photos = List.unmodifiable(photos),
       documents = List.unmodifiable(documents),
       leftOutPlacePhotos = List.unmodifiable(leftOutPlacePhotos),
       propertyDocuments = List.unmodifiable(propertyDocuments),
       mapFeatures = List.unmodifiable(mapFeatures),
       boxTargetNames = List.unmodifiable(boxTargetNames);

  final int year;

  /// Today, passed in: the date built.
  final DateTime builtOn;

  /// TPWD's form, which S06-6 fills in from [answers] and the year's rows.
  final FormDefinition form;

  /// The year's live answers, by field key, as stored (D50); with two rows
  /// for one key, the first by id.
  final Map<String, ReportAnswerInfo> answers;

  final ReportCover cover;

  /// The plan that counts for the year; null with no plan in effect.
  final YearPlan? plan;

  /// The summary: Home's dashboard for the year (`buildYearDashboard`);
  /// null with no plan in effect.
  final YearDashboard? summary;

  /// "Work by activity": counted work first, then retired, outside the
  /// plan's years and unplanned (design 6.7).
  final List<ReportWorkGroup> work;

  /// Every entry of [work], once.
  Iterable<ReportWorkEntry> get workEntries =>
      work.expand((group) => group.entries);

  /// The CSV's rows (S06-3), from the same entries as [work], in the
  /// export's order.
  final List<ExportedEntry> exportedEntries;

  /// The report's photos: the year's with "Include in report" on, a photo
  /// this phone doesn't hold marked missing. Each prints once, in the
  /// appendix ([appendixPhotos]) or under its place in the map's key
  /// ([placePhotos]).
  final List<ReportPhoto> photos;

  /// The supporting documents: an entry's unless answered `no`, the
  /// property's own when answered `yes`.
  final List<ReportDocumentItem> documents;

  /// What the report leaves out, for the review to say (S12-4, D93): the
  /// photos of the live map places, by the place's name.
  final List<LeftOutPlacePhotos> leftOutPlacePhotos;

  /// The property's own documents that can go in, in or out of [documents],
  /// in the order added; never the plan's own files.
  final List<ReportDocument> propertyDocuments;

  /// Those of [propertyDocuments] that are out.
  List<ReportDocument> get leftOutDocuments {
    final included = {for (final item in documents) item.document.id};
    return [
      for (final document in propertyDocuments)
        if (!included.contains(document.id)) document,
    ];
  }

  /// Whether the plan has files of its own, which are never in.
  final bool hasPlanFiles;

  /// The type of each of the property's map features, by id, deleted ones
  /// included: an entry can name one (S13-2).
  final Map<String, MapFeatureType> placeTypes;

  /// What each place is used for (S15-11), by place id: practices of the
  /// year's plan, in its order. The map's key says them; no form line reads
  /// them.
  final Map<String, List<ReportPlaceUse>> placeUses;

  /// The features on the year's map (`featuresIn`, D37).
  final List<MapFeatureInfo> mapFeatures;

  /// The boundary on the year's map (`boundaryIn`, D37).
  final BoundaryReading boundary;

  /// The property's own map icons (D26).
  final SymbolChoices symbolChoices;

  /// The map page (S13-3; D93), with the places an entry of the year is
  /// linked to marked as worked; null when there is nothing to draw (D52).
  late final ReportMap? map = reportMapOf(
    year: year,
    boundary: boundary.area,
    features: mapFeatures,
    workedIds: workByPlace.keys.toSet(),
    choices: symbolChoices,
  );

  /// The photos printed under their places in the map's key (S13-4), by
  /// place id: those of [photos] that are a place's on the map.
  late final Map<String, List<ReportPhoto>> placePhotos = {
    for (final place in map?.places ?? const <ReportMapPlace>[])
      if ([
            for (final photo in photos)
              if (photo.entryId == null && photo.featureId == place.feature.id)
                photo,
          ]
          case final own when own.isNotEmpty)
        place.feature.id: own,
  };

  /// The photo appendix: [photos] but for [placePhotos], so each prints
  /// once.
  late final List<ReportPhoto> appendixPhotos = [
    for (final photo in photos)
      if (photo.entryId != null || !placePhotos.containsKey(photo.featureId))
        photo,
  ];

  /// The year's work at each place, by place id.
  late final Map<String, List<ReportWorkEntry>> workByPlace = () {
    final work = <String, List<ReportWorkEntry>>{};
    for (final entry in workEntries) {
      for (final id in entry.entry.featureIds.toSet()) {
        (work[id] ??= []).add(entry);
      }
    }
    return work;
  }();

  /// Today's live owners, in the property's order, with their mailing
  /// addresses and phones: Part I's lines (S06-6, design 7).
  final List<ReportOwner> owners;

  /// The year's census (S07-13), or null when the year has no live survey
  /// and no live harvest record (D52).
  final CensusSection? census;

  /// The year's nest boxes (S17-8), or null when the year has no check.
  final NestBoxSection? nestBoxes;

  /// The species the boxes on the year's map are for, by name, each once in
  /// the boxes' order. Empty unless somebody said it of every nest box: some
  /// of the answer would put last year's whole one aside.
  final List<String> boxTargetNames;

  /// What the entries say about their work, by entry id and detail key, as
  /// stored (S10-3; `ReportInputs.entryDetails`), and the questions file
  /// that reads them.
  final Map<String, Map<String, String>> entryDetails;
  final WorkDetails? workDetails;

  /// `ReportInputs.pickedPlaces`: the entries of [work] hold what was logged,
  /// so whoever adds them up counts them with `countedOnce` first (S13-1).
  final Map<String, PickedPlaces> pickedPlaces;

  /// The package's sections, in order (design 6.7): the form and the cover
  /// always; the summary with a plan in effect; the work, census, nest boxes,
  /// map, photos and documents when there is any. Expenses are absent.
  List<ReportSection> get sections => [
    ReportSection.form,
    ReportSection.cover,
    if (summary != null) ReportSection.summary,
    if (work.isNotEmpty) ReportSection.work,
    if (census != null) ReportSection.census,
    if (nestBoxes != null) ReportSection.nestBoxes,
    if (map != null) ReportSection.map,
    if (appendixPhotos.isNotEmpty) ReportSection.photos,
    if (documents.isNotEmpty) ReportSection.documents,
  ];
}

/// Whether photo [photo] is missing from this phone (S06-5 AC6).
extension ReportPhotoMissing on ReportPhoto {
  bool get isMissing => !isOnPhone;
}

/// The year's report for [inputs] (S06-5): [year] is the report's year and
/// [today] today's local calendar date (the date built). Pure (D51): the
/// same inputs give an equal report.
YearReport buildYearReport(
  ReportInputs inputs, {
  required int year,
  required DateTime today,
}) {
  final plans = inputs.plans;
  final plan = plans.forYear(year, today);
  final retired = plans.retiredIn(year, today);
  final entries = [
    for (final entry in inputs.entries)
      if (!entry.info.isDeleted && entry.info.year == year) entry,
  ];
  final infos = [for (final entry in entries) entry.info];
  final summary = plan == null
      ? null
      : buildYearDashboard(
          year: year,
          today: today,
          plan: plan,
          entries: countedOnce(infos, inputs.pickedPlaces, year: year).entries,
          completions: inputs.completions,
          savedPractice: plans.latestPractice,
          retired: retired,
        );

  final answers = <String, ReportAnswerInfo>{};
  for (final answer in inputs.answers) {
    answers.putIfAbsent(answer.fieldKey, () => answer);
  }
  String? answerTo(String key) {
    final value = answers[key]?.value;
    return readsAsAnswer(inputs.form, key, value) ? value : null;
  }

  // Photos: an entry's by the entry's year, a feature's by the year it was
  // taken (design 6.7), with "Include in report" on.
  final entryIds = {for (final entry in entries) entry.id};
  final entryDates = {for (final e in entries) e.id: e.info.startDate};
  final photosOfEntry = <String, List<ReportPhoto>>{};
  final appendix = <(DateTime, ReportPhoto)>[];
  final leftOut = <String, List<ReportPhoto>>{};
  for (final photo in inputs.photos) {
    final entryId = photo.entryId;
    if (entryId != null) {
      if (!entryIds.contains(entryId)) continue;
      photosOfEntry.putIfAbsent(entryId, () => []).add(photo);
      if (photo.includeInReport) appendix.add((entryDates[entryId]!, photo));
    } else if (photo.featureId case final featureId?) {
      final date = photoDate(takenOn: photo.takenOn, addedOn: photo.addedOn)!;
      if (date.year != year) continue;
      if (photo.includeInReport) {
        appendix.add((date, photo));
      } else {
        leftOut.putIfAbsent(featureId, () => []).add(photo);
      }
    }
  }
  appendix.sort((a, b) {
    final byDate = a.$1.compareTo(b.$1);
    if (byDate != 0) return byDate;
    final byOwner = (a.$2.entryId ?? a.$2.featureId!).compareTo(
      b.$2.entryId ?? b.$2.featureId!,
    );
    if (byOwner != 0) return byOwner;
    final byPosition = a.$2.position.compareTo(b.$2.position);
    return byPosition != 0 ? byPosition : a.$2.id.compareTo(b.$2.id);
  });
  for (final photos in photosOfEntry.values) {
    photos.sort(_byPosition);
  }

  // Documents: an entry's are in unless answered no; the property's own
  // are out unless answered yes (design 6.4, 6.7).
  final documentsOfEntry = <String, int>{};
  final entryDocuments = <ReportDocument>[];
  final ownDocuments = <ReportDocument>[];
  final propertyDocuments = <ReportDocument>[];
  for (final document in inputs.documents) {
    final entryId = document.entryId;
    if (entryId != null) {
      if (!entryIds.contains(entryId)) continue;
      documentsOfEntry[entryId] = (documentsOfEntry[entryId] ?? 0) + 1;
      if (answerTo(packageDocumentKey(document.id)) != answerNo) {
        entryDocuments.add(document);
      }
    } else if (document.kind != DocumentKind.planSource) {
      propertyDocuments.add(document);
      if (answerTo(packageDocumentKey(document.id)) == answerYes) {
        ownDocuments.add(document);
      }
    }
  }
  entryDocuments.sort((a, b) {
    final byDate = entryDates[a.entryId]!.compareTo(entryDates[b.entryId]!);
    return byDate != 0 ? byDate : _byAdded(a, b);
  });
  ownDocuments.sort(_byAdded);
  propertyDocuments.sort(_byAdded);

  // Work by activity (`classifyEntries`), each entry once.
  final classified = classifyEntries(
    year: year,
    practices: plan?.practices ?? const [],
    entries: infos,
    savedPractice: plans.latestPractice,
    retired: retired,
  );
  final byId = {for (final entry in entries) entry.id: entry};
  final census = buildCensusSection(inputs, year: year, entries: byId);
  final inCensus = census?.entryIds ?? const <String>{};
  final species = reportSpeciesList(inputs);
  final boxes = reportBoxes(inputs, year);
  final nestBoxes = buildNestBoxSection(
    inputs,
    year: year,
    entries: byId,
    boxes: boxes,
    species: species,
  );
  final inNestBoxes = nestBoxes?.entryIds ?? const <String>{};
  // Each entry's census kind (S08-9), as `censusKindOf` reads its rows: a
  // round of the boxes (S17-5), a live survey's kind, else a live harvest.
  final censusKinds = <String, CensusKind>{
    for (final harvest in inputs.harvests)
      if (!harvest.harvest.isDeleted) harvest.entryId: CensusKind.harvest,
    for (final survey in inputs.surveys)
      if (!survey.survey.isDeleted)
        survey.entryId: surveyKindOf(survey.survey.method),
    for (final check in inputs.boxChecks)
      check.entryId: CensusKind.nestBoxCheck,
  };
  final featureNames = {
    for (final feature in inputs.features) feature.info.id: feature.info.name,
  };
  ReportWorkGroup group(
    ExportPlanStatus status,
    Activity activity,
    PlannedPracticeInfo? practice,
    Iterable<EntryInfo> infos,
  ) {
    final workEntries = [
      for (final info in infos)
        _workEntry(
          byId[info.id]!,
          status: status,
          practice: practice,
          inputs: inputs,
          featureNames: featureNames,
          photos: photosOfEntry[info.id] ?? const [],
          documentCount: documentsOfEntry[info.id] ?? 0,
          seeCensus: inCensus.contains(info.id),
          seeNestBoxes: inNestBoxes.contains(info.id),
          censusKind: censusKinds[info.id],
        ),
    ]..sort((a, b) => _byExport(a.exported, b.exported));
    return ReportWorkGroup(
      status: status,
      activity: activity,
      practice: practice,
      entries: workEntries,
    );
  }

  final work = [
    for (final activityGroup
        in plan?.practiceGroups ?? const <ActivityGroup<PlannedPracticeInfo>>[])
      for (final practice in activityGroup.items)
        if (classified.forPractice(practice.practiceKey) case final infos
            when infos.isNotEmpty)
          group(ExportPlanStatus.planned, practice.activity, practice, infos),
    for (final retiredGroup in classified.retired)
      if (retiredGroup.entries.isNotEmpty)
        group(
          ExportPlanStatus.retired,
          retiredGroup.practice.activity,
          retiredGroup.practice,
          retiredGroup.entries,
        ),
    for (final outside in classified.outsidePlanYears)
      group(
        ExportPlanStatus.outsidePlanYears,
        outside.practice.activity,
        outside.practice,
        outside.entries,
      ),
    for (final unplanned in classified.unplanned)
      group(
        ExportPlanStatus.unplanned,
        unplanned.activity,
        null,
        unplanned.entries,
      ),
  ];

  final lastDay = year == today.year ? today : DateTime.utc(year, 12, 31);
  final view = MapShown.year(year);
  return YearReport(
    year: year,
    builtOn: today,
    form: inputs.form,
    answers: answers,
    cover: ReportCover(
      propertyName: inputs.property.name,
      majorityCounty: inputs.property.county,
      additionalCounties: inputs.property.additionalCounties,
      accounts: inputs.accounts,
      totalAcres: inputs.property.totalAcres,
      owners: [for (final owner in inputs.owners) owner.name],
      year: year,
      planVersion: plan?.version,
      versionsInEffect: _versionsInEffect(
        plans.versions,
        year: year,
        lastDay: lastDay,
      ),
      builtOn: today,
    ),
    plan: plan,
    summary: summary,
    work: work,
    exportedEntries: sortExportedEntries([
      for (final group in work)
        for (final entry in group.entries) entry.exported,
    ]),
    photos: [for (final (_, photo) in appendix) photo],
    documents: [
      for (final document in [...entryDocuments, ...ownDocuments])
        ReportDocumentItem(document, _markOf(document)),
    ],
    mapFeatures: [
      for (final shown in featuresIn(view, [
        for (final feature in inputs.features)
          if (!feature.deleted) feature.info,
      ]))
        shown.item,
    ],
    boundary: boundaryIn(
      view,
      propertyId: inputs.property.id,
      today: inputs.boundary,
      rows: inputs.boundaryRows,
    ),
    placeTypes: {
      for (final feature in inputs.features) feature.info.id: feature.info.type,
    },
    placeUses: {
      for (final feature in inputs.features)
        if (inputs.placeUses.practicesOf(feature.info.id) case final keys
            when keys.isNotEmpty)
          feature.info.id: [
            for (final practice
                in plan?.practices ?? const <PlannedPracticeInfo>[])
              if (keys.contains(practice.practiceKey))
                (
                  practiceKey: practice.practiceKey,
                  name: _inSentence(
                    practice.description,
                    inputs.catalogNames[practice.catalogKey],
                  ),
                ),
          ],
    },
    symbolChoices: inputs.symbolChoices,
    owners: inputs.owners,
    census: census,
    nestBoxes: nestBoxes,
    boxTargetNames: reportBoxTargetNames(boxes, inputs.boxTargets, species),
    entryDetails: inputs.entryDetails,
    workDetails: inputs.workDetails,
    leftOutPlacePhotos:
        [
          for (final feature in inputs.features)
            if (!feature.deleted)
              if (leftOut[feature.info.id] case final photos?)
                (
                  placeId: feature.info.id,
                  placeName: feature.info.name,
                  photos: photos..sort(_byPosition),
                ),
        ]..sort((a, b) {
          final byName = compareFeatureNameText(a.placeName, b.placeName);
          return byName != 0 ? byName : a.placeId.compareTo(b.placeId);
        }),
    propertyDocuments: propertyDocuments,
    hasPlanFiles: inputs.hasPlanFiles,
    pickedPlaces: inputs.pickedPlaces,
  );
}

final _firstWord = RegExp('^[A-Za-z]+');

/// [description] after "For": "warm-season food plots". Its first word is
/// put in lower case only where the catalog's own name starts with it: any
/// other may be a name, as "Llano" is.
String _inSentence(String description, String? catalogName) {
  final word = _firstWord.stringMatch(description);
  return word == null ||
          catalogName == null ||
          _firstWord.stringMatch(catalogName) != word
      ? description
      : description.replaceFirst(word, word.toLowerCase());
}

ReportWorkEntry _workEntry(
  ReportEntry entry, {
  required ExportPlanStatus status,
  required PlannedPracticeInfo? practice,
  required ReportInputs inputs,
  required Map<String, String> featureNames,
  required List<ReportPhoto> photos,
  required int documentCount,
  bool seeCensus = false,
  bool seeNestBoxes = false,
  CensusKind? censusKind,
}) {
  final info = entry.info;
  final names = [for (final id in entry.featureIds) ?featureNames[id]];
  // "Logged on site" against the boundary on the entry's start date (D37).
  final boundary = loggedSiteBoundary(
    propertyId: inputs.property.id,
    today: inputs.boundary,
    rows: inputs.boundaryRows,
    date: info.startDate,
  );
  final site = loggedSiteStatus(
    _pointOf(entry.loggedLatitude, entry.loggedLongitude),
    entry.loggedAccuracyM,
    boundary.area,
    boundaryUnreadable: boundary.isUnreadable,
  );
  final late = isLate(info.startDate, entry.loggedOn);
  return ReportWorkEntry(
    entry: entry,
    status: status,
    practice: practice,
    featureNames: names,
    loggedSite: site,
    isLate: late,
    photos: [
      for (final photo in photos)
        if (photo.includeInReport) photo,
    ],
    exported: ExportedEntry(
      id: entry.id,
      startDate: info.startDate,
      endDate: info.endDate,
      activity: info.activity,
      practice: practice?.description ?? info.description,
      planStatus: status,
      amount: info.amount,
      unit: info.unit,
      hours: entry.hours,
      costCents: entry.costCents,
      performedBy: entry.performedBy,
      featureNames: names,
      // Blank when nothing could say whether it was on site: no position,
      // no boundary on its date, or one this build can't read (S06-7 AC9;
      // design 6.9; LOG-14).
      loggedOnSite: switch (site) {
        LoggedSiteStatus.onSite => true,
        LoggedSiteStatus.tooRough || LoggedSiteStatus.outside => false,
        LoggedSiteStatus.notRecorded ||
        LoggedSiteStatus.noBoundary ||
        LoggedSiteStatus.unreadableBoundary => null,
      },
      loggedLatitude: entry.loggedLatitude,
      loggedLongitude: entry.loggedLongitude,
      loggedAccuracyM: entry.loggedAccuracyM,
      notes: entry.notes,
      photoCount: photos.length,
      documentCount: documentCount,
      isLate: late,
      planVersionNumber: versionInEffectOn(
        inputs.plans.versions,
        info.startDate,
      )?.versionNumber,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      details: EntryAnswers.of(
        inputs.workDetails,
        inputs.entryDetails[entry.id] ?? const {},
      )?.text,
    ),
    seeCensus: seeCensus,
    seeNestBoxes: seeNestBoxes,
    censusKind: censusKind,
  );
}

/// The point at [latitude], [longitude], or null when either is missing or
/// out of range (as the entry screen reads a logged position).
GeoPoint? _pointOf(double? latitude, double? longitude) {
  if (latitude == null || longitude == null) return null;
  try {
    return GeoPoint(latitude, longitude);
  } on ArgumentError {
    return null;
  }
}

/// The versions in effect during [year] (S06-5 AC3, AC10): each version
/// `versionInEffectOn` gives for some day from Jan 1 of [year] to
/// [lastDay], by its dates alone, whatever plan years it covers; never a
/// draft. So every "Plan version" the CSV names for the year's entries is
/// among them. By version number.
List<PlanVersionInfo> _versionsInEffect(
  Iterable<PlanVersionInfo> versions, {
  required int year,
  required DateTime lastDay,
}) {
  final found = <PlanVersionInfo>{};
  for (
    var day = DateTime.utc(year);
    !day.isAfter(lastDay);
    day = addDays(day, 1)
  ) {
    if (versionInEffectOn(versions, day) case final version?) {
      found.add(version);
    }
  }
  return found.toList()
    ..sort((a, b) => a.versionNumber.compareTo(b.versionNumber));
}

ReportDocumentMark _markOf(ReportDocument document) {
  if (!document.isOnPhone) return ReportDocumentMark.missing;
  return storedFileKind(document.fileName, document.mimeType) ==
          PlanFileKind.image
      ? ReportDocumentMark.page
      : ReportDocumentMark.sentSeparately;
}

int _byPosition(ReportPhoto a, ReportPhoto b) {
  final byPosition = a.position.compareTo(b.position);
  return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
}

int _byAdded(ReportDocument a, ReportDocument b) {
  final byDate = a.addedOn.compareTo(b.addedOn);
  return byDate != 0 ? byDate : a.id.compareTo(b.id);
}

/// The export's order (S06-3 AC5): start date, then when logged, then id.
int _byExport(ExportedEntry a, ExportedEntry b) {
  final byStart = a.startDate.compareTo(b.startDate);
  if (byStart != 0) return byStart;
  final byLogged = a.createdAt.compareTo(b.createdAt);
  return byLogged != 0 ? byLogged : a.id.compareTo(b.id);
}
